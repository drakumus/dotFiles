#!/bin/bash
# One JSON line of system stats for the quickshell dash (System tab).
# Cheap on purpose: /proc, /sys and df. Where things are is found by looking (machine.sh). nvidia-smi only runs when the card is
# ALREADY awake: querying it would otherwise wake it out of runtime suspend.
. "$(dirname "${BASH_SOURCE[0]}")/machine.sh"
num() { [[ $1 =~ ^-?[0-9.]+$ ]] && echo "$1" || echo 0; }

# CPU: raw cumulative counters; the dash diffs consecutive samples.
read -r _ u n s i io irq sirq stl _ < /proc/stat
cpu_total=$((u + n + s + i + io + irq + sirq + stl))
cpu_idle=$((i + io))

eval "$(awk '/^MemTotal:/{print "mem_total="$2} /^MemAvailable:/{print "mem_avail="$2}
             /^SwapTotal:/{print "swap_total="$2} /^SwapFree:/{print "swap_free="$2}' /proc/meminfo)"

# Real filesystems, one entry per device (btrfs subvolumes share a device:
# keep the first mount, which df lists as / for the root disk).
disks=$(df -B1 --output=source,fstype,size,used,target 2>/dev/null | awk '
    NR > 1 && $1 ~ /^\/dev\// && !seen[$1]++ {
        t = $5; for (i = 6; i <= NF; i++) t = t " " $i
        gsub(/"/, "", t)
        printf "%s{\"dev\":\"%s\",\"fs\":\"%s\",\"size\":%s,\"used\":%s,\"mount\":\"%s\"}", (n++ ? "," : ""), $1, $2, $3, $4, t
    }')

# Sensors, by what they are. One that is not there is null, not 0. Fans: the machine's own (a card's fan is behind its driver).
cpu_temp=null; nvme_temp=null; fans=()
for h in "$SYS"/class/hwmon/hwmon*; do
    rv name "$h/name"
    case $name in
        k10temp|coretemp|zenpower|cpu_thermal) [ $cpu_temp = null ] && { rv t "$h/temp1_input" 0; cpu_temp=$((t / 1000)); } ;;
        nvme) [ $nvme_temp = null ] && { rv t "$h/temp1_input" 0; nvme_temp=$((t / 1000)); } ;;
        amdgpu|nouveau|i915|xe) ;;
        *) for f in "$h"/fan*_input; do [ -e "$f" ] && { rv t "$f" 0; fans+=("$(num "$t")"); }; done ;;
    esac
done
# a desktop board lists every header: keep those that turn, three at most
if [ ${#fans[@]} -gt 2 ]; then turning=(); for t in "${fans[@]}"; do [ "$t" != 0 ] && turning+=("$t"); done; fans=("${turning[@]:0:3}"); [ ${#fans[@]} = 0 ] && fans=(0); fi
fans=$(IFS=,; echo "${fans[*]}")

# Graphics cards. igpu_*/dgpu_*: the first of each kind, as the lock screen reads them.
igpu_busy=null; igpu_temp=0; dgpu_state=null; dgpu_util=0; dgpu_temp=0; dgpu_power=0; cards=
find_gpus
for g in "${gpus[@]}"; do
    IFS='|' read -r kind d drv <<<"$g"
    rv state "$d/power/runtime_status"; busy=0; temp=0; watts=-1; awake=true
    case $state in suspended|suspending|resuming) awake=false ;; esac
    if $awake && [ "$drv" = nvidia ]; then
        IFS=', ' read -r busy temp watts < <(nvidia-smi -i "${d##*/}" --query-gpu=utilization.gpu,temperature.gpu,power.draw \
            --format=csv,noheader,nounits 2>/dev/null)
    elif $awake; then
        rv busy "$d/gpu_busy_percent" 0
        for h in "$d"/hwmon/hwmon*; do
            rv t "$h/temp1_input" 0; temp=$((t / 1000))
            [ $kind = discrete ] && { rv t "$h/power1_average"; [ -n "$t" ] || rv t "$h/power1_input" 0; watts=$((t / 1000000)); }
        done
    fi
    busy=$(num "$busy"); temp=$(num "$temp"); watts=$(num "$watts")
    cards+="${cards:+,}{\"id\":\"${d##*/}\",\"awake\":$awake,\"busy\":$busy,\"temp\":$temp,\"watts\":$watts}"
    if [ $kind = integrated ]; then [ $igpu_busy = null ] && { igpu_busy=$busy; igpu_temp=$temp; }
    elif [ "$dgpu_state" = null ]; then dgpu_state=$($awake && echo '"active"' || echo '"suspended"'); dgpu_util=$busy; dgpu_temp=$temp; $awake && dgpu_power=$watts; fi
done

# Battery, in uWh and uW. Some report charge (uAh) and current instead: times the voltage.
b=$(find_supply Battery); bat_cap=null; bat_status=; bat_power=0; bat_now=0; bat_full=0; bat_design=0; bat_limit=0
if [ -n "$b" ]; then
    rv bat_cap "$b/capacity" 0; rv bat_status "$b/status"; rv bat_limit "$b/charge_control_end_threshold" 0
    if [ -e "$b/energy_full" ]; then
        rv bat_power "$b/power_now" 0; rv bat_now "$b/energy_now" 0; rv bat_full "$b/energy_full" 0; rv bat_design "$b/energy_full_design" 0
    else
        rv v "$b/voltage_min_design"; [ -n "$v" ] || rv v "$b/voltage_now" 0; v=$((v / 1000))
        rv t "$b/current_now" 0; bat_power=$((${t#-} * v / 1000)); rv t "$b/charge_now" 0; bat_now=$((t * v / 1000))
        rv t "$b/charge_full" 0; bat_full=$((t * v / 1000)); rv t "$b/charge_full_design" 0; bat_design=$((t * v / 1000))
    fi
fi

swap_kind=; while read -r dev _; do [[ $dev == /dev/* ]] && { [[ $dev == /dev/zram* ]] && swap_kind=zram || { swap_kind=; break; }; }; done < /proc/swaps

read -r load1 load5 load15 _ < /proc/loadavg
read -r uptime _ < /proc/uptime

printf '{"cpuTotal":%s,"cpuIdle":%s,"cpuTemp":%s,"cores":%s,' "$cpu_total" "$cpu_idle" "$cpu_temp" "$(nproc)"
printf '"memTotal":%s,"memAvail":%s,"swapTotal":%s,"swapFree":%s,' "$mem_total" "$mem_avail" "$swap_total" "$swap_free"
printf '"disks":[%s],"nvmeTemp":%s,' "$disks" "$nvme_temp"
printf '"swapKind":"%s","fans":[%s],"gpus":[%s],' "$swap_kind" "$fans" "$cards"
printf '"igpuBusy":%s,"igpuTemp":%s,"dgpuState":%s,"dgpuUtil":%s,"dgpuTemp":%s,"dgpuPower":%s,' \
    "$igpu_busy" "$igpu_temp" "$dgpu_state" "$dgpu_util" "$dgpu_temp" "$dgpu_power"
printf '"batCap":%s,"batStatus":"%s","batPower":%s,' "$bat_cap" "$bat_status" "$bat_power"
printf '"batNow":%s,"batFull":%s,"batDesign":%s,"batLimit":%s,' "$bat_now" "$bat_full" "$bat_design" "$bat_limit"
printf '"load":[%s,%s,%s],"uptime":%s,"kernel":"%s"}\n' "$load1" "$load5" "$load15" "$uptime" "$(uname -r)"
