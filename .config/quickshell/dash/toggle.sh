#!/bin/sh
# Hyprland bind helper: toggle the dash on a tab (tray|keys|capture|audio|network|system|time).
exec qs -c dash ipc call dash toggle "$1"
