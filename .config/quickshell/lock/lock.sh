#!/bin/bash
# hypridle's lock_cmd. Starts the Quickshell lock and makes sure the session
# really is locked: if the qs lock hasn't set logind's LockedHint within 3 s
# (config error, crash, missing dependency), it's killed and hyprlock locks
# instead. A broken lock screen must never mean an unlocked laptop.
hint() { busctl get-property org.freedesktop.login1 /org/freedesktop/login1/session/auto \
           org.freedesktop.login1.Session LockedHint 2>/dev/null; }
pidof hyprlock >/dev/null && exit 0                  # already locked by hyprlock
qs -c lock ipc show >/dev/null 2>&1 && exit 0        # already locked by us
busctl call org.freedesktop.login1 /org/freedesktop/login1/session/auto \
    org.freedesktop.login1.Session SetLockedHint b false 2>/dev/null   # clear any stale hint
qs -c lock >/dev/null 2>&1 &
for _ in $(seq 30); do
    sleep 0.1
    [ "$(hint)" = "b true" ] && exit 0
done
kill $! 2>/dev/null; pkill -f 'qs -c lock' 2>/dev/null
exec hyprlock --immediate-render
