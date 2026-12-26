#!/bin/bash
# What this machine has, found by looking; nothing here names a model. Run: one JSON line of facts that do not change while the
# dash runs (Machine.qml reads it once). Sourced: the functions, for sysinfo.sh.
# A sleeping graphics card is never woken: this reads only what the kernel keeps about it (vendor, class, driver, power state),
# and its name comes from the hardware database by its id. No lspci here, and nothing from the driver.
SYS=${SYS:-/sys}

# rv VAR FILE [DEFAULT]: a file's first line
rv() { local _v=; { read -r _v < "$2"; } 2>/dev/null; printf -v "$1" %s "${_v:-$3}"; }

# gpus=( "kind|device folder|driver" ... ), integrated ones first; only cards whose load can be read
find_gpus() {
    local c d vendor class drv kind x k all=(); gpus=()
    for c in "$SYS"/class/drm/card*; do
        [[ $c =~ /card[0-9]+$ ]] || continue
        d=$(readlink -f "$c/device"); rv vendor "$d/vendor"; rv class "$d/class"; [[ $class == 0x03* ]] || continue
        drv=$(readlink "$d/driver"); drv=${drv##*/}; kind=discrete
        case $vendor in
            0x8086) [[ ${d##*/} == 0000:00:* ]] && kind=integrated ;;
            0x1002) for x in "${d%.*}".*/class; do rv class "$x"; [ "$class" = 0x108000 ] && kind=integrated; done ;;      # an APU: the security processor sits in the same slot
        esac
        if [ "$drv" = nvidia ]; then command -v nvidia-smi >/dev/null || continue; else [ -e "$d/gpu_busy_percent" ] || continue; fi
        all+=("$kind|$d|$drv")
    done
    for k in integrated discrete; do for x in "${all[@]}"; do [[ $x == $k* ]] && gpus+=("$x"); done; done
}

# "GA104M [GeForce RTX 3070 Mobile / Max-Q]" -> RTX 3070
gpu_name() {
    local alias vendor m; rv alias "$1/modalias"; rv vendor "$1/vendor"
    if [ "$2" = integrated ]; then [ "$vendor" = 0x1002 ] && echo Radeon || echo Intel; return; fi
    m=$(systemd-hwdb query "$alias" 2>/dev/null | sed -n 's/^ID_MODEL_FROM_DATABASE=//p')
    [[ $m == *\[*\]* ]] && { m=${m##*\[}; m=${m%%\]*}; }
    m=${m%%/*}; m=${m%% Mobile*}; m=${m#GeForce }; m=${m#Radeon }; m=${m%"${m##*[! ]}"}
    echo "${m:-GPU}" | tr -d '"\\'
}

# the first supply of a type that powers the machine itself (a wireless mouse has a battery too: scope Device)
find_supply() {
    local p t s
    for p in "$SYS"/class/power_supply/*; do
        rv t "$p/type"; rv s "$p/scope"; [ "$t" = "$1" ] && [ "$s" != Device ] && { echo "$p"; return; }
    done
}

find_backlight() {
    local b t want
    for want in firmware platform raw; do for b in "$SYS"/class/backlight/*; do
        rv t "$b/type"; [ "$t" = "$want" ] && [[ ${b##*/} != nvidia* ]] && { echo "$b"; return; }
    done; done
}

describe() {
    local ac kbd max=0 k g kind d drv ctl out=
    ac=$(find_supply Mains); [ -n "$ac" ] || ac=$(find_supply USB)
    for k in "$SYS"/class/leds/*kbd_backlight; do [ -e "$k" ] && { kbd=$k; rv max "$k/max_brightness" 0; break; }; done
    find_gpus
    for g in "${gpus[@]}"; do
        IFS='|' read -r kind d drv <<<"$g"; rv ctl "$d/power/control"
        out+="${out:+,}{\"id\":\"${d##*/}\",\"kind\":\"$kind\",\"name\":\"$(gpu_name "$d" "$kind")\",\"sleeps\":$([ "$ctl" = auto ] && echo true || echo false),\"status\":\"$d/power/runtime_status\"}"
    done
    printf '{"ac":"%s","backlight":"%s","keyboard":"%s","keyboardMax":%s,"gpus":[%s]}\n' "$ac" "$(find_backlight)" "$kbd" "$max" "$out"
}

[ "${BASH_SOURCE[0]}" = "$0" ] && describe
true
