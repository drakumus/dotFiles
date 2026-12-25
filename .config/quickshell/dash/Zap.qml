// By day, moving between workspaces: a streak of lightning along the pips' line rides with the frame, gathered in a
// small ball at its centre, with a tail drawn out behind (shaders/zap.frag). Runs on the render thread while it lasts; at rest nothing is drawn.
import QtQuick

ShaderEffect {
    id: z
    property real cy; property real xa; property real xb: 1; property real xk; property real seed: 1
    property real t: 1
    property bool out: false              // put out early. Hidden, not t = 1: a stopped animator leaves the shader the t it had reached
    opacity: out ? 0 : 1
    property size size: Qt.size(width, height)
    readonly property int dur: 380                // ms
    property real pace: 200 / dur                  // the share of it the frame takes to get there (MidPlate.moveMs)
    blending: true
    fragmentShader: "shaders/zap-v5.frag.qsb"
    UniformAnimator { id: run; target: z; uniform: "t"; from: 0; to: 1; duration: z.dur }
    function go(a, b, s) { run.stop(); xa = a; xb = b; seed = s; t = 0; out = false; run.start() }
    function stop() { run.stop(); out = true }
}
