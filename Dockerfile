# syntax=docker/dockerfile:1
FROM jlesage/baseimage-gui:ubuntu-24.04-v4.15.1

ARG KNOTS_VERSION=29.4.3.knots20260508
ARG TARGETARCH=amd64
ENV APP_NAME="Bitcoin Knots Qt" \
    DISPLAY_WIDTH=1280 \
    DISPLAY_HEIGHT=800 \
    SECURE_CONNECTION=1 \
    WEB_AUTHENTICATION=1 \
    VNC_LISTENING_PORT=-1 \
    EDITOR=mousepad \
    VISUAL=mousepad

# jlesage may use a runtime-only /var/log symlink. Ubuntu package
# maintainer scripts need a real writable log directory at build time.
RUN set -eu; \
    export LANG=C LC_ALL=C; \
    if [ -L /var/log ]; then mv /var/log /var/log.jlesage-link; mkdir -p /var/log; fi; \
    apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl tar coreutils locales xdg-utils mousepad shared-mime-info desktop-file-utils \
      libfontconfig1 libfreetype6 libgl1 libegl1 libdbus-1-3 libx11-xcb1 \
      libxcb1 libxkbcommon-x11-0 libxrender1 libxext6 libxfixes3 libxi6 \
      libxcb-cursor0 libxcb-xinerama0 libxcb-randr0 libxcb-render-util0 \
      libxcb-keysyms1 libxcb-image0 libxcb-icccm4 libxcb-shape0 \
    && sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen \
    && locale-gen en_US.UTF-8 \
    && locale -a | grep -ix 'en_US.utf8' \
    && rm -rf /var/lib/apt/lists/* \
    && if [ -L /var/log.jlesage-link ]; then rm -rf /var/log; mv /var/log.jlesage-link /var/log; fi

ENV LANG=en_US.UTF-8

COPY install-knots.sh /usr/local/bin/install-knots.sh
RUN chmod 755 /usr/local/bin/install-knots.sh \
 && /usr/local/bin/install-knots.sh "$KNOTS_VERSION" "$TARGETARCH" \
 && rm /usr/local/bin/install-knots.sh \
 && if ldd /opt/bitcoin/bin/bitcoin-qt | grep -q "not found"; then \
      ldd /opt/bitcoin/bin/bitcoin-qt; \
      echo "ERROR: bitcoin-qt has unresolved shared libraries" >&2; exit 1; \
    fi \
 && test -x /opt/bitcoin/bin/bitcoin-qt \
 && test -e /usr/lib/x86_64-linux-gnu/libxcb-shape.so.0

COPY bitcoin-config-editor.desktop /usr/share/applications/bitcoin-config-editor.desktop
RUN printf "[Default Applications]\\ntext/plain=bitcoin-config-editor.desktop\\n" > /etc/xdg/mimeapps.list \
 && update-desktop-database /usr/share/applications || true

COPY xdg-open-bitcoin /usr/local/bin/xdg-open
RUN chmod 755 /usr/local/bin/xdg-open

RUN mkdir -p /home/app \
 && ln -s /config/.bitcoin /home/app/.bitcoin \
 && ln -s /config/.bitcoin /root/.bitcoin

COPY seed-bitcoin-conf.sh /usr/local/bin/seed-bitcoin-conf.sh
RUN chmod 755 /usr/local/bin/seed-bitcoin-conf.sh

COPY startapp.sh /startapp.sh
RUN chmod 755 /startapp.sh
VOLUME ["/config", "/blockchain"]
EXPOSE 5800
