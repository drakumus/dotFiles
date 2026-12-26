#!/bin/bash
# The rest of the desktop follows the dash's day / night (Theme.qml calls this when it turns, and once at start):
#   window borders and their glow (Hyprland), the terminals (kitty; starship takes its colours from kitty), and the
#   desktop wallpaper: Ornstein by day, Artorias by night.
#   theme-apply.sh day|night
t=$1; [ "$t" = day ] || [ "$t" = night ] || { echo "usage: $0 day|night" >&2; exit 2; }
state=$HOME/.local/state/dash; mkdir -p "$state"
echo "$t" > "$state/theme-now"                    # hypr/theme.lua reads it, so a config reload keeps the right colours

if [ "$t" = day ]; then
    border='"rgba(f6e3b0ff)", "rgba(9a7430ff)", "rgba(dec38bff)"'; glow='rgba(fff3e233)'; scheme=stone-gold.conf
else
    border='"rgba(e4e9f1ff)", "rgba(8f98a8ff)", "rgba(c3cad6ff)"'; glow='rgba(a9c8f833)'; scheme=stone-steel.conf
fi
hyprctl eval "hl.config({ general = { col = { active_border = { colors = { $border }, angle = 0 } } }, decoration = { shadow = { color = \"$glow\" } } })" >/dev/null 2>&1

# kitty.conf includes theme/current.conf, a link to one of the two schemes; running terminals are asked to reload
k=$HOME/.config/kitty/theme
if [ -f "$k/$scheme" ] && [ "$(readlink "$k/current.conf")" != "$scheme" ]; then
    ln -sfn "$scheme" "$k/current.conf" && pkill -USR1 -x kitty
fi

# The wallpaper: only ever swapped for its twin, so one chosen by hand is left alone. At login the daemon may not be up yet.
night=$HOME/Pictures/lower-abyss.png; daypic=$HOME/Pictures/ornstein/ornstein-final.png
[ "$t" = day ] && { want=$daypic; twin=$night; } || { want=$night; twin=$daypic; }
if [ -f "$want" ] && command -v awww >/dev/null; then
    for _ in 1 2 3 4 5 6 7 8; do now=$(awww query 2>/dev/null) && [[ $now == *"image: "* ]] && break; sleep 1; done
    [[ $now == *"image: $twin"* ]] && awww img "$want" --transition-type fade --transition-duration 2 >/dev/null 2>&1
fi
exit 0
