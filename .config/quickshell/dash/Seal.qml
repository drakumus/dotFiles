// The seal on controls without an icon: the golden-ratio rune (phi: a ring struck through by a stave) in light,
// set over the rim at the top middle. It is the source of the control's hover light (RimLight). `glow` 0..1.
import QtQuick

Canvas {
    id: seal
    property real glow: 0
    width: 18; height: 20
    opacity: Math.min(1, glow * 1.6)
    onGlowChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset(); if (glow <= 0) return
        const cx = width / 2, cy = height / 2, R = 3.7, S = R * 1.618034            // the stave overshoots the ring by the golden ratio
        const path = () => { c.beginPath(); c.ellipse(cx - R, cy - R * 0.9, R * 2, R * 1.8); c.moveTo(cx, cy - S); c.lineTo(cx, cy + S) }
        c.lineCap = "round"; c.lineJoin = "round"
        c.strokeStyle = "rgba(4,6,12,0.85)"; c.lineWidth = 3.4; path(); c.stroke()            // cut into the metal, so it reads over the rim
        c.strokeStyle = "rgba(70,145,255,0.30)"; c.lineWidth = 5.5; path(); c.stroke()
        c.strokeStyle = "rgba(95,165,255,0.55)"; c.lineWidth = 2.6; path(); c.stroke()
        c.strokeStyle = "#e6f3ff"; c.lineWidth = 1.1; path(); c.stroke()
    }
}
