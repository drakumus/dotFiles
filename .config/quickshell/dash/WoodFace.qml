// Button face of the crafted theme: ebonised oak inside the rim. Selected / hover is light on it (RimLight), not paint.
import QtQuick

Item {
    id: wd
    property string size: "big"        // big | chip (which texture)
    property bool caught: true         // catches the tab crystal's light (off away from the panel)
    Image { anchors.fill: parent; anchors.margins: 2; source: "panel/wood-" + wd.size + ".png"; fillMode: Image.Stretch; smooth: true }
    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 } height: 1.5; color: Qt.rgba(1, 0.92, 0.8, 0.16) }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 } height: 2; color: Qt.rgba(0, 0, 0, 0.45) }
    Rectangle { anchors.fill: parent; anchors.margins: 2; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 0.95, 0.85, 0.05) } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.25) } } }
    // The wood catches the open tab crystal's light, continuous with the stone round it (duller: it drops off sooner).
    CaughtLight { visible: wd.caught; anchors.fill: parent; anchors.margins: 2; gain: 0.36; power: 2 }
}
