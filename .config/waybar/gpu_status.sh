#!/bin/bash
# dGPU (RTX 3070) runtime power state for waybar. Same graphics-card glyph for
# both states; style.css colours it: dim grey asleep, glowing gold when awake.
STATUS=$(cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status)
CARD=$'\U000F08AE'   # nf-md-expansion_card

if [ "$STATUS" = "suspended" ]; then
    echo "{\"text\": \"$CARD\", \"class\": \"suspended\", \"tooltip\": \"RTX 3070 asleep\"}"
else
    echo "{\"text\": \"$CARD\", \"class\": \"active\", \"tooltip\": \"RTX 3070 awake\"}"
fi
