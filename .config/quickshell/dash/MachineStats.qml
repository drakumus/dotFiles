// System figures from sysinfo.sh, polled only while someone is `watching` (the System tab).
import QtQuick
import Quickshell

Scope {
    id: st
    property bool watching: false
    property var raw: ({})                 // sysinfo.sh's line, parsed; {} until the first one
    property real cpu: 0                   // busy, 0..1, between the last two samples
    property real prevTotal: 0
    property real prevIdle: 0
    readonly property int cpuTemp: raw.cpuTemp ?? 0
    readonly property string swapKind: "zram"
    // whatever else this machine can measure, ready to show
    readonly property var sensors: [
        { label: "FANS", value: (raw.fanCpu ?? 0) + " / " + (raw.fanGpu ?? 0) + " rpm" },
        { label: "NVME", value: (raw.nvmeTemp ?? 0) + "°C" }
    ]
    JsonPoll {
        command: [Quickshell.shellDir + "/sysinfo.sh"]
        interval: 1500
        active: st.watching
        onGot: j => {
            if (st.prevTotal > 0 && j.cpuTotal > st.prevTotal)
                st.cpu = 1 - (j.cpuIdle - st.prevIdle) / (j.cpuTotal - st.prevTotal)
            st.prevTotal = j.cpuTotal
            st.prevIdle = j.cpuIdle
            st.raw = j
        }
    }
}
