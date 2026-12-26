// The graphics cards. A sleeping card is NEVER woken: its state is only read from runtime_status, and sysinfo.sh asks it for
// figures only when that already says active.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: g
    required property MachineStats stats
    readonly property var s: stats.raw
    // One entry per card, always all of them (zeros until the stats come). Bind a Repeater to count, not to the list: the
    // list is new with every sample.
    readonly property int count: list.length
    readonly property var list: [
        { label: "iGPU", detail: "Radeon", awake: true, busy: (s.igpuBusy ?? 0) / 100, temp: s.igpuTemp ?? 0, watts: -1 },      // watts -1: not measured
        { label: "RTX 3070", detail: "", awake: s.dgpuState === "active", busy: (s.dgpuUtil ?? 0) / 100, temp: s.dgpuTemp ?? 0, watts: s.dgpuPower ?? 0 }
    ]
    // always live, for the bar: the card that can sleep is awake (drawing power)
    property bool discreteAwake: false
    FileView { id: state; path: "/sys/bus/pci/devices/0000:01:00.0/power/runtime_status"; printErrors: false
        onLoaded: g.discreteAwake = text().trim() === "active" }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: state.reload() }
}
