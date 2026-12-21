// Row of pill chips, one selected (accent, like every "on" state).
// model: [[value, label], ...]
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: row
    property var model: []
    property var current: null
    signal picked(var value)
    spacing: 8

    Repeater {
        model: row.model
        Rectangle {
            id: chip
            required property var modelData
            readonly property bool selected: row.current === modelData[0]
            Layout.fillWidth: true
            implicitHeight: 28
            radius: 14
            color: selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : (hov.hovered ? Theme.hover : Theme.surface)
            border.color: selected ? Theme.accent : "transparent"
            border.width: 1
            Behavior on color { ColorAnimation { duration: 120 } }
            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
            Text {
                anchors.centerIn: parent
                text: chip.modelData[1]
                color: chip.selected ? Qt.lighter(Theme.accent, 1.25) : Theme.dim
                font { family: Theme.font; pixelSize: 12; bold: chip.selected }
            }
            TapHandler { onTapped: row.picked(chip.modelData[0]) }
        }
    }
}
