#!/bin/sh
# waybar on-click helper: toggle the dash on a tab (audio|network|system|time).
exec qs -c dash ipc call dash toggle "$1"
