// Slider locked to discrete steps (e.g. keyboard backlight off/low/med/high).
// Gold quarter-style ticks mark each stop and light up to the current one; the fill is the
// accent; the knob snaps with an ease. Drag, click or scroll.
import QtQuick

Item {
    id: s
    property int steps: 4                     // number of stops
    property int index: 0                     // current stop
    signal picked(int index)

    implicitHeight: 22
    readonly property real span: width - 12   // knob travel (6 px inset each side)
    function xOf(i) { return 6 + span * i / Math.max(1, steps - 1) }
    function nearest(px) { return Math.max(0, Math.min(steps - 1, Math.round((px - 6) / span * (steps - 1)))) }

    // live drag position (snaps on release)
    property real dragX: -1
    readonly property real knobX: dragX >= 0 ? dragX : xOf(index)

    Rectangle {                               // track
        id: track
        x: 6; width: s.span
        y: 8; height: 6; radius: 3
        color: Theme.track
    }
    Rectangle {                               // fill to the knob
        x: 6; y: 8; height: 6; radius: 3
        width: Math.max(0, s.knobX - 6)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.darker(Theme.accent, 1.45) }
            GradientStop { position: 1.0; color: Theme.accent }
        }
        Behavior on width { enabled: s.dragX < 0; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
    Repeater {                                // locked stops: gauge-style quarter ticks
        model: s.steps
        Item {
            required property int index
            readonly property bool lit: index <= s.index
            x: s.xOf(index); y: 6
            width: 1; height: 10                // overhangs the 6 px track by 2 px each side
            Rectangle {                         // glow
                anchors.centerIn: parent
                width: 5; height: parent.height + 2; radius: 2.5
                color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.45)
                opacity: parent.lit ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            Rectangle {
                anchors.fill: parent
                color: parent.lit ? Theme.goldSoft : Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.75)
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }
    }
    Rectangle {                               // knob
        x: s.knobX - 7; y: 4
        width: 14; height: 14; radius: 7
        color: Theme.goldSoft
        border.color: Theme.amber
        border.width: 1
        scale: ma.pressed ? 1.2 : (ma.containsMouse ? 1.08 : 1)
        Behavior on x { enabled: s.dragX < 0; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 100 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: m => s.dragX = Math.max(6, Math.min(6 + s.span, m.x))
        onPositionChanged: m => { if (pressed) s.dragX = Math.max(6, Math.min(6 + s.span, m.x)) }
        onReleased: m => {
            const i = s.nearest(Math.max(6, Math.min(6 + s.span, m.x)))
            s.dragX = -1
            if (i !== s.index) s.picked(i)
        }
        onWheel: w => {
            const i = Math.max(0, Math.min(s.steps - 1, s.index + (w.angleDelta.y > 0 ? 1 : -1)))
            if (i !== s.index) s.picked(i)
        }
    }
}
