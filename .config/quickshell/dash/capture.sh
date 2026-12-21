#!/bin/bash
# Screen capture for the dash's Capture tab and the Hyprland binds.
#
#   capture.sh shot   <region|window|screen> [annotate]
#   capture.sh record <region|window|screen> [none|desktop|mic]
#   capture.sh toggle <region|window|screen> [none|desktop|mic]   # record, or stop if recording
#   capture.sh stop
#   capture.sh state          # print the waybar JSON (also the dash's state file)
#
# Screenshots go to ~/Pictures/Screenshots and the clipboard (or satty with
# "annotate"). Recordings go to ~/Videos/Recordings; when one stops its file is
# put on the clipboard as a file (paste straight into Discord / a file manager).
# While recording, ~/.cache/dash/capture.json says so; waybar's capture icon
# (signal 10) and the dash both follow that file.

set -u
STATE_DIR=$HOME/.cache/dash
STATE=$STATE_DIR/capture.json
PIDF=${XDG_RUNTIME_DIR:-/tmp}/dash-capture.pid
SHOTS=$HOME/Pictures/Screenshots
VIDS=$HOME/Videos/Recordings
mkdir -p "$STATE_DIR" "$SHOTS" "$VIDS"

recording() { [ -f "$PIDF" ] && kill -0 "$(head -1 "$PIDF")" 2>/dev/null; }

write_state() {   # idle | recording <start> <file>
    if [ "$1" = recording ]; then
        printf '{"text":"\\uf111","class":"recording","alt":"recording","start":%s,"file":"%s"}\n' "$2" "$3" > "$STATE.tmp"
    else
        printf '{"text":"\\uf030","class":"idle","alt":"idle"}\n' > "$STATE.tmp"
    fi
    mv "$STATE.tmp" "$STATE"
    pkill -RTMIN+10 -x waybar 2>/dev/null
}

# geometry "x,y wxh" in logical px for grim -g / wf-recorder -g; empty = whole screen
pick() {
    case "$1" in
        region) slurp -d -b '#1f203066' -c '#dec38bff' -s '#dec38b22' -w 2 ;;
        window)
            # boxes of the windows on the visible workspaces; click one
            local ws
            ws=$(hyprctl -j monitors | jq '[.[].activeWorkspace.id]')
            hyprctl -j clients | jq -r --argjson ws "$ws" \
                '.[] | select(.workspace.id as $w | $ws | index($w)) | select(.hidden | not)
                 | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' \
              | slurp -r -b '#1f203066' -c '#dec38bff' -s '#dec38b22' -w 2 ;;
        screen) echo "" ;;
        *) return 1 ;;
    esac
}

output() { hyprctl -j monitors | jq -r '.[] | select(.focused) | .name'; }

notify() { notify-send -a Capture "$@" 2>/dev/null; }

shot() {
    local area=${1:-region} mode=${2:-} geo file
    file=$SHOTS/$(date +%F_%H-%M-%S).png
    geo=$(pick "$area") || exit 0
    [ "$area" != screen ] && [ -z "$geo" ] && exit 0          # selection cancelled
    if [ "$mode" = annotate ]; then
        if [ -n "$geo" ]; then grim -g "$geo" -; else grim -o "$(output)" -; fi \
          | satty --filename - --output-filename "$file" --copy-command wl-copy --early-exit
        return
    fi
    if [ -n "$geo" ]; then grim -g "$geo" "$file"; else grim -o "$(output)" "$file"; fi || exit 1
    wl-copy -t image/png < "$file"
    notify -i "$file" "Screenshot copied" "$(basename "$file")"
}

record() {
    local area=${1:-region} audio=${2:-none} geo file args=()
    recording && exit 0
    geo=$(pick "$area") || exit 0
    [ "$area" != screen ] && [ -z "$geo" ] && exit 0
    file=$VIDS/$(date +%F_%H-%M-%S).mp4
    if [ -n "$geo" ]; then args+=(-g "$geo"); else args+=(-o "$(output)"); fi
    case "$audio" in
        desktop) args+=("--audio=$(pactl get-default-sink).monitor") ;;
        mic)     args+=("--audio=$(pactl get-default-source)") ;;
    esac
    # x264 veryfast + yuv420p: plays everywhere (Discord, browsers, phones)
    setsid wf-recorder "${args[@]}" -f "$file" -r 60 -c libx264 -x yuv420p \
        -p preset=veryfast -p crf=22 >/dev/null 2>&1 < /dev/null &
    echo "$!" > "$PIDF"
    echo "$file" >> "$PIDF"
    sleep 0.3
    if recording; then write_state recording "$(date +%s)" "$file"
    else rm -f "$PIDF"; write_state idle; notify -u critical "Recording failed to start" "wf-recorder exited"; fi
}

stop() {
    recording || { rm -f "$PIDF"; write_state idle; return; }
    local pid file
    pid=$(head -1 "$PIDF"); file=$(sed -n 2p "$PIDF")
    kill -INT "$pid"
    for _ in $(seq 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    rm -f "$PIDF"
    write_state idle
    if [ -s "$file" ]; then
        printf 'file://%s\n' "$file" | wl-copy -t text/uri-list
        notify -i video-x-generic "Recording saved · on clipboard" "$(basename "$file")"
    fi
}

case "${1:-state}" in
    shot)   shot "${2:-region}" "${3:-}" ;;
    record) record "${2:-region}" "${3:-none}" ;;
    toggle) if recording; then stop; else record "${2:-region}" "${3:-none}"; fi ;;
    stop)   stop ;;
    state)  recording || write_state idle; cat "$STATE" ;;
    *) echo "usage: $0 shot|record|toggle|stop|state" >&2; exit 2 ;;
esac
