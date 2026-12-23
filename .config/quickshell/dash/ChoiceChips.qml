// A row of small crafted buttons (Plates), one selected.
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
        Plate {
            id: chip
            required property var modelData
            on: row.current === modelData[0]
            Layout.fillWidth: true
            implicitHeight: Theme.sp(28)
            T {
                role: "body"
                anchors.centerIn: parent
                text: chip.modelData[1]
                color: chip.ink
                font.bold: chip.on
            }
            TapHandler { onTapped: row.picked(chip.modelData[0]) }
        }
    }
}
