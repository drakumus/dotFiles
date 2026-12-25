// A small chevron marking that a list goes on that way. Rest the pointer on it (or click) and the list steps along.
// `up`: which way; `more`: there is more that way (it shows only then); `step()` is asked for one row at a time.
import QtQuick

Item {
    id: ar
    property bool up: false
    property bool more: false
    signal step()
    width: 96; height: 15
    opacity: more ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 140 } }
    Text {
        anchors.centerIn: parent
        text: ar.up ? "\uf077" : "\uf078"
        color: hov.hovered ? Theme.title : Theme.textBright
        opacity: hov.hovered ? 1 : 0.85
        font { family: Theme.font; pixelSize: Theme.small }
        style: Text.Outline; styleColor: Qt.rgba(0.02, 0.03, 0.06, 0.6)
        Behavior on color { HoverFade { on: hov.hovered } }
        Behavior on opacity { NumberAnimation { duration: hov.hovered ? Theme.kindle : Theme.hoverOut } }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: ar.step() }
    Timer { interval: 120; repeat: true; running: hov.hovered && ar.more; onTriggered: ar.step() }
}
