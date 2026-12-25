// One streak of light running the full width/height of the screen along a
// construction line of the golden spiral. Display only. fire() it with a
// line; it fades in, runs past both edges, fades out, and goes idle.
import QtQuick

Item {
    id: st
    property real spanW: 2048
    property real spanH: 1152
    property bool vertical: false
    property real pos: 0          // x (vertical) or y (horizontal) of the line
    property int dir: 1           // +1 = left->right / top->bottom
    property real len: 420
    property real peak: 0.5
    property real t: 0
    property color tint: "#dec38b"       // the body of the streak...
    property color headTint: "#f1e5ac"   // ...and its bright head
    readonly property bool busy: run.running
    readonly property real span: vertical ? spanH : spanW
    // head travels from just before one edge to just past the other
    readonly property real head: dir > 0 ? -len + t * (span + 2 * len) : span + len - t * (span + 2 * len)
    readonly property real a: peak * Math.sin(Math.PI * t)

    function fire(line, d, l, ms, p) {
        vertical = line.vertical; pos = line.pos
        dir = d; len = l; peak = p
        run.duration = ms
        run.restart()
    }
    NumberAnimation { id: run; target: st; property: "t"; from: 0; to: 1; easing.type: Easing.InOutSine }

    // glow, then the bright core: a gradient that's brightest at the head
    Repeater {
        model: [{ w: 7, k: 0.22 }, { w: 1.4, k: 1 }]
        Rectangle {
            required property var modelData
            visible: st.busy
            x: st.vertical ? st.pos - modelData.w / 2 : (st.dir > 0 ? st.head - st.len : st.head)
            y: st.vertical ? (st.dir > 0 ? st.head - st.len : st.head) : st.pos - modelData.w / 2
            width: st.vertical ? modelData.w : st.len
            height: st.vertical ? st.len : modelData.w
            opacity: st.a * modelData.k
            gradient: Gradient {
                orientation: st.vertical ? Gradient.Vertical : Gradient.Horizontal
                // tail -> head, in the direction of travel
                GradientStop { position: 0; color: st.dir > 0 ? "transparent" : st.headTint }
                GradientStop { position: st.dir > 0 ? 0.85 : 0.15; color: st.tint }
                GradientStop { position: 1; color: st.dir > 0 ? st.headTint : "transparent" }
            }
        }
    }
}
