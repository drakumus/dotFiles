// The keyboard's backlight: 0 off .. 3 high.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: kb
    readonly property var names: ["off", "low", "med", "high"]
    readonly property int steps: names.length
    property bool present: true            // until the first read says otherwise
    property int level: 0
    function refresh() { file.reload() }          // the value lands in onLoaded
    function set(n) {
        level = n
        Quickshell.execDetached(["asusctl", "leds", "set", names[n]])
    }
    // ...and in the theme's gold, for when it comes on by itself
    function lightUp(n) {
        level = n
        Quickshell.execDetached(["sh", "-c", "asusctl aura effect static -c dec38b && asusctl leds set " + names[n]])
    }
    FileView {
        id: file
        path: "/sys/class/leds/asus::kbd_backlight/brightness"
        printErrors: false
        onLoaded: { kb.present = true; kb.level = parseInt(text()) || 0 }
        onLoadFailed: kb.present = false
    }
}
