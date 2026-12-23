// Day arc of the crafted theme: a channel carved in the stone from sunrise to sunset, filled with gold up to
// the sun; a gold sun by day, a silver crescent resting at the horizon by night. Times are minutes after midnight.
import QtQuick
import "Craft.js" as Craft

Canvas {
    id: a
    property real sunrise: 480
    property real sunset: 1000
    property real nowMin: 720

    readonly property bool day: nowMin >= sunrise && nowMin <= sunset
    readonly property real frac: Math.max(0, Math.min(1, (nowMin - sunrise) / Math.max(1, sunset - sunrise)))
    implicitHeight: 70
    onFracChanged: requestPaint()
    onDayChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const c = getContext("2d"); c.reset()
        const x0 = 12, x1 = width - 12, by = height - 12, rx = (x1 - x0) / 2, ry = height - 24, cx = (x0 + x1) / 2, t = frac
        const arc = (p, q) => (dx, dy) => { c.beginPath(); for (let i = 0; i <= 40; i++) { const u = p + (q - p) * i / 40, ang = Math.PI * (1 - u)
            const x = cx + Math.cos(ang) * rx + dx, y = by - Math.sin(ang) * ry + dy; i ? c.lineTo(x, y) : c.moveTo(x, y) } }
        Craft.carve(c, arc(0, 1), 5)
        if (day && t > 0.005) { c.lineCap = "round"; c.strokeStyle = "rgba(222,195,139,0.30)"; c.lineWidth = 7; arc(0, t)(0, 0); c.stroke(); c.strokeStyle = "#dec38b"; c.lineWidth = 2.2; arc(0, t)(0, 0); c.stroke() }
        // horizon: a printed double rule
        c.strokeStyle = "rgba(214,207,189,0.55)"; c.lineWidth = 1.4; c.beginPath(); c.moveTo(0, by + 4); c.lineTo(width, by + 4); c.stroke()
        c.lineWidth = 0.7; c.beginPath(); c.moveTo(0, by + 7.5); c.lineTo(width, by + 7.5); c.stroke()
        Craft.rivet(c, x0, by, 2.4); Craft.rivet(c, x1, by, 2.4)
        const u = day ? t : 1, ang = Math.PI * (1 - u), sx = cx + Math.cos(ang) * rx, sy = by - Math.sin(ang) * ry
        if (day) {
            const g = c.createRadialGradient(sx, sy, 0, sx, sy, 22); g.addColorStop(0, "rgba(255,220,150,0.55)"); g.addColorStop(1, "rgba(255,200,120,0)")
            c.fillStyle = g; c.fillRect(sx - 24, sy - 24, 48, 48)
            c.beginPath(); c.arc(sx, sy, 8.6, 0, 7); c.fillStyle = "#1a1408"; c.fill()
            const s = c.createRadialGradient(sx - 2.5, sy - 3, 0, sx, sy, 7.6); s.addColorStop(0, "#fff6da"); s.addColorStop(0.5, "#e8c987"); s.addColorStop(1, "#8a6a2c")
            c.beginPath(); c.arc(sx, sy, 7.6, 0, 7); c.fillStyle = s; c.fill()
        } else {
            c.beginPath(); c.arc(sx, sy, 7.6, 0, 7); c.fillStyle = "#06070b"; c.fill()
            const s = c.createRadialGradient(sx - 2, sy - 3, 0, sx, sy, 6.6); s.addColorStop(0, "#ffffff"); s.addColorStop(0.6, "#cdd5e4"); s.addColorStop(1, "#6d778c")
            c.beginPath(); c.arc(sx, sy, 6.6, 0, 7); c.fillStyle = s; c.fill()
            c.beginPath(); c.arc(sx + 3.2, sy - 1.5, 5.6, 0, 7); c.fillStyle = "#0d1019"; c.fill()
        }
    }
}
