// A text field's bed: a trough cut in the stone inside a slim forged rim, catching the tab crystal's light like
// the slab does. The rim brightens when `focused`. Put the field's own row on top of it.
import QtQuick

Item {
    property bool focused: false
    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 3; color: Qt.rgba(0.02, 0.025, 0.045, 0.62) }
    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; margins: 3 } height: 2; radius: 1; color: Qt.rgba(0, 0, 0, 0.45) }     // the cut's shadowed upper edge
    CaughtLight { anchors.fill: parent; anchors.margins: 2; gain: 0.30; power: 1.4 }
    MetalRim { anchors.fill: parent; r: 4; inset: 2; rimW: 1.1; ornate: false; opacity: parent.focused ? 1 : 0.75
        Behavior on opacity { NumberAnimation { duration: 150 } } }
}
