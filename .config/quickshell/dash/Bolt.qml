// The day's magic on the bar, when a workspace is made or closed (shaders/bolt.frag). Made: a strike of lightning from both
// spears that meets at the middle of the plate. Closed: the other way round, from the plate back into the spears.
// One of these lies behind the plate (`front: false`, the light), one in front (the sparks on the metal).
// `t` runs on the render thread, and only while a strike lasts: at rest there is no light and nothing here repaints.
import QtQuick

ShaderEffect {
    id: b
    property bool front: false
    property real cy; property real xl; property real xr; property real xm; property real plate
    property real seed: 1
    property real power: 1
    property real undo: 0
    property real t: 1
    property bool out: false              // put out early. Hidden, not t = 1: a stopped animator leaves the shader the t it had reached
    opacity: out ? 0 : 1
    readonly property int dur: 1100                // ms: one strike
    readonly property real launch: 0.09
    readonly property real meet: 0.36              // both bolts are at the middle (or, closing, at the spears): about 300 ms after they leave
    readonly property real tail: 0.56
    readonly property real spear: 98              // from the cross to the point
    readonly property real part: front ? 1 : 0
    property size size: Qt.size(width, height)
    blending: true
    fragmentShader: "shaders/bolt-v4.frag.qsb"
    UniformAnimator { id: run; target: b; uniform: "t"; from: 0; to: 1; duration: b.dur }
    function stop() { run.stop(); out = true }
    function strike(closing, s) { run.stop(); undo = closing ? 1 : 0; seed = s; t = 0; out = false; run.start() }
}
