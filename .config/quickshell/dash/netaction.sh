#!/bin/bash
# Network actions for the dash Network tab. Prints "ok" or an error line.
#
#   netaction.sh connect <ssid> [conn-name]   saved network, or an open one
#   netaction.sh connect-new <ssid>           secured new network; password on STDIN
#   netaction.sh disconnect <device>
#   netaction.sh forget <conn-name>
#   netaction.sh wifi on|off
#   netaction.sh tailscale up|down
#
# The Wi-Fi password never appears on a command line (where any process could
# read it from /proc): it comes in on stdin and is handed to nmcli's
# interactive editor on stdin.
#
# DASH_NET_DRYRUN=1 prints the commands instead of running them.

set -u
run() {
    if [ "${DASH_NET_DRYRUN:-0}" = 1 ]; then echo "DRYRUN: $*"; return 0; fi
    "$@"
}
fail() { echo "error: $*"; exit 1; }

case "${1:-}" in
connect)
    ssid=$2; name=${3:-}
    if [ -n "$name" ]; then
        out=$(run nmcli connection up id "$name" 2>&1) || fail "$(tail -1 <<<"$out")"
    else
        out=$(run nmcli device wifi connect "$ssid" 2>&1) || fail "$(tail -1 <<<"$out")"
    fi
    ;;
connect-new)
    ssid=$2
    IFS= read -r pw || true
    [ ${#pw} -ge 8 ] || fail "password must be at least 8 characters"
    run nmcli connection add type wifi con-name "$ssid" ssid "$ssid" \
        wifi-sec.key-mgmt wpa-psk >/dev/null 2>&1 || fail "could not create connection"
    # Set the key through nmcli's editor on stdin, never as an argument.
    if [ "${DASH_NET_DRYRUN:-0}" = 1 ]; then
        echo "DRYRUN: (stdin) nmcli connection edit id $ssid <<< set wifi-sec.psk ****"
    else
        printf 'set wifi-sec.psk %s\nsave persistent\nquit\n' "$pw" \
            | nmcli connection edit id "$ssid" >/dev/null 2>&1 || { nmcli connection delete id "$ssid" >/dev/null 2>&1; fail "could not save password"; }
    fi
    unset pw
    if ! out=$(run nmcli connection up id "$ssid" 2>&1); then
        run nmcli connection delete id "$ssid" >/dev/null 2>&1
        if grep -qi 'secrets were required\|psk\|802-11-wireless-security' <<<"$out"; then fail "wrong password"
        else fail "$(tail -1 <<<"$out")"; fi
    fi
    ;;
disconnect) out=$(run nmcli device disconnect "$2" 2>&1) || fail "$(tail -1 <<<"$out")" ;;
forget)     out=$(run nmcli connection delete id "$2" 2>&1) || fail "$(tail -1 <<<"$out")" ;;
wifi)       out=$(run nmcli radio wifi "$2" 2>&1) || fail "$(tail -1 <<<"$out")" ;;
tailscale)  out=$(run tailscale "$2" 2>&1) || fail "$(tail -1 <<<"$out")" ;;
*) fail "unknown action ${1:-}" ;;
esac
echo ok
