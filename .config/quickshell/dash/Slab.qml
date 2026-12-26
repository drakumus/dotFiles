// The panel's body: the stone slab, lit live by the open tab's crystal (shaders/slab.frag: a normal map under
// the lights described by Light.qml), in its forged steel rim (RimSteel). `slabX`, `slabY`: where its top-left is on screen.
import QtQuick

Item {
    id: slab
    property real slabX: 0
    property real slabY: 0
    property string rim: "rim"                    // which rim (RimStack.base)
    property rect crop: Qt.rect(0, 0, 640, 970)  // the part of the stone used: a smaller slab takes the top-left of it
    Image { id: normals; anchors.fill: parent; source: "panel/slab-normal-640x970.png"; sourceClipRect: slab.crop; smooth: true; visible: false }
    ShaderEffect {
        anchors.fill: parent
        readonly property real ly: Light.y - slab.slabY                  // the crystal, in the slab's own coordinates
        property var source: normals
        property size size: Qt.size(width, height)
        property point lightPos: Qt.point(Light.x - slab.slabX, ly)
        property point lightPosB: Qt.point(Light.prevX - slab.slabX, ly)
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
        fragmentShader: "shaders/slab-v9.frag.qsb"
    }
    RimSteel { anchors.fill: parent; anchors.margins: -Dims.rimOverhang; slabX: slab.slabX; slabY: slab.slabY; base: slab.rim }
    GemLight { visible: Theme.day && slab.rim === "rim"; slab: Qt.size(parent.width, parent.height); gem: Qt.point(parent.width / 2, parent.height - 4.5) }
    Image {                                       // by day, the garnet in the bottom rail: the arriving bolt lit it (Spear.qml), and it stays lit,
                                                  // a small light source of its own (GemLight)
        visible: Theme.day && slab.rim === "rim"
        x: slab.width / 2 - 36; y: slab.height - 32.5; width: 72; height: 56
        source: visible ? "panel/rim/day/seat-v5-lit.png" : ""; smooth: true; mipmap: true
    }
}
