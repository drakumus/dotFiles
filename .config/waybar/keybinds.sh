#!/bin/sh
# Waybar tooltip: prints the cheat sheet in keybinds.txt (edit that file to update it).
exec python3 -c 'import json,sys; print(json.dumps({"text": "", "tooltip": "<tt>" + open(sys.argv[1]).read().rstrip() + "</tt>"}))' "$(dirname "$0")/keybinds.txt"
