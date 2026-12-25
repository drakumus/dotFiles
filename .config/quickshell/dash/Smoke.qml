// The arrival smoke: plain transparent smoke laid over the finished panel, which is drawn straight to the
// screen underneath. It pours from the tab's crystal, covers the slab, then gives way to the crystal's light
// (shaders/smoke.frag; timing from Arrival.qml). Its progress runs on the render thread. It is drawn into a
// layer at Arrival.smokeScale of the screen's pixels: smoke is soft, so half resolution does not show.
// Place it over the slab with some margin; `originX/Y` = this item's top-left on screen, `slab` = the slab's
// rectangle on screen.
import QtQuick

ShaderEffect {
    id: smoke
    property real originX: 0
    property real originY: 0
    property rect slab
    property real dpr: 1.25
    property real hold: -1             // testing: >= 0 freezes the smoke at that progress

    property real progress: 0
    property point origin: Qt.point(originX, originY)
    property point lightPos: Qt.point(Light.x, Light.y)
    property size size: Qt.size(width, height)
    property vector4d rect: Qt.vector4d(slab.x, slab.y, slab.width, slab.height)
    property real coverAt: Arrival.coverAt
    property real catchAt: Arrival.catchAt
    property real overhang: Dims.rimOverhang
    property real day: Theme.day ? 1 : 0          // warm light and gold by day
    fragmentShader: "shaders/smoke-v21.frag.qsb"
    layer.enabled: true
    layer.smooth: true
    layer.textureSize: Qt.size(Math.ceil(width * dpr * Arrival.smokeScale), Math.ceil(height * dpr * Arrival.smokeScale))

    UniformAnimator { id: run; target: smoke; uniform: "progress"; to: 1 }
    function play(p0) { run.stop(); progress = p0; run.from = p0; run.duration = (1 - p0) * Arrival.dur; run.start() }      // join the arrival at progress p0
    onHoldChanged: if (hold >= 0) { run.stop(); progress = hold }
}
