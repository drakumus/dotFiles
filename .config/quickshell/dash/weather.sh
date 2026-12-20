#!/bin/bash
# Weather + sun + moon for the dash Time tab, from wttr.in (location by IP).
# Prints one compact JSON line. Cached for 20 min in ~/.cache/dash; when the
# network is down the stale cache is printed with "stale": true.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/dash/weather.json"
mkdir -p "${cache%/*}"

if [ "$1" = "--force" ] || [ ! -s "$cache" ] || [ -n "$(find "$cache" -mmin +20 2>/dev/null)" ]; then
    tmp=$(mktemp "${cache}.XXXX")
    if curl -sf -m 12 -A "curl/8" 'https://wttr.in/?format=j1' -o "$tmp" && jq -e .current_condition "$tmp" >/dev/null 2>&1; then
        mv "$tmp" "$cache"
    else
        rm -f "$tmp"
    fi
fi
[ -s "$cache" ] || { echo '{"error":"no weather yet"}'; exit 0; }

age=$(( $(date +%s) - $(stat -c %Y "$cache") ))
jq -c --argjson age "$age" '{
    stale: ($age > 3600), age: $age,
    area: (.nearest_area[0].areaName[0].value + ", " + .nearest_area[0].region[0].value),
    now: (.current_condition[0] | {temp: .temp_F, feels: .FeelsLikeF, desc: .weatherDesc[0].value,
          code: .weatherCode, humidity, wind: .windspeedMiles, windDir: .winddir16Point, uv: .uvIndex}),
    days: [.weather[] | {date, hi: .maxtempF, lo: .mintempF,
           code: (.hourly[4].weatherCode // .hourly[0].weatherCode),
           rain: ([.hourly[].chanceofrain | tonumber] | max),
           sunrise: .astronomy[0].sunrise, sunset: .astronomy[0].sunset,
           moonPhase: .astronomy[0].moon_phase, moonIllum: .astronomy[0].moon_illumination}]
}' "$cache"
