// Slider of the crafted theme: a line etched in the stone that fills with glow, a crystal as the knob.
// Drag, click or scroll. value is 0..1. The glow is white; abyssal blue while hovered or dragged.
import QtQuick
import "Craft.js" as Craft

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

    Canvas {
        id: cv
        anchors.fill: parent
        readonly property bool act: ma.pressed || ma.containsMouse
        onActChanged: requestPaint()
        Connections { target: s; function onShownChanged() { cv.requestPaint() } function onMutedChanged() { cv.requestPaint() } }
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const y = height / 2, x0 = s.pad, x1 = width - s.pad
            const line = (a, b) => (dx, dy) => { c.beginPath(); c.moveTo(a + dx, y + dy); c.lineTo(b + dx, y + dy) }
            Craft.etch(c, line(x0, x1), 3.2)
            if (!s.muted && s.shown > 0.005) Craft.glowLine(c, line(x0, x0 + (x1 - x0) * s.shown), 1.8, act)
        }
    }
    Crystal {
        d: 18; glyph: ""; seed: 3; castR: 32; hint: ma.containsMouse || ma.pressed ? 1 : 0
        glow: s.muted ? 0 : 1
        opacity: s.muted ? 0.7 : 1
        x: s.pad + (s.width - 2 * s.pad) * s.shown - 9
        y: (s.height - 18) / 2
        scale: ma.pressed ? 1.2 : (ma.containsMouse ? 1.1 : 1.0)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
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
