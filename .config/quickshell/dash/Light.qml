// The open tab's crystal as a light source. One model, read by the stone's shader (as uniforms), by everything
// on the panel that catches light (CaughtLight, the timepiece) and by the smoke.
//   x, y      where the crystal is (screen px)
//   spread    0..1: its reach growing (a smokeless open)           reach = reachNear + reachSpan * spread
//   front     px: on an arrival the light only reaches this far, following the smoke; huge otherwise
//   share     switching tabs on one side is a level cross-fade: this light at `share`, the previous crystal's
//             (prevX) at 1 - share
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: light
    // ---- constants
    property real y: Dims.crystalY                 // the bar's crystals; the search slab moves the light to its own while it is open
    readonly property real lift: 150               // how far above the surface the light sits (relief shading)
    readonly property real reachNear: 70
    readonly property real reachSpan: 560
    readonly property real frontRamp: 150          // the front's soft edge
    readonly property real hazeRadius: 1100
    readonly property int crossFadeMs: 750

    // ---- state
    property real x: 0
    property real prevX: 0
    property real share: 1
    readonly property real prevGain: 1 - share
    property real spread: 1
    property real front: 1e6
    readonly property real reach: reachNear + reachSpan * spread
    readonly property real fullReach: reachNear + reachSpan
    readonly property real edge: Math.min(front, 110 + 990 * spread)      // how far the light has got, whichever way it is arriving
    function fall(d, r) { return 1 / (1 + (d / r) * (d / r)) }
    function reached(d) { return Math.max(0, Math.min(1, (front - d) / frontRamp)) }

    // the crystal changed: cross-fade from the old one, or jump (other side of the bar, or nothing was lit)
    function moveTo(nx, fade) {
        if (fade && nx !== x) { prevX = x; x = nx; crossFade.restart() }
        else { crossFade.stop(); share = 1; x = nx }
    }
    NumberAnimation { id: crossFade; target: light; property: "share"; from: 0; to: 1; duration: light.crossFadeMs; easing.type: Easing.InOutSine }

    function kindle() { byClock.stop(); front = 1e6; spreadIn.restart() }                  // opened without smoke: the reach grows
    NumberAnimation { id: spreadIn; target: light; property: "spread"; from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
    function arrive() { spreadIn.stop(); spread = 1; front = 0; byClock.start() }          // an arrival: full reach, behind a front
    Timer { id: byClock; interval: 16; repeat: true
        onTriggered: { if (Arrival.burn() >= 1.25) { light.front = 1e6; stop() } else light.front = Arrival.lightFront() } }
}
