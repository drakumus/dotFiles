// Light caught from the open tab's crystal, for any surface on the panel: the same falloff as the slab's shader,
// measured from the crystal across this item, arriving as the light spreads. `gain` = how much this surface takes.
import QtQuick

Canvas {
    id: caught
    property real gain: 0.36
    property real power: 2            // 1 = like the stone; 2 = duller, drops off sooner
    readonly property real spread: Theme.lightSpread
    readonly property real srcX: Theme.lightX
    onSpreadChanged: requestPaint(); onSrcXChanged: requestPaint(); onWidthChanged: requestPaint(); onVisibleChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset()
        const p = mapFromItem(null, Theme.lightX, Theme.lightY), reach = 70 + 560 * spread
        const far = Math.hypot(Math.max(Math.abs(p.x), Math.abs(p.x - width)), Math.max(Math.abs(p.y), Math.abs(p.y - height))) + 1
        const g = c.createRadialGradient(p.x, p.y, 0, p.x, p.y, far)
        for (let k = 0; k <= 10; k++) { const d = far * k / 10, fall = 1 / (1 + (d / reach) ** 2)
            g.addColorStop(k / 10, "rgba(120,180,255," + (gain * Math.pow(fall, power)).toFixed(3) + ")") }
        c.fillStyle = g; c.fillRect(0, 0, width, height)
    }
}
