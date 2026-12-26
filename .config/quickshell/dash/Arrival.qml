// The arrival: what happens when a panel is opened from closed. Smoke pours from the tab's dark crystal and
// covers the panel; the crystal catches; its light expands and drives the smoke off, the light following the
// smoke's edge. By day it is a thrown bolt instead (Spear.qml): from the crystal, which is lit at once, to the forged diamond in the bottom rail; light spreads
// from there back up to the crystal, making the slab as it goes, and is then drawn into it. The panel under it is fully lit from the start: there is no front to follow. Everything that takes part reads its timing from here, measured from one instant, `t0`.
// To change the pace, change coverMs / catchMs / retreatMs: nothing else needs editing (the shaders get the
// fractions as uniforms).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property int coverMs: Theme.day ? 760 : 700             // the smoke has formed: it has thickened to cover the slab
    readonly property int catchMs: Theme.day ? 810 : 720             // the crystal catches; the smoke starts to give way
    readonly property int retreatMs: Theme.day ? 640 : 1000          // ...and is gone this long after
    readonly property int dur: catchMs + retreatMs
    readonly property real coverAt: coverMs / dur  // as fractions of the whole
    readonly property real catchAt: catchMs / dur
    readonly property real smokeScale: 0.5         // the smoke is drawn at this fraction of the screen's pixels

    // The smoke's retreating edge is `burn * edgeSpeed - edgeLead` px from the crystal (burn 0..1 over the retreat;
    // this mirrors smoke.frag's `burn * 1.75 - d * 1.25` with d = px / 1150). The light follows lightLag px behind.
    readonly property real edgeSpeed: 1610
    readonly property real edgeLead: 120
    readonly property real lightLag: 230

    property real t0: 0
    function start() { t0 = Date.now() }
    function progress() { return (Date.now() - t0) / dur }                    // < 0 or >= 1: no arrival in progress
    function burn() { return (progress() - catchAt) / (1 - catchAt) }
    function lightFront() { return Theme.day ? 1e6 : Math.max(0, burn() * edgeSpeed - edgeLead - lightLag) }
}
