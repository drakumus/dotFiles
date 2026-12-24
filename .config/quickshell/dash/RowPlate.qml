// The body of a list row: nothing at rest, a soft highlight under the pointer, a firmer one while `hot`
// (e.g. the row is asking for a password).
import QtQuick

Rectangle {
    property bool hot: false
    readonly property bool hovered: hov.hovered
    radius: 6
    color: hot ? Theme.line(0.10) : (hov.hovered ? Theme.hover : "transparent")
    Behavior on color { HoverFade { on: hov.hovered } }
    HoverHandler { id: hov }
}
