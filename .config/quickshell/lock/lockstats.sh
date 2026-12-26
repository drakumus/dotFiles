#!/bin/bash
# The weather and the sun times for the lock screen, one JSON line, from the dash's existing cache file. NO network, and
# nothing about the machine or its user.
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
echo "$weather"
