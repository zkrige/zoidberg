#!/bin/sh
set -eu
export HOME=/home/chrome
Xvfb :99 -screen 0 1440x900x24 -nolisten tcp &
socat TCP-LISTEN:9223,fork,reuseaddr TCP:127.0.0.1:9222 &
sleep 1
[ -z "${BROWSER_VNC_PASSWORD:-}" ] || start-viewer
exec dbus-run-session -- google-chrome-stable \
  --no-sandbox \
  --disable-gpu \
  --user-data-dir=/profile \
  --password-store=basic \
  --no-first-run \
  --no-default-browser-check \
  --window-position=0,0 \
  --window-size=1440,900 \
  --remote-debugging-port=9222 \
  about:blank
