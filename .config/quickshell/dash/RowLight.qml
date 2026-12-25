// Light lying across a row from a source at each end: strongest by the ends, still there in the middle, soft above
// and below so it reads as light on the stone and not as a box. (The search's chosen row.)
import QtQuick

Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
    onWidthChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset(); const w = width, h = height
        const g = c.createLinearGradient(0, 0, w, 0)
        g.addColorStop(0, Theme.lc("rgba(190,220,255,0.40)")); g.addColorStop(0.16, Theme.lc("rgba(150,195,255,0.22)")); g.addColorStop(0.5, Theme.lc("rgba(130,180,255,0.11)"))
        g.addColorStop(0.84, Theme.lc("rgba(150,195,255,0.22)")); g.addColorStop(1, Theme.lc("rgba(190,220,255,0.40)"))
        c.fillStyle = g; c.fillRect(0, 0, w, h)
        const m = c.createLinearGradient(0, 0, 0, h)
        m.addColorStop(0, Theme.lc("rgba(0,0,0,0)")); m.addColorStop(0.28, Theme.lc("rgba(0,0,0,1)")); m.addColorStop(0.72, Theme.lc("rgba(0,0,0,1)")); m.addColorStop(1, Theme.lc("rgba(0,0,0,0)"))
        c.globalCompositeOperation = "destination-in"; c.fillStyle = m; c.fillRect(0, 0, w, h)
    }
}
