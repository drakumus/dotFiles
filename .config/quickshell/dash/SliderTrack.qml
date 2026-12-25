// What every crafted slider looks like: a line etched in the stone that fills with glow up to the knob (white;
// abyssal blue while `active`), a crystal for the knob, and optionally a steel rivet over each stop. The sliders
// themselves (GoldSlider, which keeps its old name, and SteppedSlider) add only how the pointer moves the knob.
import QtQuick
import "Craft.js" as Craft

Item {
    id: tr
    property real knobX: pad                // centre of the knob, px
    property real lineY: height / 2
    property real pad: 10                   // the line runs from pad to width - pad
    property bool dark: false               // no glow (muted)
    property bool active: false             // hovered or dragged
    property bool pressed: false
    property var rivets: []                 // x of each stop

    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
        id: cv
        anchors.fill: parent
        readonly property var watch: [tr.knobX, tr.dark, tr.active, tr.rivets, tr.lineY]
        onWatchChanged: requestPaint(); onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const y = tr.lineY
            const line = (a, b) => (dx, dy) => { c.beginPath(); c.moveTo(a + dx, y + dy); c.lineTo(b + dx, y + dy) }
            Craft.etch(c, line(tr.pad, width - tr.pad), 3.2)
            if (!tr.dark && tr.knobX > tr.pad + 1) Craft.glowLine(c, line(tr.pad, tr.knobX), 1.8, tr.active)
            for (const x of tr.rivets) Craft.rivet(c, x, y - 10, 2.0)
        }
    }
    Crystal {
        d: 18; glyph: ""; seed: 3; castR: 32
        hint: tr.active ? 1 : 0
        Behavior on hint { NumberAnimation { duration: tr.active ? Theme.hoverIn : Theme.hoverOut; easing.type: Easing.InOutSine } }
        glow: tr.dark ? 0 : 1
        opacity: tr.dark ? 0.7 : 1
        x: tr.knobX - 9; y: tr.lineY - 9
        scale: tr.pressed ? 1.2 : (tr.active ? 1.1 : 1.0)
        Behavior on scale { NumberAnimation { duration: tr.pressed ? 120 : Theme.hoverIn; easing.type: Easing.OutCubic } }
    }
}
