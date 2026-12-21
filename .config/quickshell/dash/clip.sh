#!/bin/bash
# cliphist helper for the dash's Capture tab.
#   clip.sh list [N]     JSON array of the newest N entries (default 60):
#                        {id, text} for text, {id, image, info} for images
#                        (image = a cached PNG/JPEG thumbnail path)
#   clip.sh copy <id>    put an entry back on the clipboard
#   clip.sh delete <id>  remove one entry
#   clip.sh wipe         clear the history
set -u
CACHE=$HOME/.cache/dash/clip
mkdir -p "$CACHE"

line_of() { cliphist list | awk -F'\t' -v id="$1" '$1 == id { print; exit }'; }

case "${1:-list}" in
    list)
        cliphist list | head -n "${2:-60}" | python3 -c '
import json, os, re, subprocess, sys
cache = sys.argv[1]
out, keep = [], set()
for line in sys.stdin.read().splitlines():
    i, _, prev = line.partition("\t")
    m = re.match(r"\[\[ binary data (.+?) (png|jpe?g|webp|gif|bmp) (\d+x\d+) \]\]", prev)
    if m:
        path = os.path.join(cache, i + "." + m.group(2))
        keep.add(os.path.basename(path))
        if not os.path.exists(path):
            with open(path, "wb") as f:
                subprocess.run(["cliphist", "decode", i], stdout=f)
        out.append({"id": i, "image": path, "info": m.group(3) + " · " + m.group(1)})
    else:
        out.append({"id": i, "text": prev})
# drop thumbnails of entries that are gone
for f in os.listdir(cache):
    if f not in keep:
        try: os.remove(os.path.join(cache, f))
        except OSError: pass
print(json.dumps(out))
' "$CACHE" ;;
    copy)   cliphist decode "$2" | wl-copy ;;
    delete) l=$(line_of "$2"); [ -n "$l" ] && printf '%s\n' "$l" | cliphist delete ;;
    wipe)   cliphist wipe; rm -f "$CACHE"/* ;;
    *) echo "usage: $0 list|copy|delete|wipe" >&2; exit 2 ;;
esac
