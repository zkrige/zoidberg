#!/bin/sh
set -eu
mkdir -p /run/dbus /tmp/.X11-unix
chmod 1777 /tmp/.X11-unix
dbus-uuidgen --ensure=/etc/machine-id
rm -f /run/dbus/pid /tmp/.X99-lock
dbus-daemon --system --fork
rm -f /profile/SingletonLock /profile/SingletonSocket /profile/SingletonCookie
exec setpriv --reuid=chrome --regid=chrome --init-groups run-chrome
