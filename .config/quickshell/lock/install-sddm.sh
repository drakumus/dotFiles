#!/bin/bash
# Install the "dash" SDDM theme (same face as the lock screen) and make it the
# login screen. Run with sudo:  sudo ~/.config/quickshell/lock/install-sddm.sh
# Preview first, no install needed:  ~/.config/quickshell/lock/preview-sddm.sh
# Undo: sudo rm /etc/sddm.conf.d/theme.conf && sudo mv /etc/sddm.conf.d/theme.conf.bak-dash /etc/sddm.conf.d/theme.conf
set -eu
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
src=$(dirname "$(readlink -f "$0")")
dest=/usr/share/sddm/themes/dash
rm -rf "$dest.new"
mkdir -p "$dest.new"
cp -r "$src/sddm/." "$dest.new/"
cp -r "$src/face" "$dest.new/face"
chmod -R a+rX "$dest.new"
rm -rf "$dest"; mv "$dest.new" "$dest"
conf=/etc/sddm.conf.d/theme.conf
[ -f "$conf" ] && [ ! -f "$conf.bak-dash" ] && cp "$conf" "$conf.bak-dash"
printf '[Theme]\nCurrent=dash\n' > "$conf"
# Let the theme read /proc and /sys for its read-only gauges (XHR file reads).
# The theme is root-owned, so only root decides what it reads.
# GreeterEnvironment is a single key: extend it where it's already set.
envf=$(grep -l '^GreeterEnvironment=' /etc/sddm.conf /etc/sddm.conf.d/*.conf 2>/dev/null | tail -1)
if [ -n "$envf" ]; then
    if ! grep -q QML_XHR_ALLOW_FILE_READ "$envf"; then
        cp "$envf" "$envf.bak-dash"
        sed -i 's/^GreeterEnvironment=\(.*\)$/GreeterEnvironment=\1,QML_XHR_ALLOW_FILE_READ=1/' "$envf"
    fi
else
    printf '[General]\nGreeterEnvironment=QML_XHR_ALLOW_FILE_READ=1\n' > /etc/sddm.conf.d/dash-xhr.conf
fi
echo "Installed $dest; login screen is now 'dash' (takes effect at next login screen)."
