// One controllable PipeWire node: [mute glyph / app icon] label  ━━━●━━  42%
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire

Rectangle {
    id: row
    required property PwNode node
    property string glyph: "\uf028"        // volume-up
    property string mutedGlyph: "\uf026"   // volume-off
    property string label: ""
    property string sublabel: ""
    property string iconName: ""           // freedesktop icon; falls back to glyph

    readonly property bool muted: node?.audio?.muted ?? false
    readonly property real volume: node?.audio?.volume ?? 0

    implicitHeight: col.implicitHeight + 14
    radius: 8
    color: hov.hovered ? Theme.hover : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }
    HoverHandler { id: hov }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 8; rightMargin: 8 }
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            // Mute toggle: app icon if we can find one, otherwise a glyph.
            Item {
                implicitWidth: 22
                implicitHeight: 22
                readonly property string iconPath: row.iconName !== "" ? Quickshell.iconPath(row.iconName, true) : ""

                IconImage {
                    anchors.fill: parent
                    visible: parent.iconPath !== ""
                    source: parent.iconPath
                    opacity: row.muted ? 0.35 : 1
                }
                Text {
                    anchors.centerIn: parent
                    visible: parent.iconPath === "" || row.muted
                    text: row.muted ? row.mutedGlyph : row.glyph
                    color: row.muted ? Theme.dim : Theme.gold
                    font { family: Theme.font; pixelSize: 16 }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (row.node?.audio) row.node.audio.muted = !row.node.audio.muted
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: row.label
                    elide: Text.ElideRight
                    color: row.muted ? Theme.dim : Theme.text
                    font { family: Theme.font; pixelSize: 13 }
                }
                Text {
                    Layout.fillWidth: true
                    visible: row.sublabel !== ""
                    text: row.sublabel
                    elide: Text.ElideRight
                    color: Theme.dim
                    font { family: Theme.font; pixelSize: 11 }
                }
            }

            Text {
                text: row.muted ? "muted" : Math.round(row.volume * 100) + "%"
                color: row.muted ? Theme.dim : Theme.goldSoft
                font { family: Theme.font; pixelSize: 12; bold: true }
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: 46
            }
        }

        GoldSlider {
            Layout.fillWidth: true
            Layout.leftMargin: 30
            value: row.volume
            muted: row.muted
            onMoved: v => {
                if (!row.node?.audio) return
                row.node.audio.volume = v
                if (row.node.audio.muted && v > 0) row.node.audio.muted = false
            }
        }
    }
}
