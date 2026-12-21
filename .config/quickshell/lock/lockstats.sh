#!/bin/bash
# Read-only stats for the lock screen's right side, one JSON line.
# Hardware aggregates only (no names, titles, addresses, or content), and NO
# network: weather/sun come from the dash's existing cache file. Reuses the
# dash's sysinfo.sh, which never wakes the dGPU (nvidia-smi only if awake).
sys=$("$HOME/.config/quickshell/dash/sysinfo.sh" 2>/dev/null) || sys='{}'
vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)          # "Volume: 0.80 [MUTED]"
v=$(awk '{print $2}' <<<"$vol"); muted=false; [[ $vol == *MUTED* ]] && muted=true
bl=(/sys/class/backlight/*); b=$(cat "${bl[0]}/brightness" 2>/dev/null); bm=$(cat "${bl[0]}/max_brightness" 2>/dev/null)
wx=$HOME/.cache/dash/weather.json
weather='{}'
# Sun times shift a minute or two a day: use them from a cache up to 30 days
# old. The temperature/conditions only if the cache is under 4 hours old.
if [ -s "$wx" ] && [ -z "$(find "$wx" -mmin +43200)" ]; then
    fresh=true; [ -n "$(find "$wx" -mmin +240)" ] && fresh=false
    weather=$(jq -c --argjson fresh "$fresh" '
      def mins: capture("(?<h>\\d+):(?<m>\\d+) (?<p>[AP]M)") | ((.h|tonumber) % 12 + (if .p == "PM" then 12 else 0 end)) * 60 + (.m|tonumber);
      { sunrise: (.weather[0].astronomy[0].sunrise | mins), sunset: (.weather[0].astronomy[0].sunset | mins) }
      + (if $fresh then { temp: (.current_condition[0].temp_F + "°"),
                          desc: (.current_condition[0].weatherDesc[0].value | ascii_downcase),
                          code: .current_condition[0].weatherCode } else {} end)' "$wx" 2>/dev/null || echo '{}')
fi
jq -cn --argjson sys "$sys" --argjson w "$weather" --arg v "${v:-}" --argjson muted "$muted" --arg b "${b:-}" --arg bm "${bm:-}" \
  '{sys: $sys, weather: $w, volume: (if $v == "" then null else ($v|tonumber) end), muted: $muted,
    brightness: (if $b == "" or $bm == "" then null else (($b|tonumber) / ($bm|tonumber)) end)}'
