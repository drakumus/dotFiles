#!/bin/bash
# Path of the volume icon for waybar's image module (volume/vol-*.svg):
# three waves fill white, then recolour accent inner-first = 6 levels
# (~17% each); vol-0 at 0%, vol-mute when muted. The quickshell dash sends
# SIGRTMIN+11 to waybar when the default sink's volume or mute changes.
dir="$HOME/.config/waybar/volume"
read -r _ v m < <(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
if [ -n "$m" ] || [ -z "$v" ]; then echo "$dir/vol-mute.svg"; exit; fi
lvl=$(awk -v v="$v" 'BEGIN{ l=int(v*6+0.999); if(l>6)l=6; if(l<0)l=0; print l }')
echo "$dir/vol-$lvl.svg"
