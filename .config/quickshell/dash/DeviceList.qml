// ◆ selected / ◇ other devices, same markers as the waybar workspaces.
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

ColumnLayout {
    id: list
    property string title: ""
    property var nodes: []
    property PwNode current: null
    signal picked(PwNode node)

    // Built-in ALSA devices all share "Ryzen HD Audio Controller ..." as their
    // description; the profile description ("Speaker", "Digital Microphone") is
    // the part that tells them apart. Bluetooth etc. keep the full description.
    function shortName(n) {
        const p = n.properties ?? {}
        if ((n.name ?? "").startsWith("alsa_") && p["device.profile.description"])
            return p["device.profile.description"]
        return n.description || n.nickname || n.name
    }
    spacing: 2

    T {
        role: "title3"
        text: list.title
        Layout.bottomMargin: 2
    }

    Repeater {
        model: list.nodes
        Rectangle {
            id: item
            required property PwNode modelData
            readonly property bool selected: list.current !== null && modelData.id === list.current.id
            Layout.fillWidth: true
            implicitHeight: Theme.sp(26)
            radius: 6
            color: hov.hovered ? Theme.hover : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
            HoverHandler { id: hov }

            RowLayout {
                anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                spacing: 8
                Text {
                    text: item.selected ? "◆" : "◇"
                    color: Theme.title
                    font { family: Theme.font; pixelSize: Theme.iconS }
                }
                T {
                    role: "body"
                    Layout.fillWidth: true
                    text: list.shortName(item.modelData)
                    elide: Text.ElideRight
                    color: item.selected ? Theme.textBright : Theme.textDim
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: list.picked(item.modelData)
            }
        }
    }

    T {
        role: "body"
        visible: list.nodes.length === 0
        text: "◇ none"
        color: Theme.textDim
    }
}
