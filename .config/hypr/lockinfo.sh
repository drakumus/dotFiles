#!/bin/bash
# One status line for the hyprlock screen: battery · weather.
# Weather comes only from the dash's cache (no network from the lock screen)
# and never shows the location.
#   lockinfo.sh battery | weather
bat=/sys/class/power_supply/BAT0
case "$1" in
    battery)
        cap=$(cat $bat/capacity 2>/dev/null) || exit 0
        st=$(cat $bat/status 2>/dev/null)
        icons=(󰂎 󰁺 󰁻 󰁼 󰁽 󰁾 󰁿 󰂀 󰂁 󰂂 󰁹)
        if [ "$st" = Discharging ]; then
            icon=${icons[$((cap / 10))]}
        else
            icon=󰂄
        fi
        printf '%s  %s%%\n' "$icon" "$cap" ;;
    weather)
        f=$HOME/.cache/dash/weather.json
        [ -s "$f" ] || exit 0
        # stale after 3 h: say nothing rather than something wrong
        [ -n "$(find "$f" -mmin +180)" ] && exit 0
        jq -r '.current_condition[0] | "\(.weatherCode) \(.temp_F)° \(.weatherDesc[0].value | ascii_downcase)"' "$f" |
        while read -r code rest; do
            case "$code" in
                113) g=󰖙 ;; 116) g=󰖕 ;; 119|122) g=󰖐 ;;
                143|248|260) g=󰖑 ;;
                200|386|389|392|395) g=󰖓 ;;
                179|227|230|323|326|329|332|335|338|368|371) g=󰖘 ;;
                *) g=󰖗 ;;
            esac
            printf '%s  %s\n' "$g" "$rest"
        done ;;
esac
