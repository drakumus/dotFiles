// The slim forged rim of buttons and boxes, in the panel rim's steel, lit live by the open tab's crystal
// (shaders/slimrim.frag). `r`: corner radius; `inset`: in from the edge; `rimW`: the section's scale; `level`: how bright it is held; `own`: the
// control's own light (hover, selected), caught on the rim's inner faces.
import QtQuick

ShaderEffect {
    id: sr
    property real r: 4
    property real inset: 2
    property real rimW: 1.1
    property real level: 1
    property real own: 0
    property real halo: 0           // > 0: a light outside the rim, this strong
    property real haloW: 2.4        // px: how far it reaches
    property real keyline: 0        // px: a black band this wide outside the rim; 0: none
    property real cham: 0           // > 0: corners cut straight across, this far along each edge; 0: round (`r`)
    // where this item is on screen; looked up again whenever the light or the item changes
    readonly property point at: { Light.x; Light.prevX; Light.spread; Light.front; Light.share; width; height; visible; return mapToItem(null, 0, 0) }
    property size size: Qt.size(width, height)
    property point lightPos: Qt.point(Light.x - at.x, Light.y - at.y)
    property point lightPosB: Qt.point(Light.prevX - at.x, Light.y - at.y)
    property real gainA: Light.share
    property real gainB: Light.prevGain
    property real spread: Light.spread
    property real reach: Light.reach
    property real reachB: Light.fullReach
    property real front: Light.front
    property real lift: Light.lift
    property real frontRamp: Light.frontRamp
    property real day: Theme.day ? 1 : 0          // warm light and gold by day
    fragmentShader: "shaders/slimrim-v8.frag.qsb"
}
