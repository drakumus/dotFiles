// 270-degree gauge, DISPLAY ONLY: copied from the dash's Dial.qml with every
// input handler removed (lock screen: nothing here may change anything).
import QtQuick
import QtQuick.Shapes

Item {
    id: d
    property real value: 0                 // 0..1
    property bool interactive: false
    property bool dimmed: false
    property string centerText: Math.round(clamped * 100) + "%"
    property string label: ""              // in the gap at the bottom
    property string sublabel: ""           // under the centre value
    property int ticks: 0                  // gauge tick marks (ticked style only)
    property string style: Theme.dialStyle // "ticked" | "ring" | "segments"
    readonly property int tickCount: style === "ticked" ? ticks : 0
    readonly property int segCount: Math.max(12, Math.round(size / 6))
    property color accent: Theme.accent   // arc; tick pips stay gold
    property color warnAccent: "#e0805a"   // used past warnAt
    property real warnAt: 2                // >1 = never

    implicitWidth: 120
    implicitHeight: 120

    readonly property real clamped: Math.max(0, Math.min(1, value))
    readonly property real startAngle: 135      // Qt angles: 0 = 3 o'clock, clockwise
    readonly property real sweep: 270
    readonly property real size: Math.min(width, height)
    readonly property real thickness: Math.max(4, size * (style === "ring" ? 0.11 : style === "segments" ? 0.095 : 0.075))
    readonly property real r: size / 2 - thickness / 2 - (tickCount > 0 ? thickness * 1.5 : (style === "ring" ? thickness * 0.8 : 3))
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property color arcColor: dimmed ? Theme.gray : (clamped >= warnAt ? warnAccent : accent)

    property bool dragging: false
    property real shown: clamped
    Behavior on shown { enabled: !d.dragging; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

    // Tick marks (lit up to the current value).
    Repeater {
        model: d.tickCount
        Item {
            required property int index
            readonly property real frac: d.tickCount > 1 ? index / (d.tickCount - 1) : 0
            x: d.cx; y: d.cy; width: 0; height: 0
            rotation: d.startAngle + d.sweep * frac + 90
            Rectangle {
                width: Math.max(1.5, d.thickness * 0.28)
                height: d.thickness * (index % 5 === 0 ? 0.9 : 0.55)
                radius: width / 2
                x: -width / 2
                y: -(d.r + d.thickness * 0.95 + height)
                color: parent.frac <= d.shown + 0.001 && !d.dimmed ? Theme.gold : Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.16)
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }

    Shape {
        anchors.fill: parent
        visible: d.style !== "segments"
        preferredRendererType: Shape.CurveRenderer

        ShapePath {   // track
            strokeColor: Theme.track
            strokeWidth: d.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: d.cx; centerY: d.cy; radiusX: d.r; radiusY: d.r; startAngle: d.startAngle; sweepAngle: d.sweep }
        }
        ShapePath {   // soft glow under the value arc (echoes waybar's text-shadow glow)
            strokeColor: d.shown > 0.03 && !d.dimmed
                         ? Qt.rgba(d.arcColor.r, d.arcColor.g, d.arcColor.b, d.style === "ring" ? 0.22 : 0.13) : "transparent"
            strokeWidth: d.thickness * (d.style === "ring" ? 2.2 : 1.7)
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: d.cx; centerY: d.cy; radiusX: d.r; radiusY: d.r; startAngle: d.startAngle; sweepAngle: d.sweep * d.shown }
        }
        ShapePath {   // value
            strokeColor: d.shown > 0.004 ? d.arcColor : "transparent"
            strokeWidth: d.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: d.cx; centerY: d.cy; radiusX: d.r; radiusY: d.r; startAngle: d.startAngle; sweepAngle: d.sweep * d.shown }
        }
    }

    // Segmented "LED" ring: separate blocks that light up like a VU meter.
    Repeater {
        model: d.style === "segments" ? d.segCount : 0
        Shape {
            id: seg
            required property int index
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property real step: d.sweep / d.segCount
            readonly property bool lit: !d.dimmed && (index + 0.5) / d.segCount <= d.shown
            ShapePath {
                strokeColor: seg.lit ? d.arcColor : Theme.track
                strokeWidth: d.thickness
                fillColor: "transparent"
                capStyle: ShapePath.FlatCap
                PathAngleArc {
                    centerX: d.cx; centerY: d.cy; radiusX: d.r; radiusY: d.r
                    startAngle: d.startAngle + index * seg.step + seg.step * 0.18
                    sweepAngle: seg.step * 0.64
                }
            }
            ShapePath {   // per-segment glow
                strokeColor: seg.lit ? Qt.rgba(d.arcColor.r, d.arcColor.g, d.arcColor.b, 0.09) : "transparent"
                strokeWidth: d.thickness * 1.5
                fillColor: "transparent"
                capStyle: ShapePath.FlatCap
                PathAngleArc {
                    centerX: d.cx; centerY: d.cy; radiusX: d.r; radiusY: d.r
                    startAngle: d.startAngle + index * seg.step + seg.step * 0.12
                    sweepAngle: seg.step * 0.76
                }
            }
        }
    }

    // Knob at the end of the arc (interactive dials only).
    Rectangle {
        visible: d.interactive
        readonly property real a: (d.startAngle + d.sweep * d.shown) * Math.PI / 180
        width: d.thickness * 2.1
        height: width
        radius: width / 2
        x: d.cx + d.r * Math.cos(a) - width / 2
        y: d.cy + d.r * Math.sin(a) - height / 2
        color: d.dimmed ? Theme.dim : Theme.goldSoft
        border.color: d.dimmed ? Theme.gray : Theme.amber
        border.width: 2
        scale: false ? 1.2 : (false ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuint } }
    }

    Column {
        anchors.centerIn: parent
        spacing: 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: d.centerText
            color: d.dimmed ? Theme.dim : Theme.goldSoft
            font { family: Theme.font; pixelSize: Math.round(d.size * 0.19); bold: true }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: d.sublabel !== ""
            text: d.sublabel
            color: Theme.dim
            font { family: Theme.font; pixelSize: Math.max(9, Math.round(d.size * 0.085)) }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: d.size * 0.02
        text: d.label
        color: d.dimmed ? Theme.dim : Theme.gold
        font { family: Theme.font; pixelSize: Math.max(9, Math.round(d.size * 0.09)); bold: true; letterSpacing: 1.5 }
    }
}
