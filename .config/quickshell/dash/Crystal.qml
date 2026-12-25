// A symbol crystal: the tab and button gem of the crafted theme (design/symbol-crystals).
// glow 0..1 kindles it. Shows a glyph, or an SVG status icon, with an optional count badge.
import QtQuick

Item {
    id: sc
    property string glyph; property real glow: 0; property real d: 34; property int seed: 4
    property string fam: Theme.font; property real frac: 0.5
    property bool soft: false        // soft: light spread evenly through the whole orb
    property string iconSource: ""     // an SVG status icon instead of a glyph (volume, battery)
    property string badge: ""          // a small count etched at the top right (notifications)
    property real castR: 0             // > 0: the lit crystal casts light this far onto what is around it
    property real hint: 0              // hover: a soft glow in the colour the crystal will be when lit
    onHintChanged: hintCv.requestPaint()
    onGlowChanged: { body.requestPaint(); surf.requestPaint(); cast.requestPaint(); hintCv.requestPaint() }
    width: d; height: d
    function mix(a, b, t) { return "rgba(" + [0, 1, 2].map(i => Math.round(a[i] + (b[i] - a[i]) * t)).join(",") + "," + (a[3] + (b[3] - a[3]) * t) + ")" }
    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();      // (light now handled by the control's RimLight)
        id: cast
        visible: sc.castR > 0
        x: -sc.castR; y: -sc.castR; width: sc.width + 2 * sc.castR; height: sc.height + 2 * sc.castR; z: -1
        onPaint: { const c = getContext("2d"); c.reset(); if (sc.glow <= 0 || sc.castR <= 0) return; const cx = width / 2, cy = height / 2, k = sc.glow
            const f = c.createRadialGradient(cx, cy, 0, cx, cy, width / 2)          // the wide soft source behind it: lights the surface
            f.addColorStop(0, Theme.lc("rgba(105,170,255," + (0.20 * k) + ")")); f.addColorStop(0.35, Theme.lc("rgba(90,150,245," + (0.11 * k) + ")")); f.addColorStop(0.7, Theme.lc("rgba(75,135,235," + (0.04 * k) + ")")); f.addColorStop(1, Theme.lc("rgba(60,120,230,0)"))
            c.fillStyle = f; c.fillRect(0, 0, width, height)
            const g = c.createRadialGradient(cx, cy, 0, cx, cy, sc.width * 0.5 + Math.min(sc.castR, sc.width) * 0.55); g.addColorStop(0, Theme.lc("rgba(125,195,255," + (0.55 * k) + ")")); g.addColorStop(0.4, Theme.lc("rgba(80,150,240," + (0.15 * k) + ")")); g.addColorStop(1, Theme.lc("rgba(60,120,230,0)"))
            c.fillStyle = g; c.fillRect(0, 0, width, height) }
    }
    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();      // body: depth gradient, cloudy veils, inclusions, hairline fractures
        id: body
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d"); c.reset(); const R = width / 2 - 0.5, cx = width / 2, cy = height / 2, k = sc.glow
            let s = sc.seed * 7919 + 3; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647
            c.save(); c.beginPath(); c.arc(cx, cy, R, 0, 2 * Math.PI); c.clip()
            // kindles from the core outward: the lit stops lead the dark ones
            const g = c.createRadialGradient(cx - R * 0.15, cy - R * 0.2, R * 0.05, cx, cy, R)
            const core = Math.min(1, k * 1.6), mid = Math.max(0, Math.min(1, k * 1.6 - 0.25)), rim = Math.max(0, Math.min(1, k * 1.6 - 0.6))
            if (sc.soft) {   // even glow rim to rim, the core only a little brighter
                g.addColorStop(0,    Theme.gem(sc.mix([58, 74, 108, 1], [178, 216, 252, 1], core)))
                g.addColorStop(0.5,  Theme.gem(sc.mix([34, 44, 69, 1],  [150, 200, 250, 1], mid)))
                g.addColorStop(0.88, Theme.gem(sc.mix([17, 22, 36, 1],  [118, 176, 242, 1], rim)))
                g.addColorStop(1,    Theme.gem(sc.mix([11, 15, 26, 1],  [78, 132, 210, 1], rim)))
            } else {
            g.addColorStop(0,    Theme.gem(sc.mix([58, 74, 108, 1], [212, 236, 255, 1], core)))
            g.addColorStop(0.45, Theme.gem(sc.mix([34, 44, 69, 1],  [106, 169, 234, 1], mid)))
            g.addColorStop(0.85, Theme.gem(sc.mix([17, 22, 36, 1],  [44, 90, 168, 1], rim)))
            g.addColorStop(1,    Theme.gem(sc.mix([11, 15, 26, 1],  [22, 48, 94, 1], rim)))
            }
            c.fillStyle = g; c.fillRect(0, 0, width, height)
            for (let j = 0; j < 7; j++) {
                const x = cx + (rnd() - 0.5) * R * 1.4, y = cy + (rnd() - 0.5) * R * 1.4, r = R * (0.25 + rnd() * 0.4)
                const vg = c.createRadialGradient(x, y, 0, x, y, r)
                vg.addColorStop(0, Theme.gem(sc.mix([150, 170, 210, 0.12], [235, 248, 255, 0.22], k))); vg.addColorStop(1, Theme.gem("rgba(150,170,210,0)"))
                c.fillStyle = vg; c.fillRect(x - r, y - r, r * 2, r * 2)
            }
            for (let j = 0; j < 22; j++) { c.fillStyle = Theme.gem(sc.mix([170, 190, 230, 0.15 + rnd() * 0.3], [255, 255, 255, 0.3 + rnd() * 0.5], k))
                c.fillRect(cx + (rnd() - 0.5) * R * 1.7, cy + (rnd() - 0.5) * R * 1.7, 0.7, 0.7) }
            c.strokeStyle = Theme.gem(sc.mix([190, 210, 245, 0.16], [255, 255, 255, 0.35], k)); c.lineWidth = 0.5
            for (let j = 0; j < 2; j++) { let x = cx + (rnd() - 0.5) * R, y = cy + (rnd() - 0.5) * R, a = rnd() * Math.PI * 2
                c.beginPath(); c.moveTo(x, y); for (let q = 0; q < 5; q++) { a += (rnd() - 0.5) * 0.9; x += Math.cos(a) * R * 0.18; y += Math.sin(a) * R * 0.18; c.lineTo(x, y) } c.stroke() }
            c.restore()
            c.beginPath(); c.arc(cx, cy, R - 0.3, 0, 2 * Math.PI); c.strokeStyle = Theme.gem(sc.mix([0, 0, 0, 0.7], [20, 50, 110, 0.6], k)); c.lineWidth = 1; c.stroke()
        }
    }
    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();      // hover hint: the lit colours, faintly, plus a thin halo
        id: hintCv
        x: -6; y: -6; width: sc.width + 12; height: sc.height + 12
        visible: sc.hint > 0.01
        onPaint: { const c = getContext("2d"); c.reset(); const k = sc.hint * (1 - sc.glow), kl = sc.hint * sc.glow
            const cx = width / 2, cy = height / 2, R = sc.width / 2 - 0.5
            if (kl > 0) {                 // hovering a lit crystal: it flares, a brighter rim of light and a whiter heart
                const h2 = c.createRadialGradient(cx, cy, R * 0.75, cx, cy, R + 6)
                h2.addColorStop(0, Theme.lc("rgba(170,215,255," + (0.70 * kl) + ")")); h2.addColorStop(0.5, Theme.lc("rgba(110,175,255," + (0.35 * kl) + ")")); h2.addColorStop(1, Theme.lc("rgba(60,120,230,0)"))
                c.fillStyle = h2; c.fillRect(0, 0, width, height)
                const w2 = c.createRadialGradient(cx - R * 0.15, cy - R * 0.2, 0, cx, cy, R)
                w2.addColorStop(0, Theme.lc("rgba(255,255,255," + (0.42 * kl) + ")")); w2.addColorStop(0.6, Theme.lc("rgba(215,238,255," + (0.20 * kl) + ")")); w2.addColorStop(1, Theme.lc("rgba(160,205,255," + (0.10 * kl) + ")"))
                c.beginPath(); c.arc(cx, cy, R, 0, 2 * Math.PI); c.fillStyle = w2; c.fill()
            }
            if (k <= 0) return
            const h = c.createRadialGradient(cx, cy, R * 0.8, cx, cy, R + 6)
            h.addColorStop(0, Theme.lc("rgba(70,140,250," + (0.45 * k) + ")")); h.addColorStop(1, Theme.lc("rgba(60,120,230,0)"))
            c.fillStyle = h; c.fillRect(0, 0, width, height)
            const g = c.createRadialGradient(cx - R * 0.15, cy - R * 0.2, R * 0.05, cx, cy, R)
            g.addColorStop(0, Theme.gem("rgba(212,236,255," + (0.50 * k) + ")")); g.addColorStop(0.45, Theme.gem("rgba(106,169,234," + (0.50 * k) + ")")); g.addColorStop(0.85, Theme.gem("rgba(44,90,168," + (0.45 * k) + ")")); g.addColorStop(1, Theme.gem("rgba(22,48,94," + (0.35 * k) + ")"))
            c.beginPath(); c.arc(cx, cy, R, 0, 2 * Math.PI); c.fillStyle = g; c.fill() }
    }
    TextMetrics { id: tm; text: sc.glyph; font.family: sc.fam; font.pixelSize: Math.round(sc.d * sc.frac) }
    Item {
        anchors.fill: parent
        Repeater {      // light escaping around the icon, grows with the glow
            model: 3
            Text { text: sc.glyph; color: Theme.lc("#bfe2ff"); opacity: (0.35 - index * 0.09) * sc.glow * (sc.soft ? 0.5 : 1); font: tm.font; scale: 1 + (0.12 + index * 0.1) * sc.glow
                   x: icon.x; y: icon.y; transformOrigin: Item.Center }
        }
        Text {
            id: icon
            text: sc.glyph; font: tm.font
            color: Theme.lc(Qt.rgba(0.66 + 0.34 * sc.glow, 0.74 + 0.26 * sc.glow, 0.90 + 0.10 * sc.glow, 1))
            opacity: 0.85 + 0.15 * sc.glow
            x: sc.width / 2 - (tm.tightBoundingRect.x + tm.tightBoundingRect.width / 2)
            y: sc.height / 2 - (baselineOffset + tm.tightBoundingRect.y + tm.tightBoundingRect.height / 2)
        }
    }
    Image {
        visible: sc.iconSource !== ""
        anchors.centerIn: parent
        width: Math.round(sc.d * 0.58); height: width
        sourceSize.width: width * 2; sourceSize.height: height * 2
        fillMode: Image.PreserveAspectFit; smooth: true
        source: sc.iconSource
        opacity: 0.85 + 0.15 * sc.glow
    }
    Text {
        visible: sc.badge !== ""
        x: sc.width * 0.60; y: sc.height * 0.10
        text: sc.badge; color: Theme.lc("#f4f8ff")
        font { family: Theme.font; pixelSize: Math.round(sc.d * 0.26); weight: Font.Bold }
        style: Text.Outline; styleColor: "#0a0d16"
    }
    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();      // surface gloss over the icon
        id: surf
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d"); c.reset(); const R = width / 2 - 0.5, cx = width / 2, cy = height / 2, k = sc.glow
            c.save(); c.beginPath(); c.arc(cx, cy, R, 0, 2 * Math.PI); c.clip()
            const hg = c.createRadialGradient(cx - R * 0.35, cy - R * 0.55, 0, cx - R * 0.35, cy - R * 0.55, R * 0.75)
            hg.addColorStop(0, Theme.lc("rgba(255,255,255," + (0.30 + 0.25 * k) + ")")); hg.addColorStop(1, Theme.lc("rgba(255,255,255,0)"))
            c.fillStyle = hg; c.beginPath(); c.ellipse(cx - R * 0.95, cy - R * 0.98, R * 1.25, R * 0.8); c.fill()
            c.restore()
            c.beginPath(); c.arc(cx, cy, R - 1.2, Math.PI * 0.15, Math.PI * 0.85); c.strokeStyle = Theme.lc("rgba(170,205,255," + (0.18 + 0.32 * k) + ")"); c.lineWidth = 0.8; c.stroke()
        }
    }
}
