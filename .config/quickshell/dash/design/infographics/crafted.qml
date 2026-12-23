import QtQuick

// First pass: the dash's infographics in the crafted style, same layout as current.qml's sheet.
// Steel = frames, rails, ticks. Abyssal crystal light = anything live. Printed ink = labels + data.
// Etched Metamorphous = big readouts on metal.
Window {
    id: root
    width: 1180; height: 640; visible: true; color: "#0c0d12"
    Image { anchors.fill: parent; source: "slab-sheet.png" }
    FontLoader { id: glyph_; source: "Metamorphous-Regular.ttf" }
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property color ink: "#d6cfbd"
    readonly property color inkDim: "#8f8a7c"

    // ---- shared drawing helpers ---------------------------------------------------------
    function steel(c, path, w) {             // a forged steel stroke: dark body, lit upper-left edge
        c.lineCap = "round"
        c.strokeStyle = "#0b0d13"; c.lineWidth = w + 2; path(0, 0); c.stroke()
        c.strokeStyle = "#727c90"; c.lineWidth = w; path(0, 0); c.stroke()
        c.strokeStyle = "rgba(232,238,248,0.85)"; c.lineWidth = Math.max(1, w * 0.3); path(-w * 0.22, -w * 0.22); c.stroke()
    }
    function carve(c, path, w) {             // a channel cut into the stone: dark, shadowed top, lit bottom lip
        c.lineCap = "round"
        c.strokeStyle = "rgba(190,205,235,0.20)"; c.lineWidth = w; path(0.9, 0.9); c.stroke()
        c.strokeStyle = "#05060a"; c.lineWidth = w; path(0, 0); c.stroke()
        c.strokeStyle = "#101522"; c.lineWidth = w - 2.5; path(0.6, 0.6); c.stroke()
    }
    function light(c, path, w, warn) {       // abyssal light in a channel
        const g = warn ? ["rgba(255,120,70,", "#ffb08a", "#fff0e6"] : ["rgba(60,140,255,", "#8fd0ff", "#f2faff"]
        c.lineCap = "round"
        c.strokeStyle = g[0] + "0.10)"; c.lineWidth = w + 12; path(0, 0); c.stroke()
        c.strokeStyle = g[0] + "0.22)"; c.lineWidth = w + 6; path(0, 0); c.stroke()
        c.strokeStyle = g[0] + "0.85)"; c.lineWidth = w; path(0, 0); c.stroke()
        c.strokeStyle = g[1]; c.lineWidth = w * 0.55; path(0, 0); c.stroke()
        c.strokeStyle = g[2]; c.lineWidth = Math.max(1, w * 0.18); path(0, 0); c.stroke()
    }
    function bead(c, x, y, r, lit) {         // a crystal bead in a steel collar
        c.beginPath(); c.arc(x, y, r + 2.2, 0, 7); c.fillStyle = "#0b0d13"; c.fill()
        c.beginPath(); c.arc(x, y, r + 1.4, 0, 7); c.fillStyle = "#8690a4"; c.fill()
        c.beginPath(); c.arc(x - 0.5, y - 0.5, r + 1.0, 3.3, 5.2); c.strokeStyle = "rgba(240,245,255,0.9)"; c.lineWidth = 1; c.stroke()
        const g = c.createRadialGradient(x - r * 0.3, y - r * 0.35, 0, x, y, r)
        if (lit) { g.addColorStop(0, "#ffffff"); g.addColorStop(0.35, "#9fd6ff"); g.addColorStop(1, "#1f4f9c") }
        else { g.addColorStop(0, "#56607a"); g.addColorStop(1, "#10131c") }
        c.beginPath(); c.arc(x, y, r, 0, 7); c.fillStyle = g; c.fill()
    }
    function rivet(c, x, y, r) {
        c.beginPath(); c.arc(x, y, r + 0.8, 0, 7); c.fillStyle = "#0b0d13"; c.fill()
        const g = c.createRadialGradient(x - r * 0.4, y - r * 0.4, 0, x, y, r)
        g.addColorStop(0, "#f0f4fb"); g.addColorStop(0.5, "#8690a4"); g.addColorStop(1, "#343a48")
        c.beginPath(); c.arc(x, y, r, 0, 7); c.fillStyle = g; c.fill()
    }
    function notch(c, x0, y0, x1, y1, lit) { // an engraved tick
        c.lineCap = "butt"
        c.strokeStyle = "rgba(210,222,245,0.28)"; c.lineWidth = 1.2; c.beginPath(); c.moveTo(x0 + 0.8, y0 + 0.8); c.lineTo(x1 + 0.8, y1 + 0.8); c.stroke()
        c.strokeStyle = lit ? "#dfe6f2" : "#05060a"; c.lineWidth = lit ? 1.6 : 1.4; c.beginPath(); c.moveTo(x0, y0); c.lineTo(x1, y1); c.stroke()
    }

    function stonePip(c, x, y, ang, len, wid, lit, seed) {   // a rough-cut stone set in the panel, as on the timepiece
        let sd = seed * 9301 + 49297
        const rnd = () => { sd = (sd * 1103515245 + 12345) & 0x7fffffff; return sd / 0x7fffffff }
        const n = 7, L = [], Rr = []
        for (let i = 0; i <= n; i++) { const t = i / n, w = wid / 2 * Math.pow(Math.sin(Math.PI * t), 0.7)
            L.push([t * len, -w * (0.75 + 0.5 * rnd())]); Rr.push([t * len, w * (0.75 + 0.5 * rnd())]) }
        const path = () => { c.beginPath(); L.forEach((p, i) => i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1])); for (let i = n; i >= 0; i--) c.lineTo(Rr[i][0], Rr[i][1]); c.closePath() }
        c.save(); c.translate(x, y); c.rotate(ang); c.lineJoin = "round"
        if (lit) { for (const [w, a] of [[7, 0.07], [4, 0.14], [2, 0.22]]) { c.strokeStyle = "rgba(120,180,255," + a + ")"; c.lineWidth = w; path(); c.stroke() } }
        c.save(); c.translate(0.7, 0.7); c.fillStyle = "rgba(200,214,240,0.22)"; path(); c.fill(); c.restore()      // lit lip of the setting
        c.fillStyle = "#04050a"; c.strokeStyle = "#04050a"; c.lineWidth = 1; path(); c.fill(); c.stroke()
        const g = c.createLinearGradient(0, -wid / 2, len, wid / 2)
        if (lit) { g.addColorStop(0, "#ffffff"); g.addColorStop(0.45 + 0.2 * rnd(), "#cfe6ff"); g.addColorStop(1, "#7fb6ff") }
        else { g.addColorStop(0, "#232a3a"); g.addColorStop(1, "#0c0f17") }
        c.fillStyle = g; path(); c.fill()
        if (lit) { c.save(); path(); c.clip(); c.strokeStyle = "rgba(60,120,240,0.55)"; c.lineWidth = 0.7                // veins of deeper light
            for (let k = 0; k < 2; k++) { c.beginPath(); c.moveTo(len * rnd(), -wid); c.lineTo(len * rnd(), wid); c.stroke() } c.restore() }
        c.restore()
    }

    component Printed: Text { color: root.ink; opacity: 0.9; font { family: root.mono; pixelSize: 13 } }
    component Etched: Item {                 // glows white; abyssal blue when active
        id: et
        property string t: ""
        property int px: 28
        property bool active: false
        readonly property color core: active ? "#a9daff" : "#f6f9ff"
        readonly property color halo: active ? "#3f8cff" : "#dfe9ff"
        Repeater { model: 12
            Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: Math.cos(index * Math.PI / 6) * 2.6; anchors.verticalCenterOffset: Math.sin(index * Math.PI / 6) * 2.6
                text: et.t; color: et.halo; opacity: et.active ? 0.12 : 0.07; font { family: glyph_.name; pixelSize: et.px } } }
        Repeater { model: 8
            Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: Math.cos(index * Math.PI / 4) * 1.3; anchors.verticalCenterOffset: Math.sin(index * Math.PI / 4) * 1.3
                text: et.t; color: et.halo; opacity: et.active ? 0.20 : 0.13; font { family: glyph_.name; pixelSize: et.px } } }
        Text { anchors.centerIn: parent; text: et.t; color: et.core; style: Text.Outline; styleColor: Qt.rgba(0.02, 0.03, 0.05, 0.55); font { family: glyph_.name; pixelSize: et.px } }
    }

    // symbol crystal (smooth, chosen): round polished abyss crystal, icon
    // suspended at the centre. glow 0..1 drives every layer, so it can kindle.
    component SymbolCrystal: Item {
        id: sc
        property string glyph; property real glow: 0; property real d: 34; property int seed: 4
        property string fam: "JetBrainsMono Nerd Font"; property real frac: 0.5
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
        TextMetrics { id: tm; text: sc.glyph; font.family: sc.fam; font.pixelSize: Math.round(sc.d * sc.frac) }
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

    // Metamorphous is proportional (digit advances 0.50-0.75 em), so numbers are set one glyph per
    // fixed cell: a value never changes width as its digits change. The old-style rise and fall stays.
    component EtchedNum: Row {
        id: en
        property string t: ""
        property int px: 28
        property bool active: false
        Repeater { model: en.t.split("")
            Etched { width: Math.round(en.px * (modelData === ":" ? 0.34 : 0.70)); height: Math.round(en.px * 1.25); t: modelData; px: en.px; active: en.active } }
    }

    // ---- dial: a line etched in the stone that fills with glow (like the pips), engraved ticks,
    //      the readout in a tab crystal at the centre, a small matching crystal as the knob
    function etch(c, path, w) {              // a fine line cut into the stone
        c.lineCap = "round"
        c.strokeStyle = "rgba(200,214,240,0.24)"; c.lineWidth = w; path(0.8, 0.8); c.stroke()
        c.strokeStyle = "#05060a"; c.lineWidth = w; path(0, 0); c.stroke()
    }
    function glowLine(c, path, w, active) {  // the glow that fills it: white, abyssal blue when active
        const h = active ? "rgba(60,140,255," : "rgba(214,228,255,", core = active ? "#a9daff" : "#f4f8ff"
        c.lineCap = "round"
        c.strokeStyle = h + (active ? "0.14)" : "0.08)"); c.lineWidth = w + 9; path(0, 0); c.stroke()
        c.strokeStyle = h + (active ? "0.30)" : "0.18)"); c.lineWidth = w + 4; path(0, 0); c.stroke()
        c.strokeStyle = core; c.lineWidth = w; path(0, 0); c.stroke()
    }
    component CDial: Item {
        id: dl
        property real value: 0.5
        property int ticks: 0
        property bool knob: false
        property bool dimmed: false
        property bool active: false
        property string center: Math.round(value * 100) + ""
        property string buttonIcon: ""       // set = the centre is a button crystal (mute / unmute)
        property bool on: true               // the button's state: the crystal glows when on
        property string label: ""
        property string sub: ""
        readonly property bool big: width >= 140
        readonly property real rr: width * (ticks ? 0.345 : 0.41)
        readonly property real a0: Math.PI * 0.75
        readonly property real sw: Math.PI * 1.5
        Canvas {
            anchors.fill: parent
            onPaint: {
                const c = getContext("2d"), cx = width / 2, cy = height / 2, R = dl.rr
                const arc = (a, b) => (dx, dy) => { c.beginPath(); c.arc(cx + dx, cy + dy, R, a, b) }
                root.etch(c, arc(dl.a0, dl.a0 + dl.sw), 3.2)
                if (dl.value > 0.005 && !dl.dimmed) root.glowLine(c, arc(dl.a0, dl.a0 + dl.sw * dl.value), 1.8, dl.active)
                for (let i = 0; i < dl.ticks; i++) {
                    const t = i / (dl.ticks - 1), a = dl.a0 + dl.sw * t, major = i % 5 === 0
                    const r0 = R + 7, r1 = r0 + (major ? width * 0.058 : width * 0.034)
                    root.stonePip(c, cx + Math.cos(a) * r0, cy + Math.sin(a) * r0, a, r1 - r0 + 1.5, major ? 4.2 : 3.0, t <= dl.value + 0.001 && !dl.dimmed, i + 3)
                }
            }
        }
        SymbolCrystal { visible: dl.buttonIcon !== ""; d: Math.round(dl.width * (dl.big ? 0.38 : 0.50))
            x: (dl.width - d) / 2; y: (dl.height - d) / 2
            glyph: dl.buttonIcon; frac: 0.46; glow: dl.on ? 1 : 0; seed: 5 }
        Printed { visible: dl.big && dl.buttonIcon !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.745
            text: dl.center; font.letterSpacing: 2.5; font.pixelSize: 13; color: dl.dimmed ? root.inkDim : root.ink }
        EtchedNum { visible: dl.big && dl.buttonIcon === ""; anchors.horizontalCenter: parent.horizontalCenter
            px: Math.round(dl.width * (dl.buttonIcon !== "" ? 0.15 : 0.25)); y: dl.height * (dl.buttonIcon !== "" ? 0.775 : 0.50) - px * 0.62   // button dials: value in the ring's opening
            t: dl.center; active: dl.active; opacity: dl.dimmed ? 0.45 : 1 }
        SymbolCrystal { visible: dl.knob; d: Math.round(dl.width * 0.105); glyph: ""; glow: 1; seed: 9
            x: dl.width / 2 + Math.cos(dl.a0 + dl.sw * dl.value) * dl.rr - d / 2; y: dl.height / 2 + Math.sin(dl.a0 + dl.sw * dl.value) * dl.rr - d / 2 }
        Printed { id: lab; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * (dl.big ? 0.93 : 0.84); text: dl.label; font.letterSpacing: 2.5; font.pixelSize: dl.big ? 13 : 12; font.capitalization: Font.AllUppercase; color: dl.dimmed ? root.inkDim : root.ink }
        Printed { visible: dl.sub !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.745; text: dl.sub; font.letterSpacing: 2.5; font.pixelSize: 13; color: root.ink }
    }

    // ---- slider: the same etched line of glow, a tab crystal as the knob, rivets at the stops
    component CSlider: Item {
        id: sl
        width: 410; height: 30
        property real value: 0.5
        property bool dimmed: false
        property bool active: false
        property int stops: 0
        Canvas { anchors.fill: parent
            onPaint: { const c = getContext("2d"), y = 16, x0 = 12, x1 = width - 12
                const line = (a, b) => (dx, dy) => { c.beginPath(); c.moveTo(a + dx, y + dy); c.lineTo(b + dx, y + dy) }
                root.etch(c, line(x0, x1), 3.2)
                if (!sl.dimmed) root.glowLine(c, line(x0, x0 + (x1 - x0) * sl.value), 1.8, sl.active)
                for (let i = 0; i < sl.stops; i++) root.rivet(c, x0 + (x1 - x0) * i / (sl.stops - 1), y - 10, 2.2) } }
        SymbolCrystal { d: 20; glyph: ""; glow: sl.dimmed ? 0 : 1; seed: 3; x: 12 + (sl.width - 24) * sl.value - 10; y: 6; opacity: sl.dimmed ? 0.7 : 1 }
    }

    // ---- gauge: printed label | carved trough with light, steel rule above | printed value
    component CGauge: Item {
        id: gg
        width: 560; height: 44
        property real value: 0.4
        property string label: ""
        property string sub: ""
        property string valueText: Math.round(value * 100) + "%"
        property bool warn: false
        property bool dimmed: false
        Printed { x: 0; y: 2; text: gg.label; font.letterSpacing: 2.5; font.capitalization: Font.AllUppercase; color: gg.dimmed ? root.inkDim : root.ink }
        Printed { x: 0; y: 22; text: gg.sub; font.italic: true; color: root.inkDim; font.pixelSize: 12 }
        Canvas {
            x: 160; y: 0; width: 330; height: 44
            onPaint: {
                const c = getContext("2d"), y = 26, x0 = 8, x1 = width - 8
                const line = (a, b) => (dx, dy) => { c.beginPath(); c.moveTo(a + dx, y + dy); c.lineTo(b + dx, y + dy) }
                root.carve(c, line(x0, x1), 11)
                if (gg.value > 0.005 && !gg.dimmed) root.light(c, line(x0, x0 + (x1 - x0) * gg.value), 5, gg.warn)
                // the rule: a thin steel bar with engraved ticks, lit to the value
                root.steel(c, (dx, dy) => { c.beginPath(); c.moveTo(x0 + dx, 12 + dy); c.lineTo(x1 + dx, 12 + dy) }, 1.4)
                for (let i = 0; i <= 20; i++) {
                    const x = x0 + (x1 - x0) * i / 20, major = i % 5 === 0
                    root.notch(c, x, 12 - (major ? 7 : 4), x, 12 - 1, i / 20 <= gg.value + 0.001 && !gg.dimmed)
                }
                root.rivet(c, x0 - 3, y, 2.2); root.rivet(c, x1 + 3, y, 2.2)
            }
        }
        Printed { x: 506; y: 14; width: 54; horizontalAlignment: Text.AlignRight; text: gg.valueText; font.pixelSize: 15; font.weight: Font.Medium
            color: gg.dimmed ? root.inkDim : (gg.warn ? "#d07a6e" : root.ink) }
    }

    // ================= the sheet =================
    Printed { x: 20; y: 12; color: root.inkDim; text: "DIAL — etched line of glow, stone pips; a crystal only where it is a button" }
    CDial { x: 20; y: 36; width: 180; height: 180; value: 0.62; ticks: 31; knob: true; active: true; label: "Speakers"; center: "62"; buttonIcon: "\uf028"; on: true }
    CDial { x: 230; y: 78; width: 96; height: 96; value: 0.4; buttonIcon: "\uf130"; on: true; label: "40" }
    CDial { x: 360; y: 36; width: 180; height: 180; value: 0.78; ticks: 25; sub: "5 GHz"; label: "Signal"; center: "78" }
    CDial { x: 570; y: 78; width: 96; height: 96; value: 0.3; dimmed: true; buttonIcon: "\uf131"; on: false; label: "muted" }

    Printed { x: 720; y: 12; color: root.inkDim; text: "CLOCK · MOON · SIGNAL" }
    Canvas { x: 720; y: 40; width: 120; height: 120
        onPaint: { const c = getContext("2d"), cx = 60, cy = 60, R = 52
            c.beginPath(); c.arc(cx, cy, R + 2, 0, 7); c.fillStyle = "#06070b"; c.fill()
            const g = c.createRadialGradient(cx - 14, cy - 18, 0, cx, cy, R); g.addColorStop(0, "#232838"); g.addColorStop(1, "#0d0f16")
            c.beginPath(); c.arc(cx, cy, R - 3, 0, 7); c.fillStyle = g; c.fill()
            root.steel(c, (dx, dy) => { c.beginPath(); c.arc(cx + dx, cy + dy, R - 1, 0, 7) }, 4.5)
            for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6, q = i % 3 === 0
                root.notch(c, cx + Math.cos(a) * (R - 8), cy + Math.sin(a) * (R - 8), cx + Math.cos(a) * (R - (q ? 18 : 13)), cy + Math.sin(a) * (R - (q ? 18 : 13)), true) }
            for (let k = 0; k < 4; k++) { const a = Math.PI / 4 + k * Math.PI / 2; root.rivet(c, cx + Math.cos(a) * (R - 1), cy + Math.sin(a) * (R - 1), 1.8) }
            const hand = (ang, len, w) => root.steel(c, (dx, dy) => { c.beginPath(); c.moveTo(cx + dx, cy + dy); c.lineTo(cx + Math.cos(ang) * len + dx, cy + Math.sin(ang) * len + dy) }, w)
            hand((13.7 / 12) * 2 * Math.PI - Math.PI / 2, 24, 3.4); hand((42 / 60) * 2 * Math.PI - Math.PI / 2, 37, 2.4)
            const sa = (17 / 60) * 2 * Math.PI - Math.PI / 2
            root.light(c, (dx, dy) => { c.beginPath(); c.moveTo(cx - Math.cos(sa) * 7, cy - Math.sin(sa) * 7); c.lineTo(cx + Math.cos(sa) * 41, cy + Math.sin(sa) * 41) }, 1.3, false)
            root.rivet(c, cx, cy, 3.2) } }
    Canvas { x: 870; y: 50; width: 160; height: 90
        function moon(c, cx, cy, r, phase) {
            c.beginPath(); c.arc(cx, cy, r + 2.4, 0, 7); c.fillStyle = "#06070b"; c.fill()
            c.beginPath(); c.arc(cx, cy, r + 1.4, 0, 7); c.fillStyle = "#7a8498"; c.fill()
            c.beginPath(); c.arc(cx, cy, r, 0, 7); c.fillStyle = "#10141f"; c.fill()
            const k = Math.cos(phase * 2 * Math.PI), wax = phase < 0.5
            const g = c.createRadialGradient(cx - r * 0.3, cy - r * 0.35, 0, cx, cy, r * 1.1); g.addColorStop(0, "#ffffff"); g.addColorStop(0.6, "#d5dcea"); g.addColorStop(1, "#8791a6")
            c.save(); c.beginPath(); c.arc(cx, cy, r, 0, 7); c.clip()
            c.beginPath(); c.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, !wax)
            c.save(); c.translate(cx, cy); c.scale(Math.abs(k), 1); c.arc(0, 0, r, Math.PI / 2, -Math.PI / 2, wax ? k > 0 : k < 0); c.restore()
            c.fillStyle = g; c.fill(); c.restore()
        }
        onPaint: { const c = getContext("2d"); moon(c, 45, 45, 33, 0.42); moon(c, 125, 45, 21, 0.08) } }
    Canvas { x: 1046; y: 62; width: 120; height: 40
        onPaint: { const c = getContext("2d")
            const bars = (x, s) => { for (let i = 0; i < 4; i++) { const h = 6 + i * 5, bx = x + i * 7, lit = s > i * 25
                c.fillStyle = "#05060a"; c.fillRect(bx - 1, 30 - h - 1, 6, h + 2)
                if (lit) { c.fillStyle = "rgba(60,140,255,0.25)"; c.fillRect(bx - 2.5, 30 - h - 2.5, 9, h + 5); c.fillStyle = "#8fd0ff"; c.fillRect(bx, 30 - h, 4, h); c.fillStyle = "#f2faff"; c.fillRect(bx + 1.2, 30 - h + 1, 1.2, h - 2) }
                else { c.fillStyle = "#1a2030"; c.fillRect(bx, 30 - h, 4, h) } } }
            bars(4, 85); bars(44, 45); bars(84, 20) } }

    Row { x: 720; y: 168; spacing: 26
        Repeater { model: ["11", "44", "78", "100", "13:42", "21:11"]
            Item { width: en2.width; height: 40
                Rectangle { anchors.fill: en2; color: "transparent"; border.color: Qt.rgba(1, 1, 1, 0.10); border.width: 1 }
                EtchedNum { id: en2; t: modelData; px: 26 } } } }
    Printed { x: 20; y: 236; color: root.inkDim; text: "GAUGE — trough of light under an engraved steel rule" }
    Column { x: 20; y: 258; spacing: 12
        CGauge { value: 0.37; label: "CPU"; sub: "58°C · 16 threads" }
        CGauge { value: 0.64; label: "Memory"; sub: "9.8 / 15.4 GB" }
        CGauge { value: 0.0; label: "dGPU"; sub: "asleep"; valueText: "zZ"; dimmed: true }
        CGauge { value: 0.12; label: "Battery"; sub: "discharging"; warn: true }
    }

    Printed { x: 640; y: 236; color: root.inkDim; text: "SUN ARC — gold sun by day, silver moon by night" }
    component Arc: Canvas {
        property real t: 0.5                 // 0..1 across the day, <0 or >1 = night
        width: 500; height: 90
        onPaint: { const c = getContext("2d"), x0 = 12, x1 = width - 12, by = height - 12, rx = (x1 - x0) / 2, ry = height - 24, cx = (x0 + x1) / 2
            const day = t >= 0 && t <= 1
            const arc = (a, b) => (dx, dy) => { c.beginPath(); for (let i = 0; i <= 40; i++) { const u = a + (b - a) * i / 40, ang = Math.PI * (1 - u)
                const x = cx + Math.cos(ang) * rx + dx, y = by - Math.sin(ang) * ry + dy; i ? c.lineTo(x, y) : c.moveTo(x, y) } }
            root.carve(c, arc(0, 1), 5)
            if (day) { c.lineCap = "round"; c.strokeStyle = "rgba(222,195,139,0.30)"; c.lineWidth = 7; arc(0, t)(0, 0); c.stroke(); c.strokeStyle = "#dec38b"; c.lineWidth = 2.2; arc(0, t)(0, 0); c.stroke() }
            // horizon: a printed rule
            c.strokeStyle = "rgba(214,207,189,0.55)"; c.lineWidth = 1.4; c.beginPath(); c.moveTo(0, by + 4); c.lineTo(width, by + 4); c.stroke()
            c.lineWidth = 0.7; c.beginPath(); c.moveTo(0, by + 7.5); c.lineTo(width, by + 7.5); c.stroke()
            root.rivet(c, x0, by, 2.4); root.rivet(c, x1, by, 2.4)
            const u = day ? t : 1, ang = Math.PI * (1 - u), sx = cx + Math.cos(ang) * rx, sy = by - Math.sin(ang) * ry
            if (day) { const g = c.createRadialGradient(sx, sy, 0, sx, sy, 22); g.addColorStop(0, "rgba(255,220,150,0.55)"); g.addColorStop(1, "rgba(255,200,120,0)")
                c.fillStyle = g; c.fillRect(sx - 24, sy - 24, 48, 48)
                c.beginPath(); c.arc(sx, sy, 8.6, 0, 7); c.fillStyle = "#1a1408"; c.fill()
                const s = c.createRadialGradient(sx - 2.5, sy - 3, 0, sx, sy, 7.6); s.addColorStop(0, "#fff6da"); s.addColorStop(0.5, "#e8c987"); s.addColorStop(1, "#8a6a2c")
                c.beginPath(); c.arc(sx, sy, 7.6, 0, 7); c.fillStyle = s; c.fill() }
            else { c.beginPath(); c.arc(sx, sy, 7.6, 0, 7); c.fillStyle = "#06070b"; c.fill()
                const s = c.createRadialGradient(sx - 2, sy - 3, 0, sx, sy, 6.6); s.addColorStop(0, "#ffffff"); s.addColorStop(0.6, "#cdd5e4"); s.addColorStop(1, "#6d778c")
                c.beginPath(); c.arc(sx, sy, 6.6, 0, 7); c.fillStyle = s; c.fill()
                c.beginPath(); c.arc(sx + 3.2, sy - 1.5, 5.6, 0, 7); c.fillStyle = "#0d1019"; c.fill() } } }
    Arc { x: 640; y: 262; t: (13 * 60 + 42 - 461) / (988 - 461) }
    Arc { x: 640; y: 372; t: 1.4 }

    Printed { x: 20; y: 490; color: root.inkDim; text: "SLIDERS — the same etched line, crystal knob (top one active)" }
    CSlider { x: 14; y: 512; value: 0.55; active: true }
    CSlider { x: 14; y: 548; value: 0.3; dimmed: true }
    CSlider { x: 14; y: 590; value: 2 / 3; stops: 4 }

    Printed { x: 640; y: 490; color: root.inkDim; text: "SPARKLINE — a vein of light in a carved channel" }
    Canvas { x: 640; y: 514; width: 500; height: 70
        onPaint: { const c = getContext("2d")
            c.fillStyle = "rgba(190,205,235,0.14)"; c.fillRect(1, 1, width, height); c.fillStyle = "#06070b"; c.fillRect(0, 0, width - 1, height - 1); c.fillStyle = "#0c1019"; c.fillRect(2, 3, width - 5, height - 6)
            const rx = [], tx = []; let a = 0.2, b = 0.1
            for (let i = 0; i < 90; i++) { a = Math.max(0.02, Math.min(1, a + (Math.sin(i * 0.7) * 0.12) + (i % 17 === 0 ? 0.5 : -0.03))); b = Math.max(0.01, Math.min(0.5, b + Math.cos(i * 0.9) * 0.05)); rx.push(a); tx.push(b) }
            const P = arr => (dx, dy) => { c.beginPath(); arr.forEach((v, i) => { const x = 6 + i * (width - 12) / 89 + dx, y = height - 8 - v * (height - 18) + dy; i ? c.lineTo(x, y) : c.moveTo(x, y) }) }
            c.lineJoin = "round"
            P(rx)(0, 0); c.lineTo(width - 6, height - 5); c.lineTo(6, height - 5); c.closePath(); const g = c.createLinearGradient(0, 0, 0, height); g.addColorStop(0, "rgba(70,150,255,0.30)"); g.addColorStop(1, "rgba(70,150,255,0.02)"); c.fillStyle = g; c.fill()
            c.strokeStyle = "rgba(160,172,196,0.55)"; c.lineWidth = 1.1; P(tx)(0, 0); c.stroke()
            root.light(c, P(rx), 1.6, false) } }

    Timer { interval: 1500; running: true; onTriggered: root.contentItem.grabToImage(r => { r.saveToFile("/tmp/claude-1000/s/181442338160/scratchpad/lab/info/crafted.png"); Qt.quit() }) }
}
