// Slider of the crafted theme: a line etched in the stone that fills with glow, a crystal as the knob.
// Drag, click or scroll. value is 0..1. The glow is white; abyssal blue while hovered or dragged.
import QtQuick

Item {
    id: s
    property real value: 0
    property bool muted: false
    signal moved(real v)

    implicitHeight: 22
    readonly property real clamped: Math.max(0, Math.min(1, value))
    readonly property real pad: 10
    property real shown: clamped
    Behavior on shown { enabled: !ma.pressed; NumberAnimation { duration: 90 } }

    SliderTrack {
        anchors.fill: parent
        pad: s.pad
        knobX: s.pad + (s.width - 2 * s.pad) * s.shown
        dark: s.muted
        active: ma.pressed || ma.containsMouse
        pressed: ma.pressed
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function setFrom(mx) { s.moved(Math.max(0, Math.min(1, (mx - s.pad) / (width - 2 * s.pad)))) }
        onPressed: m => setFrom(m.x)
        onPositionChanged: m => { if (pressed) setFrom(m.x) }
        onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
