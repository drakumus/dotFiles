// One tab crystal on the crafted bar. Four states, each a crystal of its own stacked here and faded by an
// Animator (render thread: they keep moving while the dash is busy putting the panel on screen, and they start
// at once, with no canvas to repaint):
//   base (this item): dark            hov  : dark with the hover glow, in the colour it will be when lit
//   lit : lit                         flare: lit and flaring (hovered while lit, or while its light drives the smoke off)
import QtQuick

Crystal {
    id: tabc
    property string tab: ""
    property real cx: 0
    property bool on: false
    property int igniteMs: 130         // how long lighting takes; long = stays dark, then catches at the end (arrival from closed)
    property bool flareHold: false     // arrival: keep flaring until the smoke is gone
    property bool quick: false         // the tab is moving to the other side: go out promptly, no lingering cross-fade
    readonly property bool hovered: ma.containsMouse
    // The pointer is usually still on the crystal after the click that opened it. That must not hold the arrival's
    // flare on (it looked like a fade that never finished): hover only flares a lit crystal once the pointer has
    // left and come back.
    property bool stale: false
    signal picked(string tab)
    d: Dims.crystalD; y: Dims.crystalY - d / 2
    x: cx - d / 2
    glow: 0

    Crystal { id: hov; anchors.fill: parent; d: tabc.d; glow: 0; hint: 1; seed: tabc.seed; glyph: tabc.glyph; fam: tabc.fam; frac: tabc.frac
        iconSource: tabc.iconSource; badge: tabc.badge; opacity: 0 }
    Crystal { id: lit; anchors.fill: parent; d: tabc.d; glow: 1; seed: tabc.seed; glyph: tabc.glyph; fam: tabc.fam; frac: tabc.frac
        iconSource: tabc.iconSource; badge: tabc.badge; opacity: 0 }
    Item { id: flareWrap; anchors.fill: parent
        Crystal { id: flare; anchors.fill: parent; d: tabc.d; glow: 1; hint: 1; seed: tabc.seed; glyph: tabc.glyph; fam: tabc.fam; frac: tabc.frac
            iconSource: tabc.iconSource; badge: tabc.badge; opacity: 0 } }
    // The arrival's flare ends on the render thread too, on a schedule fixed at the click: one fade over the whole
    // arrival that stays at full until the smoke nears the far corner and is gone shortly after. A timer
    // could not do it: while the panel arrives this thread is too busy, and the fade began late and stuttered.
    OpacityAnimator { id: aWrap; target: flareWrap; from: 1; to: 0
        easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.6, 0, 0.80, 0,  0.83, 0, 0.87, 1, 0.90, 1,  0.93, 1, 0.97, 1, 1, 1] }      // full until ~0.80 (smoke nearing the far corner), gone by ~0.90

    // Every fade is started by hand, with its duration read at that moment (see Fade.qml).
    Fade { id: aHov; target: hov }
    Fade { id: aLit; target: lit }
    Fade { id: aFlare; target: flare }
    readonly property bool arriving: on && igniteMs > 200          // lighting slowly under the smoke
    function settle() {                                            // hover and flare, outside the slow ignition
        if (arriving) return
        aHov.go(hovered && !on ? 1 : 0, hovered && !on ? 60 : 160, Easing.OutCubic)
        const f = on && ((hovered && !stale) || flareHold)
        aFlare.go(f ? 1 : 0, f ? 80 : 110, Easing.OutCubic)       // it recedes to the normal glow
    }
    onOnChanged: {
        if (on) {
            aLit.go(1, igniteMs, igniteMs > 200 ? Easing.InExpo : Easing.OutCubic)
            if (igniteMs > 200) {                                   // arrival: it catches already flaring
                aHov.go(0, 60, Easing.OutCubic); aFlare.go(1, igniteMs, Easing.InExpo)
                aWrap.stop(); flareWrap.opacity = 1
                aWrap.duration = Arrival.dur; aWrap.start()      // even with the pointer resting on it from the click (see stale)
            }
            else settle()
        } else { aLit.go(0, quick ? 140 : 520, quick ? Easing.OutCubic : Easing.InOutQuad); aFlare.go(0, 200, Easing.OutCubic); settle() }     // it dies down slowly: no blink between tabs
    }
    onHoveredChanged: { if (!hovered) stale = false; settle() }
    // after the arrival: hand the flare back to plain hover (by then the scheduled fade above has done its work)
    onFlareHoldChanged: {
        if (flareHold) return
        if (Theme.day) { stale = hovered; settle(); return }      // by day it lit at once, with no scheduled fade: it dies down here
        aFlare.stop(); aWrap.stop(); flare.opacity = 0; flareWrap.opacity = 1
        stale = hovered
    }
    onArrivingChanged: if (!arriving) settle()
    Component.onCompleted: lit.opacity = on ? 1 : 0

    MouseArea { id: ma; hoverEnabled: true; anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: tabc.picked(tabc.tab) }
}
