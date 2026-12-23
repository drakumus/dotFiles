// Prototype: a dash panel lit at runtime by one light (the active tab).
import QtQuick

Item {
    id: lp
    property string metal: "silver"
    property real lightX: 60                     // tab position along the panel's top edge (panel px)
    property int hoverIndex: -1                  // which button is hovered (-1 none)
    property color hoverColor: "#ffd9a0"
    readonly property var buttons: [[42, 200], [244, 200]]
    readonly property int pw: 470
    readonly property int ph: 540
    width: pw + 24; height: ph + 24                // + margin for the metal that reaches past the panel

    // everything that takes light: forged rim + button faces and rims
    Item {
        id: lightables
        anchors.fill: parent
        MetalRim { anchors.fill: parent; metal: lp.metal; broken: true; inset: 16; unlit: true }
        Repeater {
            model: lp.buttons
            Item {
                x: modelData[0]; y: modelData[1]; width: 188; height: 76
                Rectangle { anchors.fill: parent; radius: 4; color: Qt.rgba(0.07, 0.07, 0.1, 0.85) }
                MetalRim { anchors.fill: parent; metal: lp.metal; r: 5; inset: 2.5; rimW: 1.5; ornate: false; unlit: true }
            }
        }
    }
    ShaderEffectSource { id: litSrc; sourceItem: lightables; hideSource: true; live: true }
    Image { id: alb; source: "slab-albedo.png"; visible: false }
    Image { id: nrm; source: "slab-normal.png"; visible: false }

    ShaderEffect {
        anchors.fill: parent
        property variant albedo: alb
        property variant normalMap: nrm
        property variant metal: litSrc
        property vector2d size: Qt.vector2d(width, height)
        property vector2d stoneOrigin: Qt.vector2d(12, 12)
        property vector2d stoneSize: Qt.vector2d(lp.pw, lp.ph)
        // the tab hangs just above the top edge
        property vector3d light: Qt.vector3d(lp.lightX + 12, -4, 70)
        property color lightColor: lp.metal === "gold" ? "#ffe6c0" : "#e6ecf6"   // warm lantern / neutral moonlight
        property real radius: 300
        property real ambient: 0.22
        property real intensity: 1.5
        // second light behind the key: same spot, higher, much wider, softer
        property real fillRadius: 900
        property real fillHeight: 260
        property real fillIntensity: 0.55
        // hover light: at the hovered button's centre, a little in front of the panel
        property vector3d hover: lp.hoverIndex < 0 ? Qt.vector3d(0, 0, 40)
                                 : Qt.vector3d(lp.buttons[lp.hoverIndex][0] + 94, lp.buttons[lp.hoverIndex][1] + 38, 42)
        property color hoverColor: lp.hoverColor
        property real hoverRadius: 95
        property real hoverIntensity: lp.hoverIndex < 0 ? 0 : 1
        fragmentShader: "lighting.frag.qsb"
    }

    // unlit text on top
    Text { x: lp.width / 2 - width / 2; y: 64; text: "CAPTURE"; color: "#cfd3dc"; font { family: "JetBrainsMono Nerd Font"; pixelSize: 14; bold: true; letterSpacing: 1.5 } }
    Text { x: 110; y: 226; text: "Screenshot"; color: "#eef0f4"; font { family: "JetBrainsMono Nerd Font"; pixelSize: 16; bold: true } }
    Text { x: 316; y: 226; text: "Record"; color: "#eef0f4"; font { family: "JetBrainsMono Nerd Font"; pixelSize: 16; bold: true } }
    // a marker for where the light is
    Rectangle { x: lp.lightX + 12 - 4; y: 0; width: 8; height: 8; radius: 4; color: "#fff4c0"; opacity: 0.9 }
}
