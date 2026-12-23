// Shared drawing helpers of the crafted theme (design/infographics/crafted.qml). Each takes a Canvas 2D context.
.pragma library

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
