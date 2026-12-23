// The body of every crafted button: an oak face in a slim forged rim. It is lit, never painted: light on the
// face comes from the Seal at the top middle (buttons without an icon) or from `srcX, srcY` (a crystal sitting
// on the face). Selected = a steady light; hover = full light. Pill, ChoiceChips and CapButton are this plus
// their own content.
import QtQuick

Item {
    id: pl
    property bool on: false                 // selected
    property bool big: false                // the large button: heavier rim, the big oak texture
    property bool seal: true                // show the Seal (off when a crystal is the source)
    property real srcX: width / 2           // where the light comes from
    property real srcY: 3.5
    property bool dark: false               // no light at all (e.g. while recording)
    property bool caught: true              // catches the tab crystal's light (off away from the panel)
    property color wash: "transparent"      // a tint over the lit face, under the rim
    readonly property bool hovered: hov.hovered
    readonly property color ink: on ? Theme.plateInkOn : Theme.plateInk
    property real t: hov.hovered ? 1 : 0
    Behavior on t { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    readonly property real glow: dark ? 0 : Math.max(on ? 0.7 : 0, t)

    WoodFace { anchors.fill: parent; size: pl.big ? "big" : "chip"; caught: pl.caught }
    RimLight { anchors.fill: parent; inset: pl.big ? 4.5 : 3.5; r: pl.big ? 4 : 3; srcX: pl.srcX; srcY: pl.srcY; glow: pl.glow }
    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 3; color: pl.wash; visible: pl.wash.a > 0 }
    MetalRim { anchors.fill: parent; r: pl.big ? 5 : 4; inset: pl.big ? 2.5 : 2; rimW: pl.big ? 1.5 : 1.1; ornate: false; opacity: pl.big || pl.on ? 1 : 0.75 }
    Seal { visible: pl.seal; z: 3; x: Math.round(parent.width / 2 - width / 2); y: -7; glow: pl.glow }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
}
