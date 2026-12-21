// Small round pill for the login screen's extras (session, power).
import QtQuick

Rectangle {
    id: b
    property string text
    property real u: 1
    signal clicked()
    implicitHeight: 40 * u
    implicitWidth: Math.max(implicitHeight, t.implicitWidth + 28 * u)
    radius: height / 2
    color: hov.containsMouse ? Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.16) : Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.7)
    border.color: hov.containsMouse ? "#dec38b" : Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.35)
    border.width: 1
    Text {
        id: t
        anchors.centerIn: parent
        text: b.text
        color: hov.containsMouse ? "#f1e5ac" : "#c9c4b4"
        font { family: "JetBrainsMono Nerd Font"; pixelSize: 15 * b.u }
    }
    MouseArea {
        id: hov
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
