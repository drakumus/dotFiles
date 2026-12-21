#!/bin/bash
# Preview the SDDM theme in a window (safe: touches nothing system-wide).
set -eu
src=$(dirname "$(readlink -f "$0")")
stage=${XDG_RUNTIME_DIR:-/tmp}/sddm-dash-preview
rm -rf "$stage"; mkdir -p "$stage"
cp -r "$src/sddm/." "$stage/"; cp -r "$src/face" "$stage/face"
QML_XHR_ALLOW_FILE_READ=1 exec sddm-greeter-qt6 --test-mode --theme "$stage"
