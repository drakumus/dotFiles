// The screen's brightness (perceived 0..1, same curve as brightnessctl -e4).
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: scr
    property bool known: false             // machine.sh has answered
    property string dir: ""                // the backlight's folder in /sys; "" = none
    onDirChanged: if (dir !== "") refresh(true)
    readonly property bool present: !known || dir !== ""      // assumed until known, so that nothing here is hidden and then shown
    property real blRaw: 0
    property real blMax: 1
    readonly property real level: blMax > 0 ? Math.pow(blRaw / blMax, 1 / 4) : 0

    // Read the real value. FileView.reload() is async (text() right after it
    // returns the previous read), so this uses a tiny process and an
    // optional callback that runs once the fresh value is in.
    function refresh(force, then) {
        // while our own writes are in flight the sysfs value is stale; keep
        // showing what we asked for instead of snapping back
        if (!force && (blWriter.running || Date.now() - lastWrite < 600)) { if (then) then(); return }
        if (known && dir === "") { if (then) then(); return }
        if (then) blReader.callbacks.push(then)
        if (dir !== "" && !blReader.running) blReader.running = true
    }
    Process {
        id: blReader
        property var callbacks: []
        command: ["cat", scr.dir + "/brightness", scr.dir + "/max_brightness"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split(/\s+/).map(x => parseInt(x))
                if (v.length === 2 && v[1] > 0) { scr.blRaw = v[0]; scr.blMax = v[1] }
                const cbs = blReader.callbacks; blReader.callbacks = []
                for (const f of cbs) f()
            }
        }
    }
    // Set a level. Writes are coalesced: one brightnessctl
    // at a time, and only the latest requested level is sent next, so
    // out-of-order processes can't leave the screen on an old value.
    property real wantLevel: -1
    property real sentLevel: -1
    property double lastWrite: 0
    function set(v) {
        v = Math.round(Math.max(0.02, Math.min(1, v)) * 100) / 100
        blRaw = Math.round(blMax * Math.pow(v, 4))          // optimistic
        wantLevel = v
        lastWrite = Date.now()
        if (!blWriter.running) writeNext()
    }
    function writeNext() {
        if (wantLevel < 0 || wantLevel === sentLevel) return
        sentLevel = wantLevel
        blWriter.command = ["brightnessctl", "-q", "-d", dir.split("/").pop(), "-e4", "-n2", "set", Math.round(wantLevel * 100) + "%"]
        blWriter.running = true
    }
    Process {
        id: blWriter
        onExited: { scr.lastWrite = Date.now(); scr.writeNext() }
    }
}
