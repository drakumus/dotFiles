#!/bin/bash
# Battery icon for waybar's image module: a horizontal bar filled to the
# exact charge. Fill: green on AC (charging or held at the charge limit),
# garnet at <=15% on battery, white otherwise. A blue band around the
# battery outline while the dGPU is awake (drawing power). The dash sends
# SIGRTMIN+12 on plug/unplug. Draws one SVG per state into
# $XDG_RUNTIME_DIR and prints its path. Never wakes the dGPU: it only
# reads runtime_status.
bat=/sys/class/power_supply/BAT0
gpu=/sys/bus/pci/devices/0000:01:00.0/power/runtime_status
out="${XDG_RUNTIME_DIR:-/tmp}/waybar-battery"; mkdir -p "$out"
cap=$(cat $bat/capacity 2>/dev/null || echo 0)
st=$(cat $bat/status 2>/dev/null)
ac=0; [ "$st" != "Discharging" ] && ac=1
dg=0; [ "$(cat $gpu 2>/dev/null)" = active ] && dg=1
fill="#ffffff"
[ $ac = 1 ] && fill="#7fd18b"
[ $ac = 0 ] && [ "$cap" -le 15 ] && fill="#c0616b"
f="$out/bat8-$cap-${fill#\#}-$dg.svg"
if [ ! -f "$f" ]; then
    # battery sized to leave room for the ring, so nothing moves when it appears
    w=$(awk -v c="$cap" 'BEGIN{ printf "%.2f", 13.8 * (c > 100 ? 100 : c) / 100 }')
    # dGPU awake: a blue band hugging the white outline (body + end cap),
    # no gap between them
    ring=""
    [ $dg = 1 ] && ring='<rect x="1.55" y="5.85" width="19.5" height="12.3" rx="3.4" fill="none" stroke="#7cc4ff" stroke-width="1.7"/><rect x="20.3" y="8.4" width="3.2" height="7.2" rx="1.3" fill="#7cc4ff"/>'
    cat > "$f" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0.6 4.9 23.2 14.2" width="23.2" height="14.2">$ring<rect x="3.1" y="7.4" width="16.4" height="9.2" rx="2" fill="none" stroke="#ffffff" stroke-width="1.4"/><rect x="20.2" y="10.1" width="1.7" height="3.8" rx="0.6" fill="#ffffff"/><rect x="4.4" y="8.7" width="$w" height="6.6" rx="1" fill="$fill"/></svg>
SVG
fi
echo "$f"
