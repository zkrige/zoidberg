#!/bin/sh
set -eu
x11vnc -storepasswd "$BROWSER_VNC_PASSWORD" /tmp/vncpass >/dev/null 2>&1
x11vnc -display :99 -localhost -rfbport 5900 -rfbauth /tmp/vncpass -forever -shared -quiet -bg -o /tmp/x11vnc.log
websockify --web /usr/share/novnc 6080 localhost:5900 >/tmp/websockify.log 2>&1 &
