import QtQuick
Window {
    id: root
    width: 2048; height: 760; visible: true
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#141824" } GradientStop { position: 1; color: "#07080c" } } }
    // symbol crystal (smooth, chosen): round polished abyss crystal, icon
    // suspended at the centre. glow 0..1 drives every layer, so it can kindle.
    component SymbolCrystal: Item {
        id: sc
        property string glyph; property real glow: 0; property real d: 34; property int seed: 4
        property bool soft: false        // soft: light spread evenly through the whole orb
        property bool lit: glow > 0.5
        onGlowChanged: { body.requestPaint(); surf.requestPaint(); cast.requestPaint() }
        width: d; height: d
        function mix(a, b, t) { return "rgba(" + [0, 1, 2].map(i => Math.round(a[i] + (b[i] - a[i]) * t)).join(",") + "," + (a[3] + (b[3] - a[3]) * t) + ")" }
        Canvas {      // (light now handled by the control's RimLight)
            id: cast
            visible: false
            x: -170; y: -120; width: sc.width + 340; height: sc.height + 240; z: -1
            onPaint: { const c = getContext("2d"); c.reset(); if (sc.glow <= 0) return; const cx = width / 2, cy = height / 2, k = sc.glow
                const f = c.createRadialGradient(cx, cy, 0, cx, cy, 120 + 70 * k)          // wide, soft, underneath
                f.addColorStop(0, "rgba(110,175,255," + (0.28 * k) + ")"); f.addColorStop(0.5, "rgba(85,145,240," + (0.13 * k) + ")"); f.addColorStop(1, "rgba(60,120,230,0)")
                c.fillStyle = f; c.fillRect(0, 0, width, height)
                const g = c.createRadialGradient(cx, cy, 0, cx, cy, 60 + 50 * k); g.addColorStop(0, "rgba(120,190,255," + (0.40 * k) + ")"); g.addColorStop(0.4, "rgba(80,150,240," + (0.15 * k) + ")"); g.addColorStop(1, "rgba(60,120,230,0)")
                c.fillStyle = g; c.fillRect(0, 0, width, height) }
        }
        Canvas {      // body: depth gradient, cloudy veils, inclusions, hairline fractures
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
                    g.addColorStop(0,    sc.mix([58, 74, 108, 1], [178, 216, 252, 1], core))
                    g.addColorStop(0.5,  sc.mix([34, 44, 69, 1],  [150, 200, 250, 1], mid))
                    g.addColorStop(0.88, sc.mix([17, 22, 36, 1],  [118, 176, 242, 1], rim))
                    g.addColorStop(1,    sc.mix([11, 15, 26, 1],  [78, 132, 210, 1], rim))
                } else {
                g.addColorStop(0,    sc.mix([58, 74, 108, 1], [212, 236, 255, 1], core))
                g.addColorStop(0.45, sc.mix([34, 44, 69, 1],  [106, 169, 234, 1], mid))
                g.addColorStop(0.85, sc.mix([17, 22, 36, 1],  [44, 90, 168, 1], rim))
                g.addColorStop(1,    sc.mix([11, 15, 26, 1],  [22, 48, 94, 1], rim))
                }
                c.fillStyle = g; c.fillRect(0, 0, width, height)
                for (let j = 0; j < 7; j++) {
                    const x = cx + (rnd() - 0.5) * R * 1.4, y = cy + (rnd() - 0.5) * R * 1.4, r = R * (0.25 + rnd() * 0.4)
                    const vg = c.createRadialGradient(x, y, 0, x, y, r)
                    vg.addColorStop(0, sc.mix([150, 170, 210, 0.12], [235, 248, 255, 0.22], k)); vg.addColorStop(1, "rgba(150,170,210,0)")
                    c.fillStyle = vg; c.fillRect(x - r, y - r, r * 2, r * 2)
                }
                for (let j = 0; j < 22; j++) { c.fillStyle = sc.mix([170, 190, 230, 0.15 + rnd() * 0.3], [255, 255, 255, 0.3 + rnd() * 0.5], k)
                    c.fillRect(cx + (rnd() - 0.5) * R * 1.7, cy + (rnd() - 0.5) * R * 1.7, 0.7, 0.7) }
                c.strokeStyle = sc.mix([190, 210, 245, 0.16], [255, 255, 255, 0.35], k); c.lineWidth = 0.5
                for (let j = 0; j < 2; j++) { let x = cx + (rnd() - 0.5) * R, y = cy + (rnd() - 0.5) * R, a = rnd() * Math.PI * 2
                    c.beginPath(); c.moveTo(x, y); for (let q = 0; q < 5; q++) { a += (rnd() - 0.5) * 0.9; x += Math.cos(a) * R * 0.18; y += Math.sin(a) * R * 0.18; c.lineTo(x, y) } c.stroke() }
                c.restore()
                c.beginPath(); c.arc(cx, cy, R - 0.3, 0, 2 * Math.PI); c.strokeStyle = sc.mix([0, 0, 0, 0.7], [20, 50, 110, 0.6], k); c.lineWidth = 1; c.stroke()
            }
        }
        TextMetrics { id: tm; text: sc.glyph; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Math.round(sc.d * 0.5) }
        Item {
            anchors.fill: parent
            Repeater {      // light escaping around the icon, grows with the glow
                model: 3
                Text { text: sc.glyph; color: "#bfe2ff"; opacity: (0.35 - index * 0.09) * sc.glow * (sc.soft ? 0.5 : 1); font: tm.font; scale: 1 + (0.12 + index * 0.1) * sc.glow
                       x: icon.x; y: icon.y; transformOrigin: Item.Center }
            }
            Text {
                id: icon
                text: sc.glyph; font: tm.font
                color: Qt.rgba(0.66 + 0.34 * sc.glow, 0.74 + 0.26 * sc.glow, 0.90 + 0.10 * sc.glow, 1)
                opacity: 0.85 + 0.15 * sc.glow
                x: sc.width / 2 - (tm.tightBoundingRect.x + tm.tightBoundingRect.width / 2)
                y: sc.height / 2 - (baselineOffset + tm.tightBoundingRect.y + tm.tightBoundingRect.height / 2)
            }
        }
        Canvas {      // surface gloss over the icon
            id: surf
            anchors.fill: parent
            onPaint: {
                const c = getContext("2d"); c.reset(); const R = width / 2 - 0.5, cx = width / 2, cy = height / 2, k = sc.glow
                c.save(); c.beginPath(); c.arc(cx, cy, R, 0, 2 * Math.PI); c.clip()
                const hg = c.createRadialGradient(cx - R * 0.35, cy - R * 0.55, 0, cx - R * 0.35, cy - R * 0.55, R * 0.75)
                hg.addColorStop(0, "rgba(255,255,255," + (0.30 + 0.25 * k) + ")"); hg.addColorStop(1, "rgba(255,255,255,0)")
                c.fillStyle = hg; c.beginPath(); c.ellipse(cx - R * 0.95, cy - R * 0.98, R * 1.25, R * 0.8); c.fill()
                c.restore()
                c.beginPath(); c.arc(cx, cy, R - 1.2, Math.PI * 0.15, Math.PI * 0.85); c.strokeStyle = "rgba(170,205,255," + (0.18 + 0.32 * k) + ")"; c.lineWidth = 0.8; c.stroke()
            }
        }
    }
    // light from a source INSIDE a control, contained by its raised rim: lights the
    // face (key + wide fill, clipped inside the rim), catches the rim's inner wall
    // (brightest near the source), and only grazes faintly over the lip.
    component RimLight: Canvas {
        id: rl
        property real srcX: width / 2; property real srcY: height / 2
        property real glow: 0; property real inset: 6; property real r: 4
        onGlowChanged: requestPaint(); onSrcXChanged: requestPaint(); onSrcYChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset(); const k = glow; if (k <= 0) return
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
            f.addColorStop(0, "rgba(110,175,255," + (0.30 * k) + ")"); f.addColorStop(0.7, "rgba(90,155,245," + (0.17 * k) + ")"); f.addColorStop(1, "rgba(70,130,235," + (0.12 * k) + ")")
            c.fillStyle = f; c.fillRect(x0, y0, w, h)
            const g = c.createRadialGradient(sx, sy, 0, sx, sy, 55 + 40 * k)
            g.addColorStop(0, "rgba(130,195,255," + (0.42 * k) + ")"); g.addColorStop(0.45, "rgba(90,155,245," + (0.15 * k) + ")"); g.addColorStop(1, "rgba(60,120,230,0)")
            c.fillStyle = g; c.fillRect(x0, y0, w, h)
            c.restore()
            // the rim's inner wall catches it: brightest nearest the source
            const wall = c.createRadialGradient(sx, sy, 0, sx, sy, Math.max(w, h) * 0.9)
            wall.addColorStop(0, "rgba(200,230,255," + (0.85 * k) + ")"); wall.addColorStop(1, "rgba(120,175,255," + (0.18 * k) + ")")
            face(); c.strokeStyle = wall; c.lineWidth = 1.3; c.stroke()
            // a faint graze over the lip -- the only light that escapes
            c.save(); c.beginPath(); c.rect(0, 0, width, height); face(); c.clip("evenodd")
            const lip = c.createRadialGradient(sx, sy, 0, sx, sy, Math.max(w, h) * 0.7)
            lip.addColorStop(0, "rgba(140,200,255," + (0.16 * k) + ")"); lip.addColorStop(1, "rgba(140,200,255,0)")
            face(); c.strokeStyle = lip; c.lineWidth = inset * 1.6; c.stroke(); c.restore()
        }
    }

    readonly property int rx: 2048 - 540
    readonly property var right: [[51, "\uf030"], [127, "\uf028"], [203, "\uf1eb"], [279, "\uf2db"], [355, "\uf017"]]
    readonly property var left: [[42, "\uf0f3"], [118, "\uf11c"]]
    property int active: 1
    // the armour pieces (generated at 2x, shown at 1x)
    Image { x: 0; y: 0; width: 190; height: 56; source: "l2-lit.png"; smooth: true; mipmap: true }
    Image { x: root.rx; y: -2; width: 540; height: 62; source: "fullbar-lit.png"; smooth: true; mipmap: true }
    Repeater { model: root.left
        SymbolCrystal { x: modelData[0] - 11; y: 13; d: 22; glyph: modelData[1]; glow: 0; seed: 3 + index } }
    Repeater { model: root.right
        SymbolCrystal { x: root.rx + modelData[0] - 22; y: 0.5; d: 44; glyph: modelData[1]; glow: index === root.active ? 1 : 0; seed: 7 + index } }
    // clock on the nameplate
    // the clock as runes: angular numerals cut into the steel, cobalt light in the grooves
    Canvas {
        id: runeClock
        x: root.rx + 442; y: 3; width: 90; height: 44
        property string time: "13:42"
        readonly property var glyphs: ({
            "0": [[[0,1],[2,0],[4,1],[4,6],[2,7],[0,6],[0,1]]],
            "1": [[[0.8,2],[2.2,0],[2.2,7]]],
            "2": [[[0,1.2],[2,0],[4,1.2],[4,3],[0,7],[4,7]]],
            "3": [[[0,0],[4,0],[1.6,3],[4,5],[2,7],[0,6]]],
            "4": [[[3,7],[3,0],[0,4.6],[4,4.6]]],
            "5": [[[4,0],[0,0],[0,3],[3,3],[4,4.6],[2,7],[0,6]]],
            "6": [[[3.6,0],[0,3.6],[0,6],[2,7],[4,5.6],[2,3.6],[0,4.6]]],
            "7": [[[0,0],[4,0],[1.6,7]]],
            "8": [[[2,0],[4,1.6],[0,5.4],[2,7],[4,5.4],[0,1.6],[2,0]]],
            "9": [[[4,2.6],[2,3.6],[0,2],[2,0],[4,1.6],[4,4],[1,7]]],
            ":": [[[1,1.6],[1.7,2.3],[1,3],[0.3,2.3],[1,1.6]], [[1,4.2],[1.7,4.9],[1,5.6],[0.3,4.9],[1,4.2]]]
        })
        onPaint: {
            const c = getContext("2d"); c.clearRect(0, 0, width, height)
            const u = 3.0, adv = { ":": 2.2 }
            let total = 0
            for (const ch of time) total += ((adv[ch] || 4) + 1.5) * u
            let x0 = (width - total + 1.5 * u) / 2, y0 = (height - 7 * u) / 2
            function trace(dx, dy) {
                let x = x0
                c.beginPath()
                for (const ch of time) {
                    for (const st of glyphs[ch]) {
                        st.forEach((p, i) => { const px = x + p[0] * u + dx, py = y0 + p[1] * u + dy; i ? c.lineTo(px, py) : c.moveTo(px, py) })
                    }
                    x += ((adv[ch] || 4) + 1.5) * u
                }
            }
            c.lineJoin = "miter"; c.lineCap = "square"
            trace(0, 0); c.strokeStyle = "rgba(40,110,255,0.16)"; c.lineWidth = 15; c.stroke()        // wide abyssal halo on the steel
            trace(0, 0); c.strokeStyle = "rgba(60,140,255,0.34)"; c.lineWidth = 9; c.stroke()
            trace(0, 0); c.strokeStyle = "rgba(90,170,255,0.75)"; c.lineWidth = 5; c.stroke()
            trace(0, 0); c.strokeStyle = "#8fd0ff"; c.lineWidth = 2.8; c.stroke()                     // cobalt
            trace(0, 0); c.strokeStyle = "#f4fbff"; c.lineWidth = 1.3; c.stroke()                     // white-hot core
        }
    }
    // workspace name (unchanged style)
    Text { x: 206; y: 0; height: 46; verticalAlignment: Text.AlignVCenter; text: "dev"; color: "#f1e5ac"
        font { family: "JetBrainsMono Nerd Font"; pixelSize: 18; bold: true } }
    // workspaces: the current pips + selected-tab border
    Row { anchors.horizontalCenter: parent.horizontalCenter; y: 0; height: 46; spacing: 0
        Repeater { model: 5
            Item { width: index === 1 ? 46 : 34; height: 46
                BorderImage { visible: index === 1; anchors.fill: parent; source: "tab_selected.png"; border { left: 10; right: 10; top: 10; bottom: 10 }
                    horizontalTileMode: BorderImage.Round; verticalTileMode: BorderImage.Round
                    Rectangle { anchors.fill: parent; anchors.margins: 10; color: "#303030"; z: -1 } }
                Text { anchors.centerIn: parent; text: index === 1 ? "\u25c6" : "\u25c7"; color: "#f1e5ac"; font { pixelSize: 18; bold: true }
                    style: Text.Raised; styleColor: "#806f3a" } } } }
    // the crystal's light reaching down into the fixed panel
    Image { x: 1386; y: 62; width: 640; height: 700; source: "panel.png"; fillMode: Image.PreserveAspectCrop; smooth: true }
    Timer { interval: 900; running: true; onTriggered: root.contentItem.grabToImage(r => { r.saveToFile("/tmp/claude-1000/s/181442338160/scratchpad/lab/bar/layout13.png"); Qt.quit() }) }
}
