#!/bin/bash
# One JSON line of system stats for the quickshell dash (System tab).
# Cheap on purpose: /proc, /sys, df and one DBus property. nvidia-smi only runs
# when the dGPU is ALREADY awake -- querying it would otherwise wake the
# RTX 3070 out of runtime suspend (see ~/.config/waybar/gpu_status.sh).

hw() { for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name" 2>/dev/null)" = "$1" ] && { echo "$h"; return; }; done; }
rd() { local v; v=$(cat "$1" 2>/dev/null); echo "${v:-0}"; }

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

k10=$(hw k10temp); amd=$(hw amdgpu); asus=$(hw asus); nvme=$(hw nvme)
cpu_temp=$(( $(rd "$k10/temp1_input") / 1000 ))
igpu_temp=$(( $(rd "$amd/temp1_input") / 1000 ))
nvme_temp=$(( $(rd "$nvme/temp1_input") / 1000 ))
fan_cpu=$(rd "$asus/fan1_input")
fan_gpu=$(rd "$asus/fan2_input")
igpu_busy=$(rd /sys/class/drm/card1/device/gpu_busy_percent)

dgpu_state=$(rd /sys/bus/pci/devices/0000:01:00.0/power/runtime_status)
dgpu_util=0; dgpu_temp=0; dgpu_power=0
if [ "$dgpu_state" = "active" ]; then
    IFS=', ' read -r dgpu_util dgpu_temp dgpu_power < <(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,power.draw \
        --format=csv,noheader,nounits 2>/dev/null)
fi

bat_cap=$(rd /sys/class/power_supply/BAT0/capacity)
bat_status=$(rd /sys/class/power_supply/BAT0/status)
bat_power=$(rd /sys/class/power_supply/BAT0/power_now)
bat_now=$(rd /sys/class/power_supply/BAT0/energy_now)
bat_full=$(rd /sys/class/power_supply/BAT0/energy_full)
bat_design=$(rd /sys/class/power_supply/BAT0/energy_full_design)
bat_limit=$(rd /sys/class/power_supply/BAT0/charge_control_end_threshold)

read -r load1 load5 load15 _ < /proc/loadavg
read -r uptime _ < /proc/uptime

profile=$(busctl get-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles \
    org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null | awk -F'"' '{print $2}')

printf '{"cpuTotal":%s,"cpuIdle":%s,"cpuTemp":%s,"cores":%s,' "$cpu_total" "$cpu_idle" "$cpu_temp" "$(nproc)"
printf '"memTotal":%s,"memAvail":%s,"swapTotal":%s,"swapFree":%s,' "$mem_total" "$mem_avail" "$swap_total" "$swap_free"
printf '"disks":[%s],"nvmeTemp":%s,' "$disks" "$nvme_temp"
printf '"igpuBusy":%s,"igpuTemp":%s,"dgpuState":"%s","dgpuUtil":%s,"dgpuTemp":%s,"dgpuPower":%s,' \
    "$igpu_busy" "$igpu_temp" "$dgpu_state" "${dgpu_util:-0}" "${dgpu_temp:-0}" "${dgpu_power:-0}"
printf '"fanCpu":%s,"fanGpu":%s,' "$fan_cpu" "$fan_gpu"
printf '"batCap":%s,"batStatus":"%s","batPower":%s,' "$bat_cap" "$bat_status" "$bat_power"
printf '"batNow":%s,"batFull":%s,"batDesign":%s,"batLimit":%s,' "$bat_now" "$bat_full" "$bat_design" "$bat_limit"
printf '"load":[%s,%s,%s],"uptime":%s,"profile":"%s","kernel":"%s"}\n' "$load1" "$load5" "$load15" "$uptime" "$profile" "$(uname -r)"
