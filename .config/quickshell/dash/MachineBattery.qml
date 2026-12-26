// The battery and the charger. `percent` and `onAC` are always live (UPower, by events); the figures under "in detail" come with
// the stats, so only while those are watched.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Scope {
    id: bat
    required property MachineStats stats
    property string ac: ""                 // the charger's folder in /sys; "" = none found
    // Assumed while UPower has not answered yet, so that nothing here is hidden and then shown; no answer in 5 s = none.
    readonly property bool present: UPower.displayDevice?.ready ? UPower.displayDevice.isLaptopBattery : !waited
    property bool waited: false
    Timer { interval: 5000; running: true; onTriggered: bat.waited = true }
    readonly property int percent: Math.round(100 * (UPower.displayDevice?.percentage ?? 0))
    readonly property bool onAC: !UPower.onBattery

    // ---- in detail
    readonly property var s: stats.raw
    readonly property real charge: percent / 100                  // the same figure as on the bar
    readonly property string state: s.batStatus ?? ""             // the kernel's word: Charging, Discharging, Not charging, Full
    readonly property bool charging: state === "Charging" || state === "Full" || state === "Not charging"      // on the charger, filling or held
    readonly property real watts: (s.batPower ?? 0) / 1e6
    readonly property real fullWh: (s.batFull ?? 0) / 1e6
    readonly property real designWh: (s.batDesign ?? 0) / 1e6
    readonly property real health: s.batDesign ? s.batFull / s.batDesign : 0
    readonly property int limit: s.batLimit || 100                // where charging stops, %
    readonly property real hoursLeft: {                           // to empty, or to the limit; -1 = neither
        const p = s.batPower ?? 0
        if (p <= 0) return -1
        if (state === "Discharging") return s.batNow / p
        if (state === "Charging") return Math.max(0, (s.batFull * limit / 100 - s.batNow) / p)
        return -1
    }

    // ---- the charger going in or out: said once, at the moment it happens (never at start)
    signal plugged(bool on)
    property bool acOn: true
    property bool acKnown: false
    FileView {
        id: acFile
        path: bat.ac ? bat.ac + "/online" : ""
        printErrors: false
        onLoaded: {
            const now = text().trim() === "1", changed = bat.acKnown && now !== bat.acOn
            bat.acOn = now
            bat.acKnown = true
            if (changed) bat.plugged(now)
        }
    }
    // Instant: udev announces plug/unplug (power_supply events); re-read then.
    // The slow poll below is only a fallback in case the monitor dies.
    Process {
        id: acEvents
        running: bat.ac !== "" && bat.present
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=power_supply"]
        stdout: SplitParser { onRead: line => { if (line.indexOf("power_supply") >= 0) acDebounce.restart() } }
        onExited: acRestart.start()
    }
    Timer { id: acDebounce; interval: 150; onTriggered: acFile.reload() }
    Timer { id: acRestart; interval: 5000; onTriggered: acEvents.running = Qt.binding(() => bat.ac !== "" && bat.present) }
    Timer { interval: 15000; repeat: true; running: bat.ac !== "" && bat.present; triggeredOnStart: true; onTriggered: acFile.reload() }
}
