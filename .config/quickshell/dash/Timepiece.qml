// The timepiece (design/locked-timepiece-2026-12-22), live. It is assembled from Blender layers:
//   base  : the face, nothing lit, no hands            lit : the same with every pip and crystal lit
//   hour / minute / second / hub : each part alone, pointing at 12
// The lit layer is revealed by angle (minute stones up to the minute, hour crystals up to the hour) through a
// mask; the hands are turned. Gold by day, silver by night.
import QtQuick
import QtQuick.Effects

Item {
    id: tp
    property date now: new Date()
    property bool night: false
    implicitWidth: 200; implicitHeight: 200
    readonly property string set: "timepiece2/tp-" + (night ? "night" : "day") + "-"
    readonly property string stones: night ? set : "timepiece2/tp-garnet-"       // by day the face's stones are garnet with white light in them (design/gold/garnet.py)
    readonly property int mm: now.getMinutes()
    readonly property int h12: (now.getHours() % 12) || 12
    readonly property real u: width / 240                       // px per model unit (the render spans 240)

    Image { anchors.fill: parent; source: tp.stones + "base.png"; smooth: true; mipmap: true }

    Image { id: lit; anchors.fill: parent; source: tp.stones + "lit.png"; smooth: true; mipmap: true; visible: false }
    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
        id: mask
        anchors.fill: parent; visible: false; layer.enabled: true
        Connections { target: tp; function onMmChanged() { mask.requestPaint() } function onH12Changed() { mask.requestPaint() } }
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset(); c.fillStyle = Theme.lc("#ffffff")
            const cx = width / 2, cy = height / 2
            const ring = (r0, r1, a0, a1) => { c.beginPath(); c.arc(cx, cy, r1 * tp.u, a0 - Math.PI / 2, a1 - Math.PI / 2); c.arc(cx, cy, r0 * tp.u, a1 - Math.PI / 2, a0 - Math.PI / 2, true); c.closePath(); c.fill() }
            const m = Math.PI / 30, h = Math.PI / 6
            ring(77.8, 105, -0.5 * m, (tp.mm + 0.49) * m)                               // minute stones: 0 .. the minute (never quite a full turn: at :59 that would fill the middle too)
            if (tp.h12 === 12) ring(44, 77.8, 0, 2 * Math.PI)                           // hour crystals: 1 .. the hour
            else ring(44, 77.8, 0.5 * h, (tp.h12 + 0.5) * h)
        }
    }
    MultiEffect { anchors.fill: parent; source: lit; maskEnabled: true; maskSource: mask }

    Item {
        id: hands
        anchors.fill: parent; visible: false; layer.enabled: true
        Image { anchors.fill: parent; source: tp.set + "hour.png"; smooth: true; mipmap: true
            rotation: ((tp.now.getHours() % 12) + tp.now.getMinutes() / 60) * 30 }
        Image { anchors.fill: parent; source: tp.set + "minute.png"; smooth: true; mipmap: true
            rotation: (tp.now.getMinutes() + tp.now.getSeconds() / 60) * 6 }
        Image { anchors.fill: parent; source: tp.set + "second.png"; smooth: true; mipmap: true
            rotation: Math.floor(tp.now.getTime() / 1000) % 86400 * 6                   // keeps turning forward past the minute
            Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutBack } } }
    }
    MultiEffect { anchors.fill: parent; source: hands                                 // the hands stand off the face: a short soft shadow
        shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.55; shadowBlur: 0.35
        shadowHorizontalOffset: Math.max(1, tp.width * 0.008); shadowVerticalOffset: Math.max(1.5, tp.width * 0.012) }
    Image { anchors.fill: parent; source: tp.set + "hub.png"; smooth: true; mipmap: true }

    // The metal catches the open tab crystal's light: a wash across the face from the side that faces the
    // crystal and a glint along that side of the bezel, arriving as the light spreads over the panel.
    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
        id: caught
        anchors.fill: parent
        readonly property var watch: [Light.x, Light.share, Light.spread, Light.front]
        onWatchChanged: requestPaint(); onWidthChanged: requestPaint()
        onVisibleChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const p = tp.mapFromItem(null, Light.x, Light.y), cx = width / 2, cy = height / 2
            const dx = p.x - cx, dy = p.y - cy, dist = Math.hypot(dx, dy); if (dist < 1) return
            const k = Math.max(Light.prevGain, Math.max(0, Math.min(1, (Light.edge - dist + width / 2) / 220))); if (k <= 0) return     // prevGain: stays lit while tabs change
            const ux = dx / dist, uy = dy / dist, R = 107 * tp.u
            c.beginPath(); c.arc(cx, cy, R, 0, 2 * Math.PI); c.clip()             // the metal only: not the soft shadow round the bezel
            const g = c.createLinearGradient(cx + ux * R, cy + uy * R, cx - ux * R, cy - uy * R)       // lit side -> far side
            g.addColorStop(0, Theme.lc("rgba(120,185,255," + (0.30 * k) + ")")); g.addColorStop(0.45, Theme.lc("rgba(95,160,250," + (0.12 * k) + ")")); g.addColorStop(1, Theme.lc("rgba(70,130,235,0.02)"))
            c.fillStyle = g; c.fillRect(0, 0, width, height)
            const a = Math.atan2(uy, ux), rb = 104.5 * tp.u                      // the glint: brightest where the bezel faces the crystal
            for (let i = -24; i <= 24; i++) {
                const t = i / 24, aa = a + t * 1.15, w = (1 - t * t) ** 2
                c.beginPath(); c.arc(cx, cy, rb, aa - 0.03, aa + 0.03)
                c.strokeStyle = Theme.lc("rgba(215,238,255," + (0.55 * k * w) + ")"); c.lineWidth = 2.2 * tp.u; c.stroke()
                c.beginPath(); c.arc(cx, cy, rb, aa - 0.03, aa + 0.03)
                c.strokeStyle = Theme.lc("rgba(110,175,255," + (0.28 * k * w) + ")"); c.lineWidth = 5 * tp.u; c.stroke()
            }
        }
    }
}
