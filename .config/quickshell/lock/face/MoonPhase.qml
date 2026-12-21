// Moon disc lit for a given phase (0 = new, 0.5 = full, 1 = new again).
// Lit limb is a semicircle; the terminator is a half-ellipse whose width
// follows cos(phase angle). Waxing lights the right side (northern hemisphere).
import QtQuick

Canvas {
    id: c
    property real phase: 0
    property color litColor: Theme.goldSoft
    property color rimColor: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.5)
    property color glowColor: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.10)
    property color darkColor: Theme.track
    onLitColorChanged: requestPaint()
    implicitWidth: 44
    implicitHeight: 44
    onPhaseChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const r = Math.min(width, height) / 2 - 2
        const cx = width / 2, cy = height / 2

        // glow + dark disc
        ctx.beginPath()
        ctx.arc(cx, cy, r + 1.5, 0, Math.PI * 2)
        ctx.fillStyle = c.glowColor
        ctx.fill()
        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, Math.PI * 2)
        ctx.fillStyle = c.darkColor
        ctx.fill()

        const p = ((phase % 1) + 1) % 1
        const side = p < 0.5 ? 1 : -1
        const k = Math.cos(p * Math.PI * 2)
        const n = 48
        ctx.beginPath()
        for (let i = 0; i <= n; i++) {            // limb, top -> bottom
            const t = -Math.PI / 2 + Math.PI * i / n
            const x = cx + side * r * Math.cos(t), y = cy + r * Math.sin(t)
            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
        }
        for (let i = n; i >= 0; i--) {            // terminator, bottom -> top
            const t = -Math.PI / 2 + Math.PI * i / n
            ctx.lineTo(cx + side * k * r * Math.cos(t), cy + r * Math.sin(t))
        }
        ctx.closePath()
        ctx.fillStyle = c.litColor
        ctx.fill()

        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, Math.PI * 2)
        ctx.lineWidth = 1
        ctx.strokeStyle = c.rimColor
        ctx.stroke()
    }
}
