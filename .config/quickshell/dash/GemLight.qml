// The light cast by the garnet in the panel's bottom rail, by day (shaders/gemlight.frag). Lies over the slab and its rim, under the garnet.
import QtQuick

ShaderEffect {
    id: gl
    property size slab
    property point gem
    property point pos: Qt.point(x, y)
    property size size: Qt.size(width, height)
    property real overhang: Dims.rimOverhang
    x: -overhang; y: gem.y - 100; width: slab.width + 2 * overhang; height: slab.height + overhang - y
    // loaded just as Slab and RimStack load them: the textures are shared
    property var stone: Image { source: "panel/slab-normal-640x970.png"; smooth: true }
    property var rimTone: Image { source: Theme.day ? "panel/rim/day/rim.png" : ""; smooth: true; mipmap: true }
    property var rimData: Image { source: "panel/rim/rim-n.png"; smooth: true; mipmap: true }
    property var seatTone: Image { source: Theme.day ? "panel/rim/day/seat-v5.png" : ""; smooth: true; mipmap: true }
    property var seatData: Image { source: Theme.day ? "panel/rim/day/seat-v5-n.png" : ""; smooth: true; mipmap: true }
    fragmentShader: "shaders/gemlight-v3.frag.qsb"
}
