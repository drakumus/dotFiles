// One window's forged rail (SlimRim) with one of the timepiece's white stones set in each corner, lying along the
// corner's cut (design/search3d/crystal.py), and the buttons' seal in the middle of the top rail. The stones are dark,
// and light when the window is `active`: they and the seal flare and ebb to a steady light, in step with the glow
// Hyprland draws round the active window.
// Fill the window's box with it, `pad` bigger all round; `out`: how far outside the box the rail's centre line runs.
import QtQuick

Item {
    id: wr
    property bool active: false
    property real pad: 12
    property real rimW: 2.1
    readonly property real out: 2.3 * rimW
    readonly property real cham: 13           // the corners are cut straight across, so a stone can lie along each
    SlimRim {
        anchors.fill: parent
        rimW: wr.rimW; inset: wr.pad - wr.out; cham: wr.cham
        // the active window's glow: a thin line of light hugging the rail's outer edge, drawn here so that it lies over
        // a neighbour's rail where two windows meet (Hyprland's own glow is drawn underneath them)
        halo: 0.85 * wr.pulse; haloW: 2.4
        keyline: 2.4                               // black outside the rail: two neighbours' bands fill the slit between their rails
        // its own light: steady, from above the window's top edge, not the bar's crystal
        lightPos: Qt.point(width / 2, -260); lightPosB: Qt.point(0, 0)
        gainA: 1; gainB: 0; spread: 1; reach: 2400; front: 1e6
    }
    // `pulse` is the stones' light. Becoming active it runs on the curve Hyprland gives the window's own glow (the
    // "fadePulse" curve of hypr/theme.lua, 0.8 s): up fast, well past its steady level, then ebbing back to it. So the
    // glow round the window swells and settles together with the stones, as their light.
    property real pulse: 0
    onActiveChanged: { flare.stop(); ebb.stop(); (active ? flare : ebb).start() }
    Component.onCompleted: pulse = active ? 1 : 0
    NumberAnimation { id: flare; target: wr; property: "pulse"; to: 1; duration: 800
        easing.type: Easing.BezierSpline; easing.bezierCurve: [0.15, 0.9, 0.1, 2.0, 1, 1] }
    NumberAnimation { id: ebb; target: wr; property: "pulse"; to: 0; duration: 520; easing.type: Easing.OutQuad }
    // the buttons' seal in the middle of the top rail: it burns on the active window, flaring with the stones
    Seal { x: Math.round(wr.width / 2 - width / 2); y: wr.pad - wr.out - height / 2; glow: Math.min(1, 0.7 * wr.pulse) }
    Repeater {
        model: [[0, 0, -45], [1, 0, 45], [1, 1, -45], [0, 1, 45]]              // which corner (x, y), and the stone's turn
        Item {
            id: st
            required property var modelData
            // the middle of the corner's cut, on the rail's centre line
            readonly property real k: wr.cham / 2 - wr.out
            x: wr.pad + (modelData[0] ? wr.width - 2 * wr.pad - k : k) - 12
            y: wr.pad + (modelData[1] ? wr.height - 2 * wr.pad - k : k) - 12
            width: 24; height: 24
            readonly property real over: Math.max(0, wr.pulse - 1)             // how far past steady the light is
            Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();      // the stone's bloom on what is round it: faint when steady, swelling with the flare
                anchors.centerIn: parent; width: 64; height: 64
                opacity: Math.min(1, 0.30 * Math.min(1, wr.pulse) + 1.1 * st.over)
                scale: 0.8 + 0.5 * st.over
                visible: opacity > 0.01
                onPaint: { const c = getContext("2d"); c.reset()
                    const g = c.createRadialGradient(32, 32, 0, 32, 32, 32)
                    g.addColorStop(0, Theme.lc("rgba(215,232,255,0.85)")); g.addColorStop(0.3, Theme.lc("rgba(160,200,255,0.38)")); g.addColorStop(1, Theme.lc("rgba(120,170,255,0)"))
                    c.fillStyle = g; c.fillRect(0, 0, 64, 64) }
            }
            Item { anchors.fill: parent; rotation: st.modelData[2]
                Image { anchors.fill: parent; source: Theme.day ? "panel/day/row-garnet-dark.png" : "panel/row-stone-dark.png"; smooth: true; mipmap: true }
                Image { anchors.fill: parent; source: Theme.day ? "panel/day/row-garnet.png" : "panel/row-stone.png"; smooth: true; mipmap: true; opacity: Math.min(1, wr.pulse) } }
        }
    }
}
