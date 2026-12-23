// The inline "forget? yes no" that a saved network or a paired device shows before it is removed.
// The two answers are MouseAreas on purpose: they take the press. With a TapHandler the click also reached the
// row underneath, whose own click handler connects or disconnects.
import QtQuick

Row {
    id: fc
    signal yes()
    signal no()
    spacing: 6
    T { role: "body"; text: "forget?"; color: Theme.criticalText }
    T { role: "body"; text: "yes"; color: Theme.title; font.bold: true; font.underline: true
        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: fc.yes() } }
    T { role: "body"; text: "no"; color: Theme.textDim; font.underline: true
        MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: fc.no() } }
}
