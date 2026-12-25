// Light caught from the open tab's crystal, for any surface on the panel: the same model as the slab's shader
// (Light.qml), measured from the crystal across this item. `gain` = how much this surface takes.
import QtQuick

Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
    id: caught
    property real gain: 0.36
    property real power: 2            // 1 = like the stone; 2 = duller, drops off sooner
    // repaint whenever the light changes
    readonly property var watch: [Light.x, Light.prevX, Light.share, Light.spread, Light.front]
    onWatchChanged: requestPaint(); onWidthChanged: requestPaint(); onVisibleChanged: requestPaint()
    function pool(c, x, reach, k, front) {          // one light's pool across this item
        const p = mapFromItem(null, x, Light.y)
        const far = Math.hypot(Math.max(Math.abs(p.x), Math.abs(p.x - width)), Math.max(Math.abs(p.y), Math.abs(p.y - height))) + 1
        const g = c.createRadialGradient(p.x, p.y, 0, p.x, p.y, far)
        for (let i = 0; i <= 10; i++) { const d = far * i / 10
            g.addColorStop(i / 10, Theme.lc("rgba(120,180,255," + (gain * k * (front ? Light.reached(d) : 1) * Math.pow(Light.fall(d, reach), power)).toFixed(3) + ")")) }
        c.fillStyle = g; c.fillRect(0, 0, width, height)
    }
    onPaint: {
        const c = getContext("2d"); c.reset()
        pool(c, Light.x, Light.reach, Light.share, true)
        if (Light.prevGain > 0.01) pool(c, Light.prevX, Light.fullReach, Light.prevGain, false)      // the previous tab's crystal, still fading
    }
}
