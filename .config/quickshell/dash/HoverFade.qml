// The one hover transition for colours: quick but soft coming on, slower going off (Theme.hoverIn / hoverOut).
// Use as `Behavior on color { HoverFade { on: hov.hovered } }`.
import QtQuick

ColorAnimation {
    property bool on: false
    duration: on ? Theme.hoverIn : Theme.hoverOut
    easing.type: on ? Easing.OutQuad : Easing.InOutSine
}
