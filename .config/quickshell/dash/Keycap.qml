// One key in a hotkey hint (same look as the Keys tab's keycaps).
import QtQuick

Rectangle {
    id: k
    property string text
    implicitWidth: t.implicitWidth + 12
    implicitHeight: 20
    radius: 4
    color: Theme.surface
    border.color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.45)
    border.width: 1
    Rectangle {                       // keycap lip
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
        height: 2; radius: 1
        color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18)
    }
    Text {
        id: t
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        text: k.text
        color: Theme.goldSoft
        font { family: Theme.font; pixelSize: 10; bold: true }
    }
}
