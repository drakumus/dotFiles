// Shared drawing helpers of the crafted theme (design/infographics/crafted.qml). Each takes a Canvas 2D context.
.pragma library

// The day theme. Everything painted here and in the components is written for the night: silver, under the crystals'
// cold blue light. By day three things happen to a colour, by what it is:
//   metal and stone, which only lean blue      lc()  -> warm, (r, g, b) -> (b, 0.6 g + 0.4 b, r)
//   magic light, which is strongly blue        lc()  -> white, about as strong as the blue looked (white for now: it may become lightning)
//   a gem's own body                           gem() -> garnet, the red of Ornstein's plume
// lc() tells light from metal by itself: very bright blue-whites and saturated blues are light, dark tones never are.
// Theme sets `day`; the shaders, whose lc() is only ever given light, have the white mapping (their `day` uniform).
var day = false
function warm(r, g, b) {                 // 0..255 in and out
    if (b <= r) return [r, g, b]
    let w = 0
    if (b >= 250) w = 1
    else if (b >= 80) { w = Math.max(0, Math.min(1, ((b - r) / b - 0.22) / 0.18)); w = w * w * (3 - 2 * w) }
    const L = 0.5 * b + 0.5 * (0.30 * r + 0.59 * g + 0.11 * b), m = [b, 0.6 * g + 0.4 * b, r]
    return [L, 0.98 * L, 0.945 * L].map((v, i) => w * v + (1 - w) * m[i])
}
function garnet(r, g, b) {
    if (b <= r) return [r, g, b]
    const k = 0.42 + 0.53 * Math.pow(r / 255, 1.5)          // the brighter it burns, the whiter
    return [0.95 * b, r * k, 0.72 * r * k]          // the plume's: a warm red, never rose
}
function turn(s, f) {
    if (!day || s === undefined || s === null) return s
    if (typeof s === "object") {                              // a color; a gradient passes through
        if (s.b === undefined || s.b <= s.r) return s
        const q = f(s.r * 255, s.g * 255, s.b * 255); return Qt.rgba(q[0] / 255, q[1] / 255, q[2] / 255, s.a) }
    let m = /^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(s), c = null, tail = ""
    if (m) c = [1, 2, 3].map(i => parseInt(m[i], 16))
    else if ((m = /^rgba\(([\d.]+),\s*([\d.]+),\s*([\d.]+)(.*)$/.exec(s))) { c = [1, 2, 3].map(i => parseFloat(m[i])); tail = m[4] }
    if (!c || c[2] <= c[0]) return s
    const w = f(c[0], c[1], c[2]).map(Math.round)
    if (s[0] === "#") return "#" + w.map(v => v.toString(16).padStart(2, "0")).join("")        // as it came: QML colour properties read hex, not rgb()
    return "rgba(" + w.join(",") + tail
}
function lc(s) { return turn(s, warm) }
function gem(s) { return turn(s, garnet) }

function steel(c, path, w) {             // a forged steel stroke: dark body, lit upper-left edge
    c.lineCap = "round"
    c.strokeStyle = lc("#0b0d13"); c.lineWidth = w + 2; path(0, 0); c.stroke()
    c.strokeStyle = lc("#727c90"); c.lineWidth = w; path(0, 0); c.stroke()
    c.strokeStyle = lc("rgba(232,238,248,0.85)"); c.lineWidth = Math.max(1, w * 0.3); path(-w * 0.22, -w * 0.22); c.stroke()
}

function carve(c, path, w) {             // a channel cut into the stone: dark, shadowed top, lit bottom lip
    c.lineCap = "round"
    c.strokeStyle = lc("rgba(190,205,235,0.20)"); c.lineWidth = w; path(0.9, 0.9); c.stroke()
    c.strokeStyle = lc("#05060a"); c.lineWidth = w; path(0, 0); c.stroke()
    c.strokeStyle = lc("#101522"); c.lineWidth = w - 2.5; path(0.6, 0.6); c.stroke()
}

function light(c, path, w, warn) {       // abyssal light in a channel
    const g = warn ? ["rgba(255,120,70,", "#ffb08a", "#fff0e6"] : ["rgba(60,140,255,", "#8fd0ff", "#f2faff"]
    c.lineCap = "round"
    c.strokeStyle = lc(g[0] + "0.10)"); c.lineWidth = w + 12; path(0, 0); c.stroke()
    c.strokeStyle = lc(g[0] + "0.22)"); c.lineWidth = w + 6; path(0, 0); c.stroke()
    c.strokeStyle = lc(g[0] + "0.85)"); c.lineWidth = w; path(0, 0); c.stroke()
    c.strokeStyle = lc(g[1]); c.lineWidth = w * 0.55; path(0, 0); c.stroke()
    c.strokeStyle = lc(g[2]); c.lineWidth = Math.max(1, w * 0.18); path(0, 0); c.stroke()
}

function rivet(c, x, y, r) {
    c.beginPath(); c.arc(x, y, r + 0.8, 0, 7); c.fillStyle = lc("#0b0d13"); c.fill()
    const g = c.createRadialGradient(x - r * 0.4, y - r * 0.4, 0, x, y, r)
    g.addColorStop(0, lc("#f0f4fb")); g.addColorStop(0.5, lc("#8690a4")); g.addColorStop(1, lc("#343a48"))
    c.beginPath(); c.arc(x, y, r, 0, 7); c.fillStyle = g; c.fill()
}

function notch(c, x0, y0, x1, y1, lit) { // an engraved tick
    c.lineCap = "butt"
    c.strokeStyle = lc("rgba(210,222,245,0.28)"); c.lineWidth = 1.2; c.beginPath(); c.moveTo(x0 + 0.8, y0 + 0.8); c.lineTo(x1 + 0.8, y1 + 0.8); c.stroke()
    c.strokeStyle = lc(lit ? "#dfe6f2" : "#05060a"); c.lineWidth = lit ? 1.6 : 1.4; c.beginPath(); c.moveTo(x0, y0); c.lineTo(x1, y1); c.stroke()
}

function stonePip(c, x, y, ang, len, wid, lit, seed) {   // a rough-cut stone set in the panel, as on the timepiece
    let sd = seed * 9301 + 49297
    const rnd = () => { sd = (sd * 1103515245 + 12345) & 0x7fffffff; return sd / 0x7fffffff }
    const n = 7, L = [], Rr = []
    for (let i = 0; i <= n; i++) { const t = i / n, w = wid / 2 * Math.pow(Math.sin(Math.PI * t), 0.7)
        L.push([t * len, -w * (0.75 + 0.5 * rnd())]); Rr.push([t * len, w * (0.75 + 0.5 * rnd())]) }
    const path = () => { c.beginPath(); L.forEach((p, i) => i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1])); for (let i = n; i >= 0; i--) c.lineTo(Rr[i][0], Rr[i][1]); c.closePath() }
    c.save(); c.translate(x, y); c.rotate(ang); c.lineJoin = "round"
    if (lit) { for (const [w, a] of [[7, 0.07], [4, 0.14], [2, 0.22]]) { c.strokeStyle = lc("rgba(120,180,255," + a + ")"); c.lineWidth = w; path(); c.stroke() } }
    c.save(); c.translate(0.7, 0.7); c.fillStyle = lc("rgba(200,214,240,0.22)"); path(); c.fill(); c.restore()      // lit lip of the setting
    c.fillStyle = lc("#04050a"); c.strokeStyle = lc("#04050a"); c.lineWidth = 1; path(); c.fill(); c.stroke()
    const g = c.createLinearGradient(0, -wid / 2, len, wid / 2)
    if (lit) { g.addColorStop(0, lc("#ffffff")); g.addColorStop(0.45 + 0.2 * rnd(), lc("#cfe6ff")); g.addColorStop(1, lc("#7fb6ff")) }
    else { g.addColorStop(0, gem(day ? "#2c3a60" : "#232a3a")); g.addColorStop(1, gem(day ? "#0c1220" : "#0c0f17")) }
    c.fillStyle = g; path(); c.fill()
    if (lit) { c.save(); path(); c.clip(); c.strokeStyle = gem("rgba(60,120,240,0.55)"); c.lineWidth = 0.7                // veins of deeper light
        for (let k = 0; k < 2; k++) { c.beginPath(); c.moveTo(len * rnd(), -wid); c.lineTo(len * rnd(), wid); c.stroke() } c.restore() }
    c.restore()
}

