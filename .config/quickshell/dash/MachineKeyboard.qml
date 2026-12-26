// The keyboard's backlight: 0 off .. max. Driven with brightnessctl, unless the machine's own file (host.json, "keyboard")
// names the maker's tool.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: kb
    property bool known: false             // machine.sh has answered
    property string dir: ""                // its folder in /sys; "" = none
    property int max: 3
    property var how: ({})                 // { levels, set, light }: see Machine.qml
    readonly property bool present: !known || dir !== ""      // assumed until known, so that nothing here is hidden and then shown
    readonly property int steps: max + 1
    property int level: 0
    function refresh() { file.reload() }          // the value lands in onLoaded
    function own(n) { return how.set.replace("%", (how.levels ?? [])[n] ?? n) }
    function set(n) {
        level = n
        if (how.set) Quickshell.execDetached(["sh", "-c", own(n)])
        else if (dir) Quickshell.execDetached(["brightnessctl", "-q", "-d", dir.split("/").pop(), "set", String(n)])
    }
    // ...and in the machine's colour, for when it comes on by itself
    function lightUp(n) {
        if (how.set && how.light) { level = n; Quickshell.execDetached(["sh", "-c", how.light + " && " + own(n)]) }
        else set(n)
    }
    FileView {
        id: file
        path: kb.dir ? kb.dir + "/brightness" : ""
        printErrors: false
        onLoaded: kb.level = parseInt(text()) || 0
    }
}
