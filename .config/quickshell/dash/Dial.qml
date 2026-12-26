// 270-degree dial of the crafted theme: a line etched in the stone that fills with glow, rough stone pips for
// ticks. Read-only for metrics; with `interactive` it becomes a knob (drag round the ring, scroll).
// `centerIcon` set = the centre is a button crystal (mute / unmute) that fires centerClicked and glows while
// not dimmed; the value is then printed in the ring's opening. Without it the value is etched at the centre.
import QtQuick
import "Craft.js" as Craft

Item {
    id: d
    property real value: 0                 // 0..1
    property bool interactive: false
    property bool dimmed: false
    property string centerText: Math.round(clamped * 100) + ""
    property string label: ""              // under the ring
    property string sublabel: ""           // printed in the ring's opening (read-only dials)
    property string centerIcon: ""         // if set: a button crystal at the centre
    property int ticks: 0
    signal moved(real v)
    signal centerClicked()

    implicitWidth: 120
    implicitHeight: 120

    readonly property real clamped: Math.max(0, Math.min(1, value))
    readonly property real size: Math.min(width, height)
    readonly property bool big: size >= 130
    readonly property real r: size * (ticks ? 0.345 : 0.41)
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real a0: Math.PI * 0.75
    readonly property real sw: Math.PI * 1.5
    readonly property string shownText: centerText.replace("%", "")           // no "%" outside the gauges
    readonly property bool glyphCentre: shownText.length > 0 && shownText.codePointAt(0) >= 0xE000   // an icon, not a number

    property bool dragging: false
    property real shown: clamped
    Behavior on shown { enabled: !d.dragging; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
        id: cv
        anchors.fill: parent
        readonly property bool act: d.interactive && (ma.pressed || ma.containsMouse)
        onActChanged: requestPaint()
        Connections { target: d; function onShownChanged() { cv.requestPaint() } function onDimmedChanged() { cv.requestPaint() } function onTicksChanged() { cv.requestPaint() } }
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const cx = d.cx, cy = d.cy, R = d.r
            const arc = (a, b) => (dx, dy) => { c.beginPath(); c.arc(cx + dx, cy + dy, R, a, b) }
            Craft.etch(c, arc(d.a0, d.a0 + d.sw), 3.2)
            if (d.shown > 0.005 && !d.dimmed) Craft.glowLine(c, arc(d.a0, d.a0 + d.sw * d.shown), 1.8, act)
            for (let i = 0; i < d.ticks; i++) {
                const t = i / (d.ticks - 1), a = d.a0 + d.sw * t, major = i % 5 === 0
                const r0 = R + 7, r1 = r0 + (major ? d.size * 0.058 : d.size * 0.034)
                Craft.stonePip(c, cx + Math.cos(a) * r0, cy + Math.sin(a) * r0, a, r1 - r0 + 1.5, major ? 4.2 : 3.0, t <= d.shown + 0.001 && !d.dimmed && d.shown > 0.005, i + 3)
            }
        }
    }

    // the value, etched at the centre (dials without a button)
    EtchedNum {
        visible: d.centerIcon === "" && !d.glyphCentre
        anchors.horizontalCenter: parent.horizontalCenter
        px: Math.round(d.size * 0.25); y: d.cy - px * 0.62
        t: d.shownText; fam: "Metamorphous"; opacity: d.dimmed ? 0.45 : 1
    }
    Text {      // ...or a status icon (wired, offline)
        visible: d.centerIcon === "" && d.glyphCentre
        anchors.centerIn: parent
        text: d.shownText; color: d.dimmed ? Theme.textDim : Theme.textBright
        font { family: Theme.font; pixelSize: Math.round(d.size * 0.22) }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: d.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        property bool onRing: false
        function valueAt(mx, my) {
            const deg = Math.atan2(my - d.cy, mx - d.cx) * 180 / Math.PI
            const rel = ((deg - 135) % 360 + 360) % 360
            if (rel > 270) return rel < 315 ? 1 : 0             // in the bottom gap: snap to the nearer end
            return rel / 270
        }
        onPressed: m => {
            onRing = Math.hypot(m.x - d.cx, m.y - d.cy) > d.r * 0.6
            if (onRing) { d.dragging = true; d.moved(valueAt(m.x, m.y)) }
        }
        onPositionChanged: m => {
            if (!pressed || !onRing) return
            const v = valueAt(m.x, m.y)
            if (Math.abs(v - d.clamped) < 0.5) d.moved(v)       // no wrap-around jumps through the gap
        }
        onReleased: m => {
            if (!onRing && d.centerIcon === "" && Math.hypot(m.x - d.cx, m.y - d.cy) <= d.r * 0.6) d.centerClicked()
            d.dragging = false
            onRing = false
        }
        onWheel: w => d.moved(Math.max(0, Math.min(1, d.clamped + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }

    // the button crystal (mute / unmute): lit while live
    Crystal {
        id: btn
        visible: d.centerIcon !== ""
        d: Math.round(d.size * (d.big ? 0.38 : 0.50))
        x: d.cx - width / 2; y: d.cy - height / 2
        glyph: d.centerIcon; frac: 0.46; seed: 5
        castR: width * 2.0
        glow: d.dimmed ? 0 : 1
        Behavior on glow { NumberAnimation { duration: 200 } }
        scale: btnMa.pressed ? 0.93 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        hint: btnMa.containsMouse ? 1 : 0
        Behavior on hint { NumberAnimation { duration: btnMa.containsMouse ? Theme.hoverIn : Theme.hoverOut; easing.type: Easing.InOutSine } }
        MouseArea { id: btnMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.centerClicked() }
    }
    // the knob: a small matching crystal at the end of the line
    Crystal {
        visible: d.interactive                  // every knob has one, the small dials too
        d: Math.max(10, Math.round(d.size * 0.105)); glyph: ""; seed: 9; glow: d.dimmed ? 0 : 1
        castR: d.big ? 30 : 18
        hint: ma.containsMouse || ma.pressed ? 1 : 0
        Behavior on hint { NumberAnimation { duration: (ma.containsMouse || ma.pressed) ? Theme.hoverIn : Theme.hoverOut; easing.type: Easing.InOutSine } }
        x: d.cx + Math.cos(d.a0 + d.sw * d.shown) * d.r - width / 2
        y: d.cy + Math.sin(d.a0 + d.sw * d.shown) * d.r - height / 2
    }

    // printed in the ring's opening: the value (button dials) or the sublabel
    Text {
        visible: d.big && text !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: d.height * 0.745
        text: d.centerIcon !== "" ? d.shownText : d.sublabel
        color: d.dimmed ? Theme.textDim : Theme.textMain; opacity: 0.9
        font { family: Theme.font; pixelSize: Theme.fine; letterSpacing: 2.5 }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: d.height * (d.big ? 0.93 : 0.84)
        text: d.label
        color: d.dimmed ? Theme.textDim : Theme.textMain; opacity: 0.9
        font { family: Theme.font; pixelSize: d.big ? Theme.fine : Theme.finer; letterSpacing: 2.5; capitalization: Font.AllUppercase }
    }
}
