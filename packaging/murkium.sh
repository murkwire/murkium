#!/bin/sh
# Lets the desktop match Murkium's windows to its icon
export CHROME_DESKTOP=murkium.desktop
exec /opt/murkium/murkium "$@"
