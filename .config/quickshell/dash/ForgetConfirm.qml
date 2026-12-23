// The inline "forget? yes no" that a saved network or a paired device shows before it is removed.
import QtQuick

Row {
    signal yes()
    signal no()
    spacing: 6
    T { role: "body"; text: "forget?"; color: Theme.criticalText }
    T { role: "body"; text: "yes"; color: Theme.title; font.bold: true; font.underline: true
        TapHandler { onTapped: parent.parent.yes() } }
    T { role: "body"; text: "no"; color: Theme.textDim; font.underline: true
        TapHandler { onTapped: parent.parent.no() } }
}
