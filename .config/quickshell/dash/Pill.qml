// Rounded toggle/button. `on` outlines it in gold.
import QtQuick

Rectangle {
    id: p
    property bool on: false
    property string text: ""
    property bool spinning: false
    signal clicked()

    implicitHeight: 30
    implicitWidth: label.implicitWidth + 24
    radius: 15
    // "on" = a live state, so it wears the accent colour
    color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : (hov.hovered ? Theme.hover : Theme.surface)
    border.color: on ? Theme.accent : "transparent"
    border.width: 1
    Behavior on color { ColorAnimation { duration: 120 } }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }

    Text {
        id: label
        anchors.centerIn: parent
        text: p.text
        color: p.on ? Qt.lighter(Theme.accent, 1.25) : Theme.dim
        elide: Text.ElideRight
        width: Math.min(implicitWidth, p.width - 16)
        horizontalAlignment: Text.AlignHCenter
        font { family: Theme.font; pixelSize: 12; bold: p.on }
        RotationAnimation on rotation {
            running: p.spinning
            from: 0; to: 360; duration: 900; loops: Animation.Infinite
            onRunningChanged: if (!running) label.rotation = 0
        }
    }
    TapHandler { onTapped: p.clicked() }
}
