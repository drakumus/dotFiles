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
            implicitHeight: Theme.sp(28)
            color: "transparent"
            property real t: hov.hovered ? 1 : 0
            Behavior on t { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            WoodFace { anchors.fill: parent; size: "chip" }      // the wood stays wood: selected / hover is light, not paint
            RimLight { anchors.fill: parent; inset: 3.5; r: 3; srcX: width / 2; srcY: 3.5; glow: Math.max(chip.selected ? 0.7 : 0, chip.t) }
            MetalRim { anchors.fill: parent; metal: Theme.metal; r: 4; inset: 2; rimW: 1.1; ornate: false; opacity: chip.selected ? 1 : 0.75 }
            Seal { z: 3; x: Math.round(parent.width / 2 - width / 2); y: -7; glow: Math.max(chip.selected ? 0.7 : 0, chip.t) }
            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
            T {
                role: "body"
                anchors.centerIn: parent
                text: chip.modelData[1]
                color: chip.selected ? "#ddd6c4" : "#b3ad9e"
                font.bold: chip.selected
            }
            TapHandler { onTapped: row.picked(chip.modelData[0]) }
        }
    }
}
