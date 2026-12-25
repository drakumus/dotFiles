// The seal on controls without an icon: the golden-ratio rune (phi: a ring struck through by a stave) in light,
// set over the rim at the top middle. It is the source of the control's hover light (RimLight). `glow` 0..1.
import QtQuick
import "Craft.js" as Craft

Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
    id: seal
    property real glow: 0
    width: 18; height: 20
    opacity: Math.min(1, glow * 1.6)
    onGlowChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset(); if (glow <= 0) return
        const path = () => Craft.phi(c, width / 2, height / 2, 3.7)
        c.lineCap = "round"; c.lineJoin = "round"
        c.strokeStyle = Theme.lc("rgba(4,6,12,0.85)"); c.lineWidth = 3.4; path(); c.stroke()            // cut into the metal, so it reads over the rim
        // its light follows `glow`: a selected control's rune burns steadily (0.7), a hovered one flares (1)
        const k = glow, flare = Math.max(0, (k - 0.7) / 0.3)
        if (flare > 0) { c.strokeStyle = Theme.lc("rgba(80,150,255," + (0.30 * flare).toFixed(3) + ")"); c.lineWidth = 8.5; path(); c.stroke() }
        c.strokeStyle = Theme.lc("rgba(70,145,255," + Math.min(0.75, 0.43 * k + 0.25 * flare).toFixed(3) + ")"); c.lineWidth = 5.5; path(); c.stroke()
        c.strokeStyle = Theme.lc("rgba(95,165,255," + Math.min(0.95, 0.79 * k + 0.2 * flare).toFixed(3) + ")"); c.lineWidth = 2.6 + 0.5 * flare; path(); c.stroke()
        c.strokeStyle = Theme.lc(Qt.rgba(0.82 + 0.18 * flare, 0.91 + 0.09 * flare, 1, 1)); c.lineWidth = 1.1 + 0.35 * flare; path(); c.stroke()
    }
}
