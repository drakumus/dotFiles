#!/bin/bash
# Rescue a wedged lock screen FROM A TTY (Ctrl+Alt+F3, log in, run this):
# kills the Quickshell lock and starts hyprlock in its place inside the
# running Hyprland session (misc.allow_session_lock_restore permits it).
# Then Ctrl+Alt+F1/F2 back to the session and unlock with hyprlock.
pkill -f 'qs -c lock' ; pkill -f 'quickshell.*-c lock'
sig=$(ls -t "/run/user/$(id -u)/hypr" | head -1)
HYPRLAND_INSTANCE_SIGNATURE=$sig hyprctl dispatch 'hl.dsp.exec_cmd("hyprlock")'
echo "hyprlock started in Hyprland instance $sig"
