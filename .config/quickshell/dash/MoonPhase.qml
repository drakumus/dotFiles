// Moon disc lit for a given phase (0 = new, 0.5 = full, 1 = new again), crafted theme:
// a silver moon in a steel collar. Waxing lights the right side (northern hemisphere).
import QtQuick

Canvas {
    id: cv
    property real phase: 0
    implicitWidth: 44
    implicitHeight: 44
    onPhaseChanged: requestPaint()

    onPaint: {
        const c = getContext("2d"); c.reset()
        const r = Math.min(width, height) / 2 - 3.5, cx = width / 2, cy = height / 2
        c.beginPath(); c.arc(cx, cy, r + 2.4, 0, 7); c.fillStyle = "#06070b"; c.fill()
        c.beginPath(); c.arc(cx, cy, r + 1.4, 0, 7); c.fillStyle = "#7a8498"; c.fill()
        c.beginPath(); c.arc(cx - 0.5, cy - 0.5, r + 1.0, 3.3, 5.2); c.strokeStyle = "rgba(240,245,255,0.8)"; c.lineWidth = 1; c.stroke()
        c.beginPath(); c.arc(cx, cy, r, 0, 7); c.fillStyle = "#10141f"; c.fill()

        const p = ((phase % 1) + 1) % 1, side = p < 0.5 ? 1 : -1, k = Math.cos(p * Math.PI * 2), n = 48
        const g = c.createRadialGradient(cx - r * 0.3, cy - r * 0.35, 0, cx, cy, r * 1.1)
        g.addColorStop(0, "#ffffff"); g.addColorStop(0.6, "#d5dcea"); g.addColorStop(1, "#8791a6")
        c.beginPath()
        for (let i = 0; i <= n; i++) {            // limb, top -> bottom
            const t = -Math.PI / 2 + Math.PI * i / n
            const x = cx + side * r * Math.cos(t), y = cy + r * Math.sin(t)
            if (i === 0) c.moveTo(x, y); else c.lineTo(x, y)
        }
        for (let i = n; i >= 0; i--) {            // terminator, bottom -> top
            const t = -Math.PI / 2 + Math.PI * i / n
            c.lineTo(cx + side * k * r * Math.cos(t), cy + r * Math.sin(t))
        }
        c.closePath(); c.fillStyle = g; c.fill()
    }
}
