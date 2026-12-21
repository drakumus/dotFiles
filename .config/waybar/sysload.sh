#!/bin/bash
# One glyph for CPU + memory + dGPU (details live in the dash's System tab).
# Streams a JSON line every 2 s; the class drives the colour in style.css:
#   ok   - white
#   busy - gold glow: CPU >= 75 %, memory >= 80 %, or the dGPU is awake
#   hot  - garnet:    CPU >= 95 %, or memory >= 92 %
# CPU is smoothed over two samples so one spike doesn't flash the bar.
# Never wakes the dGPU: it only reads runtime_status.
GLYPH=$'\U000F029A'   # nf-md-gauge
gpu=/sys/bus/pci/devices/0000:01:00.0/power/runtime_status
read -r _ a b c d e f g h _ < /proc/stat
pt=$((a+b+c+d+e+f+g+h)); pi=$((d+e)); prev=0
last=
while :; do
    sleep 2
    read -r _ a b c d e f g h _ < /proc/stat
    t=$((a+b+c+d+e+f+g+h)); i=$((d+e))
    dt=$((t-pt)); cpu=$(( dt > 0 ? 100*(dt-(i-pi))/dt : 0 ))
    pt=$t; pi=$i
    avg=$(( (cpu+prev)/2 )); prev=$cpu
    mem=$(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{printf "%d", 100*(t-a)/t}' /proc/meminfo)
    g=$(cat "$gpu" 2>/dev/null)
    cls=ok
    if (( avg >= 95 || mem >= 92 )); then cls=hot
    elif (( avg >= 75 || mem >= 80 )) || [ "$g" = active ]; then cls=busy; fi
    out="{\"text\":\"$GLYPH\",\"class\":\"$cls\"}"
    [ "$out" != "$last" ] && { echo "$out" || exit 0; last=$out; }
done
