// The graphics cards. A sleeping card is NEVER woken: its state is only read from runtime_status, and sysinfo.sh asks it for
// figures only when that already says active.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: g
    required property MachineStats stats
    property var cards: []                 // from machine.sh: { id, kind, name, sleeps, status }
    property var names: ({})               // the machine's own names for them, by id
    // One entry per card the machine has (zeros until the stats come). Bind a Repeater to count, not to the list: the list
    // is new with every sample.
    readonly property int count: cards.length
    readonly property var list: cards.map(c => {
        const now = stats.raw.gpus?.find(x => x.id === c.id), own = c.kind === "integrated", name = names[c.id] ?? c.name
        return { label: own ? "iGPU" : name, detail: own ? name : "", awake: now?.awake ?? own, busy: (now?.busy ?? 0) / 100, temp: now?.temp ?? 0, watts: now?.watts ?? -1 }      // watts -1: not measured
    })
    // Always live, for the bar: a card that can sleep is awake (drawing power). One that never sleeps, as in most desktops,
    // has nothing to tell.
    readonly property var sleeper: cards.find(c => c.sleeps && c.kind === "discrete") ?? null
    property bool discreteAwake: false
    FileView { id: state; path: g.sleeper?.status ?? ""; printErrors: false
        onLoaded: g.discreteAwake = text().trim() === "active"
        onLoadFailed: g.discreteAwake = false }
    Timer { interval: 3000; running: g.sleeper !== null; repeat: true; onTriggered: state.reload() }
}
