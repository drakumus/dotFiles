#!/bin/bash
# Apply the "Dash" palette (quickshell dash: navy / gold / steel blue) to apps.
#   Qt + KDE apps:  ~/.local/share/color-schemes/Dash.colors -> kdeglobals
#                   (read via QT_QPA_PLATFORMTHEME=kde, set in hyprland.lua)
#   GTK3 (Breeze):  ~/.config/gtk-{3,4}.0/colors.css, generated here from the
#                   Breeze Dark one in theme/ (Plasma's kded normally writes
#                   it, but kded doesn't run under Hyprland)
#   GTK4/libadwaita: named colours appended for gtk-4.0
# Re-run after editing Dash.colors or the map below. Undo: restore
# ~/.config/kdeglobals.bak-dash and ~/.config/gtk-{3,4}.0.bak-dash.
set -eu
here=$(dirname "$(readlink -f "$0")")
# bounce through Breeze Dark so edits to Dash.colors re-apply ("already set" otherwise)
plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
plasma-apply-colorscheme Dash >/dev/null

python3 - "$here/theme/gtk-breeze-dark-template.css" <<'PY'
import re, sys, os
tpl = open(sys.argv[1]).read()
# Breeze Dark value -> Dash value
M = {
 '#fcfcfc': '#ece9e0',  # text
 '#202326': '#1f2030',  # window (Theme.bg)
 '#292c30': '#2a2b3e',  # buttons / headerbar
 '#141618': '#161723',  # views
 '#131517': '#151622',
 '#1f2124': '#1e1f2e',  # insensitive bg
 '#272a2e': '#262739',
 '#686a6c': '#6e6f7c', '#6d6f72': '#74757f', '#606263': '#686977',  # insensitive text
 '#4c4e51': '#4a4b60', '#2d3033': '#2e2f44',                     # borders
 '#535659': '#6b5f45',  # tooltip border: dim gold
 '#2e556b': '#5e5440',  # insensitive focus: dim gold
 '#1b4155': '#34465e',  # unfocused selection
 '#da4453': '#c0616b', '#55242b': '#4a2a33',  # error: garnet
 '#27ae60': '#7fb08a', '#19482f': '#2c3f33',  # success
 '#f67400': '#b88d3e', '#5e340f': '#4a3a20',  # warning: amber
 '#1d99f3': '#7fa6cf',  # link: steel blue
 '#9b59b6': '#f1e5ac',  # visited
}
GOLD, SEL = '#dec38b', '#4a6280'
out = []
for line in tpl.splitlines():
    m = re.match(r'@define-color (\S+) (#[0-9a-f]{6});', line)
    if not m: out.append(line); continue
    name, v = m.groups()
    if v == '#3daee9':      # Breeze blue: focus/hover rings -> gold, selection -> muted steel
        v = SEL if 'selected' in name else GOLD
    else:
        v = M.get(v, v)
    out.append(f'@define-color {name} {v};')
css = '\n'.join(out) + '\n'
adw = '''
/* libadwaita / GTK4 named colours (Dash palette) */
@define-color accent_color #7fa6cf;
@define-color accent_bg_color #4a6280;
@define-color accent_fg_color #fcfcfc;
@define-color window_bg_color #1f2030;
@define-color window_fg_color #ece9e0;
@define-color view_bg_color #161723;
@define-color view_fg_color #ece9e0;
@define-color headerbar_bg_color #1f2030;
@define-color headerbar_fg_color #dec38b;
@define-color headerbar_backdrop_color #1f2030;
@define-color sidebar_bg_color #191a28;
@define-color sidebar_fg_color #ece9e0;
@define-color card_bg_color rgba(255,255,255,0.04);
@define-color popover_bg_color #2a2b3e;
@define-color popover_fg_color #ece9e0;
@define-color dialog_bg_color #2a2b3e;
@define-color dialog_fg_color #ece9e0;
@define-color destructive_color #c0616b;
@define-color destructive_bg_color #8f3f48;
@define-color success_color #7fb08a;
@define-color warning_color #b88d3e;
@define-color error_color #c0616b;
'''
home = os.path.expanduser('~')
open(f'{home}/.config/gtk-3.0/colors.css', 'w').write(css)
open(f'{home}/.config/gtk-4.0/colors.css', 'w').write(css + adw)
PY
gsettings set org.gnome.desktop.interface color-scheme prefer-dark
gsettings set org.gnome.desktop.interface gtk-theme Breeze
echo "Dash theme applied. Restart open apps to pick it up."
