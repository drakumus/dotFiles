#!/bin/bash
# Measure where waybar's dash groups (#g-tray, #g-keys, #g-capture, #g-audio, #g-network, #g-system, #g-time)
# sit on screen, so the dash can draw its tab outline around them.
#
# Paints each group a solid colour via dash-active.css for about a second,
# screenshots the bar, finds each colour's box and writes bar-groups.json
# (logical px). Re-run after changing waybar's modules, fonts or padding:
#   ~/.config/quickshell/dash/calibrate.sh
set -euo pipefail
dir=$(cd "$(dirname "$0")" && pwd)
css="$HOME/.config/waybar/dash-active.css"
shot=$(mktemp --suffix=.png)
trap 'rm -f "$shot"' EXIT

qs -c dash ipc call dash close >/dev/null 2>&1 || true
sleep 0.3
cat > "$css" <<'EOF'
/* calibrate.sh: temporary */
window#waybar #g-audio   { background-color: #ff0000; }
window#waybar #g-network { background-color: #00ff00; }
window#waybar #g-system  { background-color: #0000ff; }
window#waybar #g-time    { background-color: #ff00ff; }
window#waybar #g-keys    { background-color: #ffff00; }
window#waybar #g-tray    { background-color: #00ffff; }
window#waybar #g-capture { background-color: #ff8000; }
EOF
sleep 1.2

read -r bx by bw bh < <(hyprctl layers -j | jq -r '[.. | objects | select(.namespace? == "waybar")][0] | "\(.x) \(.y) \(.w) \(.h)"')
scale=$(hyprctl monitors -j | jq -r '.[0].scale')
grim -g "$bx,$by ${bw}x$bh" "$shot"
echo '/* written by the quickshell dash: closed */' > "$css"

python3 - "$shot" "$scale" "$bx" "$by" "$bw" "$bh" > "$dir/bar-groups.json" <<'EOF'
import json, subprocess, sys
shot, scale, bx, by, bw, bh = sys.argv[1], float(sys.argv[2]), *map(int, sys.argv[3:7])
probe = json.loads(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'stream=width,height', '-of', 'json', shot]))
w, h = probe['streams'][0]['width'], probe['streams'][0]['height']
raw = subprocess.check_output(['ffmpeg', '-loglevel', 'error', '-i', shot, '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'])
colors = {'tray': (0, 255, 255), 'keys': (255, 255, 0), 'audio': (255, 0, 0), 'network': (0, 255, 0), 'system': (0, 0, 255), 'time': (255, 0, 255), 'capture': (255, 128, 0)}
box = {k: [w, 0, h, 0] for k in colors}
for y in range(h):
    row = raw[y * w * 3:(y + 1) * w * 3]
    for x in range(w):
        px = tuple(row[x * 3:x * 3 + 3])
        for k, c in colors.items():
            if all(abs(a - b) < 8 for a, b in zip(px, c)):
                b = box[k]
                b[0] = min(b[0], x); b[1] = max(b[1], x + 1)
                b[2] = min(b[2], y); b[3] = max(b[3], y + 1)
groups = {}
for k, (x0, x1, y0, y1) in box.items():
    if x1 > x0:
        groups[k] = {'x': round(bx + x0 / scale, 1), 'w': round((x1 - x0) / scale, 1),
                     'y': round(by + y0 / scale, 1), 'h': round((y1 - y0) / scale, 1)}
print(json.dumps({'screenWidth': bw, 'barBottom': by + bh, 'groups': groups}, indent=2))
EOF
cat "$dir/bar-groups.json"
