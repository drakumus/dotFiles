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
    // Hover: the source lights almost at once (`src`), then its light spreads over the face (`t`). Leaving, the
    // light draws back in and the source goes out last.
    property real src: hov.hovered ? 1 : 0
    Behavior on src { NumberAnimation { duration: hov.hovered ? Theme.kindle : Theme.hoverOut; easing.type: hov.hovered ? Easing.OutQuad : Easing.InQuad } }
    property real t: hov.hovered ? 1 : 0
    Behavior on t { NumberAnimation { duration: hov.hovered ? Theme.hoverIn : Theme.hoverOut; easing.type: hov.hovered ? Easing.OutCubic : Easing.InOutSine } }
    readonly property real base: dark ? 0 : (on ? 0.7 : 0)               // a selected control's steady light
    readonly property real glow: dark ? 0 : base + (1 - base) * src     // the source's brightness: a selected one flares from its steady level

    WoodFace { anchors.fill: parent; size: pl.big ? "big" : "chip"; caught: pl.caught }
    RimLight { anchors.fill: parent; inset: pl.big ? 4.5 : 3.5; r: pl.big ? 4 : 3; srcX: pl.srcX; srcY: pl.srcY; glow: pl.base }                                       // selected: steady
    RimLight { anchors.fill: parent; inset: pl.big ? 4.5 : 3.5; r: pl.big ? 4 : 3; srcX: pl.srcX; srcY: pl.srcY; glow: pl.dark ? 0 : 1 - pl.base; spread: pl.t }      // hover: spreading
    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 3; color: pl.wash; visible: pl.wash.a > 0 }
    SlimRim { anchors.fill: parent; r: pl.big ? 5 : 4; inset: pl.big ? 2.5 : 2; rimW: pl.big ? 1.5 : 1.1; level: pl.big || pl.on ? 1 : 0.8; own: pl.dark ? 0 : pl.base + (1 - pl.base) * pl.t }
    Seal { visible: pl.seal; z: 3; x: Math.round(parent.width / 2 - width / 2); y: -7; glow: pl.glow }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
}
