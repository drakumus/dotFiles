// A small crafted button or toggle: a Plate with a line of lettering. `on` = selected.
import QtQuick

Plate {
    id: p
    property string text: ""
    property bool spinning: false
    signal clicked()

    implicitHeight: Theme.sp(30)
    implicitWidth: label.implicitWidth + 24

    T {
        role: "body"
        id: label
        anchors.centerIn: parent
        text: p.text
        color: p.ink
        elide: Text.ElideRight
        width: Math.min(implicitWidth, p.width - 16)
        horizontalAlignment: Text.AlignHCenter
        font.bold: p.on
        RotationAnimation on rotation {
            running: p.spinning
            from: 0; to: 360; duration: 900; loops: Animation.Infinite
            onRunningChanged: if (!running) label.rotation = 0
        }
    }
    // a MouseArea, so the press stops here and does not also reach whatever the button sits on (a card, a list row)
    MouseArea { anchors.fill: parent; onClicked: p.clicked() }
}
