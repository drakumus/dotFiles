// The list marker: a filled diamond for the item in use, an open one otherwise. `live` tints the filled one
// with the accent (connected / in use), as opposed to merely selected.
import QtQuick

Text {
    property bool on: false
    property bool live: false
    text: on ? "\u25c6" : "\u25c7"
    color: on && live ? Theme.accent : Theme.title
    font { family: Theme.font; pixelSize: Theme.iconS }
}
