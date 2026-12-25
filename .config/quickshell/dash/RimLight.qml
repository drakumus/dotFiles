// Light contained by a control's raised rim (design/hover-runes/mock44): the face is lit from a source point
// (a kindled crystal, or the seal at the top middle), the rim's inner wall catches it, a faint graze escapes.
// Controls without an icon put a Seal at the source.
import QtQuick

Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
    id: rl
    property real srcX: width / 2; property real srcY: height / 2
    property real glow: 0; property real inset: 6; property real r: 4
    property real spread: 1            // 0..1: how far the light has got from the source; 1 = everywhere
    onSpreadChanged: requestPaint()
    onGlowChanged: requestPaint(); onSrcXChanged: requestPaint(); onSrcYChanged: requestPaint(); onWidthChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset(); const k = glow; if (k <= 0 || spread <= 0) return
        const x0 = inset, y0 = inset, w = width - inset * 2, h = height - inset * 2
        const face = () => { c.beginPath(); c.moveTo(x0 + r, y0); c.lineTo(x0 + w - r, y0); c.quadraticCurveTo(x0 + w, y0, x0 + w, y0 + r)
            c.lineTo(x0 + w, y0 + h - r); c.quadraticCurveTo(x0 + w, y0 + h, x0 + w - r, y0 + h); c.lineTo(x0 + r, y0 + h)
            c.quadraticCurveTo(x0, y0 + h, x0, y0 + h - r); c.lineTo(x0, y0 + r); c.quadraticCurveTo(x0, y0, x0 + r, y0); c.closePath() }
        const sx = srcX, sy = srcY
        // the face: wide soft fill + intense core, contained inside the rim
        c.save(); face(); c.clip()
        // wide soft fill: reaches the far end of the control, so light pools at every edge
        const reachX = Math.max(sx - x0, x0 + w - sx), reachY = Math.max(sy - y0, y0 + h - sy)
        const f = c.createRadialGradient(sx, sy, 0, sx, sy, Math.hypot(reachX, reachY) * (1.05 + 0.2 * k))
        f.addColorStop(0, Theme.lc("rgba(110,175,255," + (0.30 * k) + ")")); f.addColorStop(0.7, Theme.lc("rgba(90,155,245," + (0.17 * k) + ")")); f.addColorStop(1, Theme.lc("rgba(70,130,235," + (0.12 * k) + ")"))
        c.fillStyle = f; c.fillRect(x0, y0, w, h)
        const g = c.createRadialGradient(sx, sy, 0, sx, sy, 55 + 40 * k)
        g.addColorStop(0, Theme.lc("rgba(130,195,255," + (0.42 * k) + ")")); g.addColorStop(0.45, Theme.lc("rgba(90,155,245," + (0.15 * k) + ")")); g.addColorStop(1, Theme.lc("rgba(60,120,230,0)"))
        c.fillStyle = g; c.fillRect(x0, y0, w, h)
        c.restore()
        // the rim's inner wall catches it: brightest nearest the source
        const wall = c.createRadialGradient(sx, sy, 0, sx, sy, Math.max(w, h) * 0.9)
        wall.addColorStop(0, Theme.lc("rgba(200,230,255," + (0.85 * k) + ")")); wall.addColorStop(1, Theme.lc("rgba(120,175,255," + (0.18 * k) + ")"))
        face(); c.strokeStyle = wall; c.lineWidth = 1.3; c.stroke()
        // a faint graze over the lip -- the only light that escapes
        c.save(); c.beginPath(); c.rect(0, 0, width, height); face(); c.clip("evenodd")
        const lip = c.createRadialGradient(sx, sy, 0, sx, sy, Math.max(w, h) * 0.7)
        lip.addColorStop(0, Theme.lc("rgba(140,200,255," + (0.16 * k) + ")")); lip.addColorStop(1, Theme.lc("rgba(140,200,255,0)"))
        face(); c.strokeStyle = lip; c.lineWidth = inset * 1.6; c.stroke(); c.restore()
        if (spread < 1) {      // the light is still spreading: nothing beyond its front, which has a soft edge
            const ramp = 34, far = Math.hypot(Math.max(sx, width - sx), Math.max(sy, height - sy)), R = spread * (far + ramp)
            const mk = c.createRadialGradient(sx, sy, 0, sx, sy, R)
            mk.addColorStop(0, Theme.lc("rgba(0,0,0,1)")); mk.addColorStop(Math.max(0, (R - ramp) / R), Theme.lc("rgba(0,0,0,1)")); mk.addColorStop(1, Theme.lc("rgba(0,0,0,0)"))
            c.save(); c.globalCompositeOperation = "destination-in"; c.fillStyle = mk; c.fillRect(0, 0, width, height); c.restore()
        }
    }
}
