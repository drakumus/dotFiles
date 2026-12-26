// By day a panel arrives on a thrown bolt of lightning instead of smoke (shaders/spear.frag). It takes Smoke.qml's place and its clock: see there.
import QtQuick

ShaderEffect {
    id: spear
    property real originX: 0
    property real originY: 0
    property rect slab
    property real hold: -1             // testing: >= 0 freezes it at that progress
    property real progress: 0
    property point origin: Qt.point(originX, originY)
    property point lightPos: Qt.point(Light.x, Light.y)
    property size size: Qt.size(width, height)
    property vector4d rect: Qt.vector4d(slab.x, slab.y, slab.width, slab.height)
    property real coverAt: Arrival.coverAt
    property real catchAt: Arrival.catchAt
    // the forged diamond in the bottom rail: the same place RimStack puts it
    property vector4d seat: Qt.vector4d(slab.x + slab.width / 2 - 36, slab.y + slab.height - 4.5 - 28, 72, 56)
    property var seatTone: Image { source: Theme.day ? "panel/rim/day/seat-v5.png" : ""; smooth: true; mipmap: true }
    property var seatData: Image { source: Theme.day ? "panel/rim/day/seat-v5-n.png" : ""; smooth: true; mipmap: true }
    property var seatLit: Image { source: Theme.day ? "panel/rim/day/seat-v5-lit.png" : ""; smooth: true; mipmap: true }
    property real overhang: Dims.rimOverhang
    property real seed: 7
    // loaded just as the panel loads them (Slab, RimStack): the textures are shared, and other settings here would change the panel's
    property var stone: Image { source: "panel/slab-normal-640x970.png"; smooth: true }
    property var rimTone: Image { source: "panel/rim/day/rim.png"; smooth: true; mipmap: true }
    property var rimData: Image { source: "panel/rim/rim-n.png"; smooth: true; mipmap: true }
    fragmentShader: "shaders/spear-v6.frag.qsb"
    UniformAnimator { id: run; target: spear; uniform: "progress"; to: 1 }
    function play(p0) { run.stop(); seed = 1 + Math.floor(Math.random() * 400);
        progress = p0; run.from = p0; run.duration = (1 - p0) * Arrival.dur; run.start() }
    onHoldChanged: if (hold >= 0) { run.stop(); progress = hold }
}
