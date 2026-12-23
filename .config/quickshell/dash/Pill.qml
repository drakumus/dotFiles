// Rounded toggle/button. `on` outlines it in gold.
import QtQuick

Rectangle {
    id: p
    property bool on: false
    property string text: ""
    property bool spinning: false
    signal clicked()

    implicitHeight: Theme.sp(30)
    implicitWidth: label.implicitWidth + 24
    // crafted: an oak face in a slim forged rim; "on" (or hover) = worn cobalt paint
    color: "transparent"
    property real t: hov.hovered ? 1 : 0          // hover: the seal at the top middle lights the face, held in by the rim
    Behavior on t { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    WoodFace { anchors.fill: parent; size: "chip" }      // the wood stays wood: selected / hover is light, not paint
    RimLight { anchors.fill: parent; inset: 3.5; r: 3; srcX: width / 2; srcY: 3.5; glow: Math.max(p.on ? 0.7 : 0, p.t) }
    MetalRim { anchors.fill: parent; metal: Theme.metal; r: 4; inset: 2; rimW: 1.1; ornate: false; opacity: p.on ? 1 : 0.75 }
    Seal { z: 3; x: Math.round(parent.width / 2 - width / 2); y: -7; glow: Math.max(p.on ? 0.7 : 0, p.t) }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }

    T {
        role: "body"
        id: label
        anchors.centerIn: parent
        text: p.text
        color: p.on ? "#ddd6c4" : "#b3ad9e"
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
    TapHandler { onTapped: p.clicked() }
}
