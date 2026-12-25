// The panel's forged rim, in the bar's steel (design/panel3d/rim.py): rail, corner plate, loop, vine and flower, the
// blasted corner, with the clasp on the left rail and the rune strap on the right as images of their own. It is lit
// live by the open tab's crystal, as the stone is: see shaders/rimrelit.frag. Two stacks of the same images feed
// that: the steel's tone under an even light, and its surface data (the "-n" files). It casts the bar's shadow.
// Fill the slab with margins of -Dims.rimOverhang; `slabX`, `slabY`: where the slab's top-left is on screen.
import QtQuick

Item {
    id: rs
    readonly property string dir: "panel/rim/"
    property real slabX: 0
    property real slabY: 0
    property string base: "rim"
    property string shader: "shaders/rimrelit-v5.frag.qsb"
    layer.enabled: true; layer.effect: CastShadow {}
    RimStack { id: tone; anchors.fill: parent; dir: rs.dir; base: rs.base }
    RimStack { id: data; anchors.fill: parent; dir: rs.dir; base: rs.base; suffix: "-n" }
    ShaderEffect {
        anchors.fill: parent
        readonly property real ox: rs.slabX - Dims.rimOverhang
        readonly property real ly: Light.y - (rs.slabY - Dims.rimOverhang)
        property var source: ShaderEffectSource { sourceItem: tone; hideSource: true; smooth: true }
        property var normals: ShaderEffectSource { sourceItem: data; hideSource: true; smooth: true }
        property size size: Qt.size(width, height)
        property point lightPos: Qt.point(Light.x - ox, ly)
        property point lightPosB: Qt.point(Light.prevX - ox, ly)
        property real gainA: Light.share
        property real gainB: Light.prevGain
        property real spread: Light.spread
        property real reach: Light.reach
        property real reachB: Light.fullReach
        property real front: Light.front
        property real lift: Light.lift
        property real frontRamp: Light.frontRamp
        property real hazeR: Light.hazeRadius
        property real day: Theme.day ? 1 : 0          // warm light and gold by day
        fragmentShader: rs.shader
    }
}
