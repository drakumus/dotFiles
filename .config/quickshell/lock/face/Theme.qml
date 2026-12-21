// Palette for the lock/login face: a copy of the dash's Theme.qml values
// (plain QtObject so SDDM can load it; registered as a singleton in qmldir).
pragma Singleton
import QtQuick

QtObject {
    readonly property color gold:     "#dec38b"
    readonly property color goldSoft: "#f1e5ac"
    readonly property color amber:    "#b88d3e"
    readonly property color gray:     "#595959"
    readonly property color bg:       "#1f2030"
    readonly property color surface:  Qt.rgba(1, 1, 1, 0.04)
    readonly property color hover:    Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.10)
    readonly property color track:    "#34353f"
    readonly property color text:     "#ffffff"
    readonly property color dim:      "#8a8a8a"
    readonly property color accent:   "#7fa6cf"
    readonly property color critical: "#c0616b"
    readonly property string font:    "JetBrainsMono Nerd Font"
    readonly property string dialStyle: "ticked"
}
