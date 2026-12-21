// Thin themed slider: drag, click or scroll. value is 0..1. Fill uses the
// accent like every gauge/dial bar; the knob stays gold.
import QtQuick

Item {
    id: s
    property real value: 0
    property bool muted: false
    signal moved(real v)

    implicitHeight: 20
    readonly property real clamped: Math.max(0, Math.min(1, value))

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.track

        Rectangle {
            width: s.clamped * parent.width
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: s.muted ? Theme.gray : Qt.darker(Theme.accent, 1.45) }
                GradientStop { position: 1.0; color: s.muted ? Theme.gray : Theme.accent }
            }
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: 90 } }
        }
    }

    Rectangle {
        id: knob
        width: 14
        height: 14
        radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: s.clamped * (s.width - width)
        color: s.muted ? Theme.dim : Theme.goldSoft
        border.color: s.muted ? Theme.gray : Theme.amber
        border.width: 2
        scale: ma.pressed ? 1.25 : (ma.containsMouse ? 1.12 : 1.0)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
        Behavior on x { enabled: !ma.pressed; NumberAnimation { duration: 90 } }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function setFrom(mx) { s.moved(Math.max(0, Math.min(1, mx / width))) }
        onPressed: m => setFrom(m.x)
        onPositionChanged: m => { if (pressed) setFrom(m.x) }
        onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
