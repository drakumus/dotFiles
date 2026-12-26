// Horizontal gauge: label column | a trough of light cut in the stone under an engraved steel rule | value.
// The rule and its ticks (minor every 5%, major every 25%) are bright only as far as the value.
// Stacks well for lists of things (disks, cores) where dials would not.
import QtQuick
import QtQuick.Layouts
import "Craft.js" as Craft

Item {
    id: g

    property real value: 0                 // 0..1
    property string label: ""
    property string sublabel: ""
    property string valueText: Math.round(clamped * 100) + "%"
    property bool dimmed: false
    property real warnAt: 2                // > 1 disables the warning colour
    property int segments: 20

    readonly property real clamped: Math.max(0, Math.min(1, value))
    property bool critical: false          // force the warning colour whatever the value (a nearly empty battery)

    implicitHeight: Theme.sp(36)
    Layout.fillWidth: true
    opacity: dimmed ? 0.55 : 1

    RowLayout {
        anchors.fill: parent
        spacing: 12

        Column {
            Layout.preferredWidth: Theme.sp(112)
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            T {
                role: "title3"
                width: parent.width
                text: g.label
                elide: Text.ElideRight
            }
            T {
                role: "caption"
                width: parent.width
                text: g.sublabel
                visible: text !== ""
                elide: Text.ElideRight
            }
        }

        // a trough of abyssal light cut in the stone, under an engraved steel rule (ticks light up to the value)
        Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
            id: bar
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: 28
            property real shown: g.clamped
            Behavior on shown { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
            onShownChanged: requestPaint()
            onWidthChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()      // a row made while the panel is still hidden (by day, before the bolt lands) was never painted
            readonly property bool dim: g.dimmed
            onDimChanged: requestPaint()
            readonly property bool warn: g.critical || g.clamped >= g.warnAt
            onWarnChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"); c.reset()
                const y = 19, ry = 8, x0 = 8, x1 = width - 8
                const line = (a, b, yy) => (dx, dy) => { c.beginPath(); c.moveTo(a + dx, yy + dy); c.lineTo(b + dx, yy + dy) }
                // the trough: a deep channel cut in the stone. Its lower lip only shines where the light in it reaches,
                // i.e. up to the value; past that the cut reads by its own depth (hard dark edge, shadow under the top edge).
                const W = 11, xp = x0 + (x1 - x0) * shown, on = shown > 0.005 && !dim
                c.lineCap = "round"
                c.strokeStyle = Theme.lc("rgba(190,205,235,0.10)"); c.lineWidth = W; line(x0, x1, y)(0.9, 1.1); c.stroke()             // lip, unlit
                if (on) { c.save(); c.beginPath(); c.rect(0, 0, xp + 1, height); c.clip()
                    c.strokeStyle = Theme.lc(warn ? "rgba(255,170,130,0.40)" : "rgba(150,200,255,0.42)"); c.lineWidth = W; line(x0, x1, y)(0.9, 1.2); c.stroke(); c.restore() }   // lip, lit by the glow
                c.strokeStyle = Theme.lc("#010207"); c.lineWidth = W; line(x0, x1, y)(0, 0); c.stroke()                               // the cut's hard edge
                c.strokeStyle = Theme.lc("#0d1220"); c.lineWidth = W - 2.6; line(x0, x1, y)(0.5, 0.9); c.stroke()                     // its floor, a little lighter toward the bottom
                c.lineCap = "butt"; c.strokeStyle = Theme.lc("rgba(0,0,0,0.55)"); c.lineWidth = 2.2; line(x0 + 2, x1 - 2, y - W / 2 + 2.1)(0, 0); c.stroke()   // shadow under the top edge
                if (on) Craft.light(c, line(x0, xp, y), 4.5, warn)
                // the rule: engraved (dark) along its whole length, bright only as far as the value, like its ticks
                c.lineCap = "butt"
                c.strokeStyle = Theme.lc("rgba(210,222,245,0.28)"); c.lineWidth = 1.2; line(x0, x1, ry)(0.8, 0.8); c.stroke()
                c.strokeStyle = Theme.lc("#05060a"); c.lineWidth = 1.5; line(x0, x1, ry)(0, 0); c.stroke()
                if (on) Craft.steel(c, line(x0, xp, ry), 1.4)
                for (let i = 0; i <= g.segments; i++) {
                    const x = x0 + (x1 - x0) * i / g.segments, major = i % (g.segments / 4) === 0
                    Craft.notch(c, x, ry - (major ? 7 : 4), x, ry - 1, i / g.segments <= shown + 0.001 && !dim && shown > 0.005)
                }
                Craft.rivet(c, x0 - 3, y, 2.2); Craft.rivet(c, x1 + 3, y, 2.2)
            }
        }

        T {
            role: "title2"
            Layout.preferredWidth: Theme.sp(50)
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignRight
            text: g.valueText
            color: g.dimmed ? Theme.textDim : (g.critical || g.clamped >= g.warnAt ? Theme.criticalText : Theme.textMain)
        }
    }
}
