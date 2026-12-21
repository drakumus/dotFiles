// Horizontal gauge: label column | bar with a tick ruler laid over it | value.
// Minor ticks cut the bar every 5%, major ticks (every 25%) also hang below it,
// so it reads like the dials' tick ring unrolled. Stacks well for lists of
// things (disks, cores) where dials would not.
import QtQuick
import QtQuick.Layouts

Item {
    id: g

    property real value: 0                 // 0..1
    property string label: ""
    property string sublabel: ""
    property string valueText: Math.round(clamped * 100) + "%"
    property bool dimmed: false
    property color accent: Theme.accent   // fill; tick pips stay gold
    property color warnAccent: "#e0784a"
    property real warnAt: 2                // > 1 disables the warning colour
    property int segments: 20

    readonly property real clamped: Math.max(0, Math.min(1, value))
    readonly property color fillColor: clamped >= warnAt ? warnAccent : accent

    implicitHeight: 36
    Layout.fillWidth: true
    opacity: dimmed ? 0.55 : 1

    RowLayout {
        anchors.fill: parent
        spacing: 12

        Column {
            Layout.preferredWidth: 112
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                width: parent.width
                text: g.label
                color: Theme.goldSoft
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: 11; bold: true; letterSpacing: 1.2 }
            }
            Text {
                width: parent.width
                text: g.sublabel
                visible: text !== ""
                color: Theme.dim
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: 10 }
            }
        }

        Item {
            id: bar
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: 18

            // track, centred so the long ticks overhang it equally top and bottom
            Rectangle {
                id: track
                y: 4
                width: parent.width
                height: 10
                radius: 2
                color: Theme.track
            }
            // soft glow under the fill
            Rectangle {
                visible: g.clamped > 0.01 && !g.dimmed
                x: -2; y: track.y - 2
                width: fill.width + 4
                height: track.height + 4
                radius: 4
                color: Qt.rgba(g.fillColor.r, g.fillColor.g, g.fillColor.b, 0.14)
            }
            Rectangle {
                id: fill
                y: track.y
                width: Math.round(track.width * g.clamped)
                height: track.height
                radius: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.darker(g.fillColor, 1.45) }
                    GradientStop { position: 1.0; color: g.fillColor }
                }
                Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                // top highlight
                Rectangle {
                    x: 1; y: 1
                    width: Math.max(0, parent.width - 2)
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.18)
                }
            }
            // Nautical scale drawn over the bar, symmetric about its midline:
            // quarters overhang 2 px above and below, tenths span the bar,
            // twentieths are short centred marks. Ticks the fill has passed
            // light up with a halo in the gauge colour; ticks ahead stay faint.
            Repeater {
                model: g.segments + 1
                Item {
                    id: tick
                    required property int index
                    readonly property int tier: index % (g.segments / 4) === 0 ? 2 : (index % 2 === 0 ? 1 : 0)
                    readonly property bool lit: !g.dimmed && g.clamped > 0.005 && x <= fill.width
                    readonly property real ext: tier === 2 ? 2 : (tier === 1 ? 0 : -3)
                    x: Math.round(index * (track.width - 1) / g.segments)
                    y: track.y - ext
                    width: 1
                    height: track.height + 2 * ext

                    // halo
                    Rectangle {
                        anchors.centerIn: parent
                        width: 5
                        height: parent.height + 2
                        radius: width / 2
                        color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, tick.tier === 2 ? 0.45 : 0.30)
                        opacity: tick.lit ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: tick.lit ? (tick.tier === 2 ? Theme.goldSoft : Qt.rgba(241 / 255, 229 / 255, 172 / 255, 0.85))
                             : Qt.rgba(222 / 255, 195 / 255, 139 / 255, tick.tier === 2 ? 0.75 : (tick.tier === 1 ? 0.30 : 0.18))
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                }
            }
        }

        Text {
            Layout.preferredWidth: 50
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignRight
            text: g.valueText
            color: g.dimmed ? Theme.dim : (g.clamped >= g.warnAt ? g.warnAccent : Theme.text)
            font { family: Theme.font; pixelSize: 14; bold: true }
        }
    }
}
