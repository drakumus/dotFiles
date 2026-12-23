// Slider locked to discrete steps (e.g. keyboard backlight off/low/med/high), crafted theme:
// the etched line of glow, a steel rivet over each stop, a crystal knob that snaps. Drag, click or scroll.
import QtQuick
import "Craft.js" as Craft

Item {
    id: s
    property int steps: 4                     // number of stops
    property int index: 0                     // current stop
    signal picked(int index)

    implicitHeight: 26
    readonly property real span: width - 20   // knob travel (10 px inset each side)
    function xOf(i) { return 10 + span * i / Math.max(1, steps - 1) }
    function nearest(px) { return Math.max(0, Math.min(steps - 1, Math.round((px - 10) / span * (steps - 1)))) }

    // live drag position (snaps on release)
    property real dragX: -1
    property real knobX: dragX >= 0 ? dragX : xOf(index)
    Behavior on knobX { enabled: s.dragX < 0; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Canvas {
        id: cv
        anchors.fill: parent
        readonly property bool act: ma.pressed || ma.containsMouse
        onActChanged: requestPaint()
        Connections { target: s; function onKnobXChanged() { cv.requestPaint() } function onStepsChanged() { cv.requestPaint() } }
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const y = 16
            const line = (a, b) => (dx, dy) => { c.beginPath(); c.moveTo(a + dx, y + dy); c.lineTo(b + dx, y + dy) }
            Craft.etch(c, line(10, 10 + s.span), 3.2)
            if (s.knobX > 11) Craft.glowLine(c, line(10, s.knobX), 1.8, act)
            for (let i = 0; i < s.steps; i++) Craft.rivet(c, s.xOf(i), y - 10, 2.0)
        }
    }
    Crystal {
        d: 18; glyph: ""; seed: 3; castR: 32; hint: ma.containsMouse || ma.pressed ? 1 : 0; glow: 1
        x: s.knobX - 9; y: 7
        scale: ma.pressed ? 1.2 : (ma.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 100 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: m => s.dragX = Math.max(10, Math.min(10 + s.span, m.x))
        onPositionChanged: m => { if (pressed) s.dragX = Math.max(10, Math.min(10 + s.span, m.x)) }
        onReleased: m => {
            const i = s.nearest(Math.max(10, Math.min(10 + s.span, m.x)))
            s.dragX = -1
            if (i !== s.index) s.picked(i)
        }
        onWheel: w => {
            const i = Math.max(0, Math.min(s.steps - 1, s.index + (w.angleDelta.y > 0 ? 1 : -1)))
            if (i !== s.index) s.picked(i)
        }
    }
}