function etch(c, path, w) {              // a fine line cut into the stone
    c.lineCap = "round"
    c.strokeStyle = lc("rgba(200,214,240,0.24)"); c.lineWidth = w; path(0.8, 0.8); c.stroke()
    c.strokeStyle = lc("#05060a"); c.lineWidth = w; path(0, 0); c.stroke()
}

function glowLine(c, path, w, active) {  // the glow that fills it: white, abyssal blue when active
    const h = active ? "rgba(60,140,255," : "rgba(214,228,255,", core = active ? "#a9daff" : "#f4f8ff"
    c.lineCap = "round"
    c.strokeStyle = lc(h + (active ? "0.14)" : "0.08)")); c.lineWidth = w + 9; path(0, 0); c.stroke()
    c.strokeStyle = lc(h + (active ? "0.30)" : "0.18)")); c.lineWidth = w + 4; path(0, 0); c.stroke()
    c.strokeStyle = lc(core); c.lineWidth = w; path(0, 0); c.stroke()
}

function phi(c, cx, cy, R) {             // the path of the golden-ratio rune: a ring struck through by a stave that
    c.beginPath()                        // overshoots it by the golden ratio. The caller strokes it.
    c.ellipse(cx - R, cy - R * 0.9, R * 2, R * 1.8)
    c.moveTo(cx, cy - R * 1.618034); c.lineTo(cx, cy + R * 1.618034)
}
