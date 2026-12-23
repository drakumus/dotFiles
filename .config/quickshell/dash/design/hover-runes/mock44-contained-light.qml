import QtQuick
import QtQuick.Layouts
Window {
    id: root
    width: 520; height: 620; visible: true
    Rectangle { anchors.fill: parent; color: "#101118" }
    readonly property string here: "file:///tmp/claude-1000/s/181442338160/scratchpad/lab/crystal2/"
    readonly property string og: "file:///tmp/claude-1000/s/181442338160/scratchpad/lab/crystal2/"
    readonly property string font: "JetBrainsMono Nerd Font"
    property real t: 1                 // animation clock for the frame capture
    // printed inks: the existing Theme text tokens, as paint
    readonly property var ink: ({
        textMain: "#d6cfbd", textBright: "#ebe5d6", textDim: "#8f8a7e",
        accentText: "#8eaee6", criticalText: "#d07a6e", title: "#d6cfbd"
    })
    // light level for an item inside a 470x540 panel, same model as the slab
    function lightAt(item) {
        const p = item.mapToItem(null, item.width / 2, item.height / 2)
        const x = (p.x - 25) % 500, y = p.y - 30
        const d = Math.hypot(x - 470 * 0.18, y + 540 * 0.15)
        return 1 / (1 + (d / (540 * 0.9)) ** 2)
    }
    function brassStops() { return ["#0b0805", "#5e4219", "#a9813d", "#dcbc78", "#fff0c8"] }
    function metalStops(metal) {   // keyline, deep, body, light, crest
        return metal === "gold" ? ["#0b0905", "#6b4f1f", "#b8924c", "#e9cf8f", "#fff4d2"]
                                : ["#07080b", "#4c525e", "#9aa2b0", "#d9dee6", "#ffffff"]
    }

    // forged rim: double rail (outer bead, dark groove, inner band), cast
    // shadow, glints + tarnish along its length, corner caps, rivets, a torn end
    component MetalRim: Canvas {
        id: cv
        property string metal: "gold"; property real r: 7; property real inset: 4
        property bool broken: false; property bool ornate: true; property real rimW: 3
        property int seed: 3
        property real light: 1     // small pieces: their light level from where they sit in the panel
        onLightChanged: requestPaint()
        property string style: "simple"   // simple | band (engraved band between two rails, brass corner rivets)
        onPaint: {
            const c = getContext("2d"); c.reset()
            const m = root.metalStops(metal), w = width, h = height, i = inset
            const b = root.brassStops()        // brass: rivets + hubs in both day and night
            let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647
            function rr(o) {          // rounded-rect path at offset o from the inset line
                const a = i + o, rad = Math.max(r - o, 1)
                c.beginPath()
                if (broken) {     // from the torn bottom end, round the top, down to the torn right end
                    c.moveTo(w - 62, h - a); c.lineTo(a + rad, h - a); c.arcTo(a, h - a, a, h - a - rad, rad)
                    c.lineTo(a, a + rad); c.arcTo(a, a, a + rad, a, rad); c.lineTo(w - a - rad, a); c.arcTo(w - a, a, w - a, a + rad, rad)
                    c.lineTo(w - a, h - 60)
                } else {
                    c.moveTo(w - a - rad, a); c.lineTo(a + rad, a)
                    c.arcTo(a, a, a, a + rad, rad); c.lineTo(a, h - a - rad); c.arcTo(a, h - a, a + rad, h - a, rad)
                    c.lineTo(w - a - rad, h - a); c.arcTo(w - a, h - a, w - a, h - a - rad, rad)
                    c.lineTo(w - a, a + rad); c.arcTo(w - a, a, w - a - rad, a, rad)
                }
            }
            // metal colour that wanders along the diagonal: tarnish patches
            function metalGrad(a, b) {
                const g = c.createLinearGradient(0, 0, w, h)
                g.addColorStop(0, a)
                for (let k = 1; k < 6; k++) g.addColorStop(k / 6 + (rnd() - 0.5) * 0.08, rnd() < 0.35 ? m[1] : (k < 3 ? a : b))
                g.addColorStop(1, b); return g
            }
            // the slab's light: upper left, falling off with distance (slab.py uses the same model)
            function shadeByLight() {
                c.save(); c.globalCompositeOperation = "source-atop"
                if (ornate) {
                    const lx = w * 0.18, ly = -h * 0.15
                    const g = c.createRadialGradient(lx, ly, 0, lx, ly, Math.hypot(w, h) * 1.05)
                    for (let k = 0; k <= 8; k++) {
                        const d = k / 8, fall = 1 / (1 + (d * Math.hypot(w, h) * 1.05 / (h * 0.9)) ** 2)
                        g.addColorStop(d, "rgba(0,0,0," + (0.62 * (1 - fall)).toFixed(3) + ")")
                    }
                    c.fillStyle = g
                } else c.fillStyle = "rgba(0,0,0," + (0.3 * (1 - light)).toFixed(3) + ")"     // buttons: a gentler falloff so low ones stay readable
                c.fillRect(0, 0, w, h); c.restore()
            }
            c.lineJoin = "round"; c.lineCap = "round"
            // cast shadow onto the stone
            c.save(); c.shadowColor = "rgba(0,0,0,0.75)"; c.shadowBlur = 6; c.shadowOffsetX = 2; c.shadowOffsetY = 3
            rr(0); c.strokeStyle = "rgba(0,0,0,0.9)"; c.lineWidth = rimW * 2 + 4; c.stroke(); c.restore()
            // keyline, outer bead, groove, inner band, crests
            rr(0); c.strokeStyle = m[0]; c.lineWidth = rimW * 2 + 3.5; c.stroke()
            rr(-rimW * 0.55); c.strokeStyle = metalGrad(m[3], m[1]); c.lineWidth = rimW * 0.8; c.stroke()          // outer bead
            rr(rimW * 0.75); c.strokeStyle = metalGrad(m[2], m[1]); c.lineWidth = rimW * 1.1; c.stroke()            // inner band
            c.save(); c.translate(-0.5, -0.5)
            rr(-rimW * 0.55); c.strokeStyle = metalGrad(m[4], m[2]); c.globalAlpha = 0.85; c.lineWidth = 0.8; c.stroke()
            rr(rimW * 0.6); c.strokeStyle = metalGrad(m[4], m[1]); c.globalAlpha = 0.6; c.lineWidth = 0.7; c.stroke()
            c.restore()
            if (ornate) {   // rope twist on the outer bead: slanted crests at a steady pitch
                c.save(); c.setLineDash([1.2, 1.6]); rr(-rimW * 0.55); c.strokeStyle = m[0]; c.globalAlpha = 0.55; c.lineWidth = rimW * 0.8; c.stroke(); c.restore()
            }
            // wrapped corners: a small bent bracket on each corner (drawn after the simple rim)
            function brackets() {
                const A = 14, T = 5.2, BRb = 4                        // arm length, thickness, bend radius
                for (const [cx, cy, sx, sy] of [[i - 1.5, i - 1.5, 1, 1], [w - i + 1.5, i - 1.5, -1, 1], [i - 1.5, h - i + 1.5, 1, -1], [w - i + 1.5, h - i + 1.5, -1, -1]]) {
                    const Q = (u, v) => [cx + sx * u, cy + sy * v]
                    const shape = () => { c.beginPath()
                        let p = Q(A, 0); c.moveTo(p[0], p[1]); p = Q(BRb, 0); c.lineTo(p[0], p[1])
                        let q1 = Q(0, 0), q2 = Q(0, BRb); c.quadraticCurveTo(q1[0], q1[1], q2[0], q2[1])
                        p = Q(0, A); c.lineTo(p[0], p[1]); p = Q(T, A); c.lineTo(p[0], p[1]); p = Q(T, T + 1); c.lineTo(p[0], p[1])
                        q1 = Q(T, T); q2 = Q(T + 1, T); c.quadraticCurveTo(q1[0], q1[1], q2[0], q2[1]); p = Q(A, T); c.lineTo(p[0], p[1]); c.closePath() }
                    c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 2.5; c.shadowOffsetX = 1; c.shadowOffsetY = 1.5
                    shape(); const g = c.createLinearGradient(cx - 6, cy - 6, cx + 10, cy + 10); g.addColorStop(0, m[4]); g.addColorStop(0.45, m[3]); g.addColorStop(1, m[2]); c.fillStyle = g; c.fill(); c.restore()
                    shape(); c.strokeStyle = m[0]; c.lineWidth = 0.9; c.stroke()
                    { const p0 = Q(A - 0.5, 0.9), p1 = Q(BRb, 0.9), p2 = Q(0.9, BRb), p3 = Q(0.9, A - 0.5)   // lit crest on the outer faces
                      c.beginPath(); c.moveTo(p0[0], p0[1]); c.lineTo(p1[0], p1[1]); c.moveTo(p2[0], p2[1]); c.lineTo(p3[0], p3[1])
                      c.strokeStyle = m[4]; c.globalAlpha = 0.9; c.lineWidth = 0.9; c.stroke(); c.globalAlpha = 1 }
                    // the bend: shading where it wraps round the corner
                    const bp = Q(BRb * 0.35, BRb * 0.35); const bg = c.createRadialGradient(bp[0], bp[1], 0, bp[0], bp[1], BRb + 1)
                    bg.addColorStop(0, "rgba(0,0,0,0.22)"); bg.addColorStop(1, "rgba(0,0,0,0)"); c.save(); shape(); c.clip(); c.fillStyle = bg; c.fillRect(bp[0] - 6, bp[1] - 6, 12, 12); c.restore()
                    const r0 = Q(T * 0.55 + 0.8, T * 0.55 + 0.8); rivet(r0[0], r0[1], 1.6)
                }
            }
            if (!ornate && style === "band") {
                // helmet-style trim: outer rail, engraved band, inner rail, brass corner rivets
                const bw = 4.2
                c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 3; c.shadowOffsetX = 1.2; c.shadowOffsetY = 2
                rr(bw / 2); c.strokeStyle = m[0]; c.lineWidth = bw + 3; c.stroke(); c.restore()
                rr(bw / 2); c.strokeStyle = metalGrad(m[1], m[1]); c.globalAlpha = 1; c.lineWidth = bw; c.stroke()         // band ground
                c.save(); c.setLineDash([1.4, 2.2]); rr(bw / 2); c.strokeStyle = m[3]; c.globalAlpha = 0.55; c.lineWidth = bw * 0.55; c.stroke(); c.restore()   // engraving
                rr(-0.3); c.strokeStyle = metalGrad(m[3], m[2]); c.lineWidth = 1.3; c.stroke()            // outer rail
                rr(bw + 0.3); c.strokeStyle = metalGrad(m[3], m[2]); c.lineWidth = 1.1; c.stroke()        // inner rail
                c.save(); c.translate(-0.5, -0.5); rr(-0.3); c.strokeStyle = m[4]; c.globalAlpha = 0.7; c.lineWidth = 0.6; c.stroke(); c.restore()
                for (const [x, y] of [[i + 2, i + 2], [w - i - 2, i + 2], [i + 2, h - i - 2], [w - i - 2, h - i - 2]]) rivet(x, y, 2.1)
                shadeByLight(); return
            }
            if (!ornate) { if (style === "wrapped") brackets(); shadeByLight(); return }
            // glints: a few irregular specular hits on the lit top and left runs
            function glint(x, y, rad) {
                const g = c.createRadialGradient(x, y, 0, x, y, rad)
                g.addColorStop(0, "rgba(255,255,240,0.95)"); g.addColorStop(0.35, "rgba(255,245,210,0.35)"); g.addColorStop(1, "rgba(255,245,210,0)")
                c.fillStyle = g; c.fillRect(x - rad, y - rad, rad * 2, rad * 2)
            }
            // (no point glints: the rim's gradient carries the light)
            // corner caps: chamfered L plates with a leaf curl and a rivet
            function cap(x, y, sx, sy, k) {
                const L = 30 * k, T = 9 * k
                c.beginPath()
                c.moveTo(x - sx * 2, y - sy * 2); c.lineTo(x + sx * L, y - sy * 2); c.lineTo(x + sx * (L - 6), y + sy * T * 0.55)
                c.lineTo(x + sx * T, y + sy * T); c.lineTo(x + sx * T * 0.55, y + sy * (L - 6)); c.lineTo(x - sx * 2, y + sy * L); c.closePath()
                c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 5; c.shadowOffsetX = 2; c.shadowOffsetY = 2
                const g = c.createLinearGradient(x, y, x + sx * L, y + sy * L); g.addColorStop(0, m[3]); g.addColorStop(0.5, m[2]); g.addColorStop(1, m[1])
                c.fillStyle = g; c.fill(); c.restore()
                c.strokeStyle = m[0]; c.lineWidth = 1.2; c.stroke()
                // leaf curl cut into the plate
                c.beginPath(); c.moveTo(x + sx * 6 * k, y + sy * 18 * k)
                c.bezierCurveTo(x + sx * 6 * k, y + sy * 8 * k, x + sx * 10 * k, y + sy * 5 * k, x + sx * 19 * k, y + sy * 5 * k)
                c.strokeStyle = m[0]; c.lineWidth = 1.6; c.stroke()
                c.save(); c.translate(-0.6, -0.6); c.strokeStyle = m[4]; c.globalAlpha = 0.6; c.lineWidth = 0.7; c.stroke(); c.restore()
                rivet(x + sx * 4.5 * k, y + sy * 4.5 * k, 2.6 * k)
            }
            function rivet(x, y, rad) {
                c.save(); c.shadowColor = "rgba(0,0,0,0.8)"; c.shadowBlur = 3; c.shadowOffsetX = 1; c.shadowOffsetY = 1.5
                const g = c.createRadialGradient(x - rad * 0.35, y - rad * 0.35, 0, x, y, rad)
                g.addColorStop(0, b[4]); g.addColorStop(0.45, b[2]); g.addColorStop(1, b[1])
                c.beginPath(); c.arc(x, y, rad, 0, Math.PI * 2); c.fillStyle = g; c.fill(); c.restore()
                c.beginPath(); c.arc(x, y, rad, 0, Math.PI * 2); c.strokeStyle = m[0]; c.lineWidth = 0.8; c.stroke()
            }


            // ---- filigree: forged ribbons, strands drawn in order so later
            // ones pass over earlier ones (each keeps its keyline) ----
            function ribbon(x, y, sx, sy, k, draw, width, filled) {
                const pass = (style, lw, dx, dy, alpha) => {
                    c.save(); c.translate(dx, dy); c.translate(x, y); c.scale(sx * k, sy * k)
                    c.beginPath(); draw(); c.restore()
                    c.save(); c.globalAlpha = alpha
                    if (filled) { c.fillStyle = style; c.fill() } else { c.strokeStyle = style; c.lineWidth = lw; c.stroke() }
                    if (filled) { c.strokeStyle = m[0]; c.lineWidth = 1; c.stroke() }
                    c.restore()
                }
                const body = c.createLinearGradient(x - 40, y - 40, x + 40 * sx, y + 40 * sy); body.addColorStop(0, m[3]); body.addColorStop(1, m[1])
                c.save(); c.shadowColor = "rgba(0,0,0,0.65)"; c.shadowBlur = 3; c.shadowOffsetX = 1.2; c.shadowOffsetY = 1.6
                pass(m[0], width + 2.2, 0, 0, 1); c.restore()
                pass(body, width, 0, 0, 1)
                if (!filled) pass(m[4], Math.max(0.6, width * 0.32), -0.55, -0.55, 0.75)
            }
            // ---- corner scrollwork (local space: corner at 0,0, edges along +x/+y) ----
            // points are mapped to the screen before drawing, so the light
            // (crest offset, gradients) stays top-left even on mirrored corners
            function spiral(lead, cx, cy, r0, r1, a0, sweep, dir, n) {
                const pts = lead.slice()
                for (let k = 0; k <= n; k++) {
                    const t = k / n, r = r0 * Math.pow(r1 / r0, t), a = a0 + dir * sweep * t
                    pts.push([cx + Math.cos(a) * r, cy + Math.sin(a) * r])
                }
                return pts
            }
            function strand(P, w0, w1, bead) {      // P: screen points; tapers w0 -> w1
                const L = [], R = []
                for (let k = 0; k < P.length; k++) {
                    const a = P[Math.max(k - 1, 0)], b2 = P[Math.min(k + 1, P.length - 1)]
                    let dx = b2[0] - a[0], dy = b2[1] - a[1]; const d = Math.hypot(dx, dy) || 1; dx /= d; dy /= d
                    const wv = (w0 + (w1 - w0) * k / (P.length - 1)) / 2
                    L.push([P[k][0] - dy * wv, P[k][1] + dx * wv]); R.push([P[k][0] + dy * wv, P[k][1] - dx * wv])
                }
                const shape = () => { c.beginPath(); c.moveTo(L[0][0], L[0][1]); for (const p of L) c.lineTo(p[0], p[1]); for (let k = R.length - 1; k >= 0; k--) c.lineTo(R[k][0], R[k][1]); c.closePath() }
                c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 3; c.shadowOffsetX = 1.2; c.shadowOffsetY = 1.8
                shape(); c.fillStyle = m[0]; c.fill(); c.restore()
                shape(); const g = c.createLinearGradient(P[0][0] - 30, P[0][1] - 30, P[0][0] + 40, P[0][1] + 40); g.addColorStop(0, m[3]); g.addColorStop(1, m[1])
                c.fillStyle = g; c.fill(); c.strokeStyle = m[0]; c.lineWidth = 0.9; c.stroke()
                c.save(); c.translate(-0.5, -0.5); c.beginPath(); c.moveTo(P[0][0], P[0][1]); for (const p of P) c.lineTo(p[0], p[1])
                c.strokeStyle = m[4]; c.globalAlpha = 0.7; c.lineWidth = Math.max(0.6, w0 * 0.28); c.lineJoin = "round"; c.stroke(); c.restore()
                if (bead) rivet(P[P.length - 1][0], P[P.length - 1][1], Math.max(1.4, w1 * 0.9))
            }
            function acanthus(P0, P1, wmax, curl) {   // lobed leaf from base P0 to tip P1, tip curling to `curl` side
                const dx = P1[0] - P0[0], dy = P1[1] - P0[1], L = Math.hypot(dx, dy), ux = dx / L, uy = dy / L, nx = -uy, ny = ux
                const N = 28, left = [], right = []
                for (let k = 0; k <= N; k++) {
                    const t = k / N
                    const env = Math.sin(Math.PI * Math.pow(t, 0.8)) * wmax          // leaf silhouette
                    const lobe = 1 - 0.32 * Math.pow(Math.abs(Math.sin(t * Math.PI * 3.2)), 0.6)   // scalloped lobes
                    const bend = curl * Math.pow(t, 3) * L * 0.28                     // tip curls over
                    const cx = P0[0] + ux * t * L + nx * bend, cy = P0[1] + uy * t * L + ny * bend
                    left.push([cx + nx * env * lobe, cy + ny * env * lobe]); right.push([cx - nx * env * lobe * 0.8, cy - ny * env * lobe * 0.8])
                }
                const shape = () => { c.beginPath(); c.moveTo(left[0][0], left[0][1]); for (const p of left) c.lineTo(p[0], p[1]); for (let k = right.length - 1; k >= 0; k--) c.lineTo(right[k][0], right[k][1]); c.closePath() }
                c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 3; c.shadowOffsetX = 1.2; c.shadowOffsetY = 1.8
                shape(); const g = c.createLinearGradient(P0[0] - 6, P0[1] - 6, P1[0] + 6, P1[1] + 6); g.addColorStop(0, m[3]); g.addColorStop(1, m[1]); c.fillStyle = g; c.fill(); c.restore()
                shape(); c.strokeStyle = m[0]; c.lineWidth = 0.9; c.stroke()
                // vein + a lit edge on the upper-left side
                c.beginPath(); for (let k = 0; k <= N; k++) { const t = k / N, bend = curl * Math.pow(t, 3) * L * 0.28
                    c.lineTo(P0[0] + ux * t * L * 0.92 + nx * bend, P0[1] + uy * t * L * 0.92 + ny * bend) }
                c.strokeStyle = m[1]; c.lineWidth = 0.9; c.stroke()
                c.save(); c.translate(-0.5, -0.5); c.beginPath(); for (const p of left) c.lineTo(p[0], p[1]); c.strokeStyle = m[4]; c.globalAlpha = 0.55; c.lineWidth = 0.6; c.stroke(); c.restore()
            }
            // armour-style corner plate: concave inner edge with a cable, an
            // etched foliage band studded with rivets, a fluted roundel
            function cornerPiece(x, y, sx, sy, k, light) {
                const P = (px, py) => [x + sx * px * k, y + sy * py * k]
                const T2 = pts => pts.map(p => [x + sx * p[0] * k, y + sy * p[1] * k])
                const S = 40, C = [S + 2, S + 2], R = 31           // tucked into the corner: small square, tight curve
                const a0 = Math.PI, a1 = Math.PI * 1.5               // arc from the left end to the top end (local)
                const arcPt = (rad, a) => P(C[0] + Math.cos(a) * rad, C[1] + Math.sin(a) * rad)
                const N = 36
                // gauntlet flare: both outer edges sweep out past the corner to a point
                const FL = 0
                // corner guard: sheet metal bent around the panel corner. Outer edges
                // sit on the panel edges; the corner is the bender's radius.
                const BR = 9                                         // bend radius: wide enough to cover the rim's corner curve
                const outer = (o) => {                               // outline inset by o, top edge -> bend -> left edge
                    let p = P(C[0], o); c.moveTo(p[0], p[1]); p = P(BR, o); c.lineTo(p[0], p[1])
                    for (let t = 1; t <= 14; t++) { const a = -Math.PI / 2 - Math.PI / 2 * t / 14; const q = P(BR + Math.cos(a) * (BR - o), BR + Math.sin(a) * (BR - o)); c.lineTo(q[0], q[1]) }
                    p = P(o, C[1]); c.lineTo(p[0], p[1]) }
                const flareEdge = () => outer(0)
                const plate = () => {           // corner guard; both ends cut flat, square to the rail
                    c.beginPath(); flareEdge()                       // top edge -> bend -> left edge, ending at C
                    for (let t = 0; t <= N; t++) { const z = arcPt(R, a0 + (a1 - a0) * t / N); c.lineTo(z[0], z[1]) }   // flat end, then the inner curve
                    c.closePath()                                    // back up the other flat end
                }
                // a rolled bead finishing each flat end
                const endBead = (x0, y0, x1, y1) => {
                    const a = P(x0, y0), b2 = P(x1, y1)
                    c.save(); c.lineCap = "round"
                    c.shadowColor = "rgba(0,0,0,0.6)"; c.shadowBlur = 2.5; c.shadowOffsetX = 1; c.shadowOffsetY = 1.5
                    c.beginPath(); c.moveTo(a[0], a[1]); c.lineTo(b2[0], b2[1]); c.strokeStyle = m[0]; c.lineWidth = 4.6 * k; c.stroke(); c.restore()
                    c.save(); c.lineCap = "round"
                    c.beginPath(); c.moveTo(a[0], a[1]); c.lineTo(b2[0], b2[1]); c.strokeStyle = m[2]; c.lineWidth = 3 * k; c.stroke()
                    c.translate(-0.6, -0.6); c.beginPath(); c.moveTo(a[0], a[1]); c.lineTo(b2[0], b2[1]); c.strokeStyle = m[4]; c.globalAlpha = 0.85; c.lineWidth = 1 * k; c.stroke()
                    c.restore()
                }
                // plate body, lit from the upper left, with a cast shadow
                c.save(); c.shadowColor = "rgba(0,0,0,0.75)"; c.shadowBlur = 5; c.shadowOffsetX = 2; c.shadowOffsetY = 3
                plate(); const pg = c.createLinearGradient(x, y, x + sx * S * k, y + sy * S * k)
                pg.addColorStop(0, m[3]); pg.addColorStop(0.55, m[2]); pg.addColorStop(1, m[1]); c.fillStyle = pg; c.fill(); c.restore()
                c.save(); plate(); c.clip(); c.translate(0.9 * sx, 0.9 * sy); plate(); c.strokeStyle = m[4]; c.globalAlpha = 0.7; c.lineWidth = 2.2; c.stroke(); c.restore()
                c.save(); plate(); c.clip(); c.translate(-1.1 * sx, -1.1 * sy); plate(); c.strokeStyle = m[1]; c.globalAlpha = 0.8; c.lineWidth = 2.2; c.stroke(); c.restore()
                plate(); c.strokeStyle = m[0]; c.lineWidth = 1.2; c.stroke()
                // end caps: a ferrule band straddling each joint, proud of plate + rail
                const cap = (horiz) => {        // horiz: the cap on the top run (band runs vertically across it)
                    const L0 = 0.4, L1 = C[1] - R + 0.8, a0c = C[0] - 1.8, a1c = C[0] + 2   // outer side flush with the plate edge; just proud on the inner side
                    const rect = horiz ? [a0c, L0, a1c, L1] : [L0, a0c, L1, a1c]
                    const pA = P(rect[0], rect[1]), pB = P(rect[2], rect[3])
                    const x0 = Math.min(pA[0], pB[0]), y0 = Math.min(pA[1], pB[1]), wC = Math.abs(pB[0] - pA[0]), hC = Math.abs(pB[1] - pA[1])
                    const box = () => { c.beginPath(); const r2 = 1.6
                        c.moveTo(x0 + r2, y0); c.lineTo(x0 + wC - r2, y0); c.quadraticCurveTo(x0 + wC, y0, x0 + wC, y0 + r2)
                        c.lineTo(x0 + wC, y0 + hC - r2); c.quadraticCurveTo(x0 + wC, y0 + hC, x0 + wC - r2, y0 + hC)
                        c.lineTo(x0 + r2, y0 + hC); c.quadraticCurveTo(x0, y0 + hC, x0, y0 + hC - r2)
                        c.lineTo(x0, y0 + r2); c.quadraticCurveTo(x0, y0, x0 + r2, y0); c.closePath() }
                    c.save(); c.shadowColor = "rgba(0,0,0,0.75)"; c.shadowBlur = 3; c.shadowOffsetX = 1.2; c.shadowOffsetY = 2
                    box(); const g = c.createLinearGradient(x0, y0, x0 + wC, y0 + hC); g.addColorStop(0, m[3]); g.addColorStop(0.5, m[2]); g.addColorStop(1, m[1])
                    c.fillStyle = g; c.fill(); c.restore()
                    box(); c.strokeStyle = m[0]; c.lineWidth = 1; c.stroke()
                    // lit bevel on the top/left edges
                    c.beginPath(); c.moveTo(x0 + 1, y0 + hC - 1.5); c.lineTo(x0 + 1, y0 + 1); c.lineTo(x0 + wC - 1.5, y0 + 1)
                    c.strokeStyle = m[4]; c.globalAlpha = 0.8; c.lineWidth = 0.8; c.stroke(); c.globalAlpha = 1
                    // two fine grooves across the band, like a ferrule
                    for (const f of [0.5]) {
                        c.beginPath()
                        if (horiz) { const gx = x0 + wC * f; c.moveTo(gx, y0 + 1.2); c.lineTo(gx, y0 + hC - 1.2) }
                        else { const gy = y0 + hC * f; c.moveTo(x0 + 1.2, gy); c.lineTo(x0 + wC - 1.2, gy) }
                        c.strokeStyle = m[0]; c.globalAlpha = 0.7; c.lineWidth = 0.7; c.stroke()
                        c.save(); c.translate(0.6, 0.6); c.strokeStyle = m[4]; c.globalAlpha = 0.45; c.lineWidth = 0.5; c.stroke(); c.restore(); c.globalAlpha = 1
                    }
                }
                cap(true); cap(false)
                // the bend: along both outer edges and round the corner the metal turns
                // over the edge -- lit where it still faces us, dark where it rolls away
                for (const [o, col, lw, al] of [[2.6, m[3], 2.4, 0.9], [1.2, m[1], 1.6, 0.95], [0.3, m[0], 1.2, 1]]) {
                    c.beginPath(); outer(o); c.strokeStyle = col; c.globalAlpha = al; c.lineWidth = lw * k; c.stroke(); c.globalAlpha = 1
                }
                c.save(); c.translate(-0.4, -0.4); c.beginPath(); outer(3.6); c.strokeStyle = m[4]; c.globalAlpha = 0.6; c.lineWidth = 0.7; c.stroke(); c.restore()
                // one row of rivets that follows the metal along the top, round the bend, down the side
                { const ro = 6.2, pts = []
                  const runs = [[S - 3, ro, BR, ro], null, [ro, BR, ro, S - 3]]
                  const L1 = S - 3 - BR, Larc = Math.PI / 2 * (BR - ro + 0.001 + 0) , total = L1 * 2 + Math.abs(Larc)
                  const n = 7
                  for (let j = 0; j < n; j++) {
                      let d = total * (j + 0.5) / n, q
                      if (d < L1) q = [S - 3 - d, ro]
                      else if (d < L1 + Math.abs(Larc)) { const a = -Math.PI / 2 - (d - L1) / Math.abs(Larc) * Math.PI / 2; q = [BR + Math.cos(a) * (BR - ro), BR + Math.sin(a) * (BR - ro)] }
                      else q = [ro, BR + (d - L1 - Math.abs(Larc))]
                      pts.push(P(q[0], q[1]))
                  }
                  for (const q of pts) rivet(q[0], q[1], 1.6 * k) }
                // etched band just inside the cable: darker ground, fine foliate engraving
                const band = (r1, r2) => { c.beginPath()
                    for (let t = 0; t <= N; t++) { const q = arcPt(r1, a0 + (a1 - a0) * t / N); t ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1]) }
                    for (let t = N; t >= 0; t--) { const q = arcPt(r2, a0 + (a1 - a0) * t / N); c.lineTo(q[0], q[1]) } c.closePath() }
                band(R + 3.5, R + 10); c.fillStyle = "rgba(0,0,0,0.28)"; c.fill()
                band(R + 3.5, R + 10); c.strokeStyle = "rgba(0,0,0,0.6)"; c.lineWidth = 0.6; c.stroke()
                c.save(); c.strokeStyle = "rgba(8,6,2,0.9)"; c.lineWidth = 0.75
                for (let t = 0.08; t < 0.95; t += 0.14) {          // little etched scrolls + leaves along the band
                    const a = a0 + (a1 - a0) * t, ctr = arcPt(R + 6.8, a)
                    c.beginPath(); c.arc(ctr[0], ctr[1], 2.1 * k, a, a + Math.PI * 1.4); c.stroke()
                    const l1 = arcPt(R + 6, a + 0.05), l2 = arcPt(R + 9.5, a + 0.09)
                    c.beginPath(); c.moveTo(l1[0], l1[1]); c.quadraticCurveTo(ctr[0], ctr[1], l2[0], l2[1]); c.stroke()
                }
                c.restore()
                // rivets in a row along the band
                for (const t of [0.15, 0.5, 0.85]) { const q = arcPt(R + 6.8, a0 + (a1 - a0) * t); rivet(q[0], q[1], 1.8 * k) }
                // cable on the concave edge: dark core + slanted lit twists
                c.beginPath(); for (let t = 0; t <= N; t++) { const q = arcPt(R + 1.5, a0 + (a1 - a0) * t / N); t ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1]) }
                c.strokeStyle = m[0]; c.lineWidth = 4.2; c.stroke(); c.strokeStyle = m[2]; c.lineWidth = 2.8; c.stroke()
                for (let t = 0; t <= 1; t += 0.026) {
                    const a = a0 + (a1 - a0) * t, p1 = arcPt(R + 0.3, a - 0.02), p2 = arcPt(R + 2.7, a + 0.02)
                    c.beginPath(); c.moveTo(p1[0], p1[1]); c.lineTo(p2[0], p2[1]); c.strokeStyle = m[4]; c.globalAlpha = 0.7; c.lineWidth = 0.7; c.stroke(); c.globalAlpha = 1
                }
                // fluted roundel in the corner, a brass star at its heart
                const rc = P(16, 16), rr0 = 6.5 * k
                c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 3; c.shadowOffsetX = 1; c.shadowOffsetY = 1.5
                c.beginPath(); c.arc(rc[0], rc[1], rr0, 0, 2 * Math.PI); c.fillStyle = m[2]; c.fill(); c.restore()
                for (let f = 0; f < 20; f++) {                     // radial flutes, lit by their angle to the light
                    const a = f * Math.PI / 10, lit = 0.5 + 0.5 * Math.cos(a - Math.PI * 1.25)
                    c.beginPath(); c.moveTo(rc[0], rc[1]); c.arc(rc[0], rc[1], rr0, a, a + Math.PI / 10); c.closePath()
                    const v = lit * 0.75 + (f % 2 ? 0 : 0.25)
                    c.fillStyle = v > 0.75 ? m[4] : v > 0.5 ? m[3] : v > 0.25 ? m[2] : m[1]; c.fill()
                    c.strokeStyle = "rgba(0,0,0,0.45)"; c.lineWidth = 0.5; c.stroke()
                }
                c.beginPath(); c.arc(rc[0], rc[1], rr0, 0, 2 * Math.PI); c.strokeStyle = m[0]; c.lineWidth = 1; c.stroke()
                c.beginPath(); c.arc(rc[0], rc[1], rr0 * 0.45, 0, 2 * Math.PI); c.fillStyle = "#121a2e"; c.fill(); c.strokeStyle = m[0]; c.lineWidth = 0.8; c.stroke()
                c.beginPath(); const sr = rr0 * 0.36
                c.moveTo(rc[0], rc[1] - sr); c.lineTo(rc[0] + sr * 0.28, rc[1] - sr * 0.28); c.lineTo(rc[0] + sr, rc[1]); c.lineTo(rc[0] + sr * 0.28, rc[1] + sr * 0.28)
                c.lineTo(rc[0], rc[1] + sr); c.lineTo(rc[0] - sr * 0.28, rc[1] + sr * 0.28); c.lineTo(rc[0] - sr, rc[1]); c.lineTo(rc[0] - sr * 0.28, rc[1] - sr * 0.28); c.closePath()
                c.fillStyle = b[3]; c.fill()
            }
            cornerPiece(i - 6, i - 6, 1, 1, 1.0, false)   // outer edges just beyond the rim: the plate covers its corner
            rivet(w - i - 1, i + 1, 2.8)
            {   // bottom-left sprig: two small tapered volutes off the corner
                const T = pts => pts.map(p => [i + 1 + p[0], h - i - 1 - p[1]])
                strand(T(spiral([[3, 4], [12, 4]], 18, 9, 5.5, 1.3, -Math.PI / 2, Math.PI * 1.8, -1, 18)), 2.8, 0.9, true)
                strand(T(spiral([[4, 3], [4, 12]], 9, 18, 5.5, 1.3, Math.PI, Math.PI * 1.8, 1, 18)), 2.8, 0.9, true)
            }
            // a clasp on the left rail: two S-scrolls around a rivet, at an odd height
            const clY = h * (0.6 + rnd() * 0.06)
            const sUp = () => { c.moveTo(0, -2); c.bezierCurveTo(9, -2, 12, -9, 7, -14); c.bezierCurveTo(3, -18, 0, -24, 5, -28); c.bezierCurveTo(8, -30, 11, -27, 9, -25) }
            ribbon(i + 1, h * 0.45, 1, 1, 1, sUp, 1.8, false)
            ribbon(i + 1, h * 0.45, 1, -1, 1, sUp, 1.8, false)
            rivet(i + 4, h * 0.45, 2.8)
            // a vine running along the bottom rail toward the break, snapped off with it
            const vine = () => { c.moveTo(0, 0); c.bezierCurveTo(14, -10, 26, 4, 40, -4); c.bezierCurveTo(52, -11, 60, -2, 70, -6)
                                 c.moveTo(26, -1); c.bezierCurveTo(28, -12, 36, -14, 37, -9); c.bezierCurveTo(37, -6, 33, -6, 33, -8) }
            ribbon(w - 162, h - i - 2, 1, 1, 1, vine, 1.6, false)
            // ---- clockwork ----
            function gear(x, y, R, teeth, spokes, hubR, brassHub) {
                const r0 = R * 0.84, tw = Math.PI / teeth
                const outline = () => {
                    c.beginPath()
                    for (let t = 0; t < teeth; t++) {
                        const a = t * 2 * tw
                        c.lineTo(x + Math.cos(a - tw * 0.5) * r0, y + Math.sin(a - tw * 0.5) * r0)
                        c.lineTo(x + Math.cos(a - tw * 0.32) * R, y + Math.sin(a - tw * 0.32) * R)
                        c.lineTo(x + Math.cos(a + tw * 0.32) * R, y + Math.sin(a + tw * 0.32) * R)
                        c.lineTo(x + Math.cos(a + tw * 0.5) * r0, y + Math.sin(a + tw * 0.5) * r0)
                    }
                    c.closePath()
                }
                const body = c.createLinearGradient(x - R, y - R, x + R, y + R); body.addColorStop(0, m[3]); body.addColorStop(0.5, m[2]); body.addColorStop(1, m[1])
                c.save(); c.shadowColor = "rgba(0,0,0,0.75)"; c.shadowBlur = 4; c.shadowOffsetX = 1.5; c.shadowOffsetY = 2.5
                outline(); c.fillStyle = body; c.fill(); c.restore()
                outline(); c.strokeStyle = m[0]; c.lineWidth = 1; c.stroke()
                // window between rim and hub, showing the stone/enamel behind, crossed by spokes
                const wr = r0 - R * 0.16
                c.save(); c.beginPath(); c.arc(x, y, wr, 0, 2 * Math.PI); c.clip()
                c.fillStyle = "#121a2e"; c.fillRect(x - wr, y - wr, wr * 2, wr * 2)
                for (let k = 0; k < 9; k++) { c.fillStyle = "rgba(240,230,190," + (0.35 + (k % 3) * 0.2) + ")"; c.fillRect(x - wr + ((k * 37) % (wr * 2)), y - wr + ((k * 53) % (wr * 2)), 0.9, 0.9) }
                c.restore()
                c.beginPath(); c.arc(x, y, wr, 0, 2 * Math.PI); c.strokeStyle = m[0]; c.lineWidth = 1.2; c.stroke()
                c.beginPath(); c.arc(x - 0.4, y - 0.4, wr + 0.6, Math.PI, 1.6 * Math.PI); c.strokeStyle = m[4]; c.globalAlpha = 0.6; c.lineWidth = 0.7; c.stroke(); c.globalAlpha = 1
                for (let k = 0; k < spokes; k++) {
                    const a = k * 2 * Math.PI / spokes + 0.3
                    c.beginPath(); c.moveTo(x + Math.cos(a) * hubR, y + Math.sin(a) * hubR); c.lineTo(x + Math.cos(a) * wr, y + Math.sin(a) * wr)
                    c.strokeStyle = m[0]; c.lineWidth = R * 0.16 + 1.4; c.stroke()
                    c.strokeStyle = body; c.lineWidth = R * 0.16; c.stroke()
                }
                // domed hub
                const hs = brassHub ? b : m
                const hg = c.createRadialGradient(x - hubR * 0.4, y - hubR * 0.45, 0, x, y, hubR)
                hg.addColorStop(0, hs[4]); hg.addColorStop(0.4, hs[3]); hg.addColorStop(1, hs[1])
                c.beginPath(); c.arc(x, y, hubR, 0, 2 * Math.PI); c.fillStyle = hg; c.fill(); c.strokeStyle = m[0]; c.lineWidth = 1; c.stroke()
            }
            // the cluster at the top centre, where the panel will hang from the bar

            // celestial dial on the left rail: engraved rings, ticks, a star
            function dial(x, y, R) {
                c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 4; c.shadowOffsetX = 1.5; c.shadowOffsetY = 2
                const g = c.createRadialGradient(x - R * 0.4, y - R * 0.4, 0, x, y, R)
                g.addColorStop(0, m[3]); g.addColorStop(0.7, m[2]); g.addColorStop(1, m[1])
                c.beginPath(); c.arc(x, y, R, 0, 2 * Math.PI); c.fillStyle = g; c.fill(); c.restore()
                c.beginPath(); c.arc(x, y, R, 0, 2 * Math.PI); c.strokeStyle = m[0]; c.lineWidth = 1; c.stroke()
                c.beginPath(); c.arc(x, y, R * 0.74, 0, 2 * Math.PI); c.fillStyle = "#121a2e"; c.fill(); c.strokeStyle = m[0]; c.lineWidth = 1; c.stroke()
                for (let k = 0; k < 24; k++) {
                    const a = k * Math.PI / 12, l = k % 6 ? 0.1 : 0.2
                    c.beginPath(); c.moveTo(x + Math.cos(a) * R * 0.74, y + Math.sin(a) * R * 0.74); c.lineTo(x + Math.cos(a) * R * (0.74 - l), y + Math.sin(a) * R * (0.74 - l))
                    c.strokeStyle = m[3]; c.lineWidth = k % 6 ? 0.6 : 1; c.stroke()
                }
                c.beginPath(); c.arc(x, y, R * 0.3, 0, 2 * Math.PI); c.strokeStyle = m[2]; c.lineWidth = 0.7; c.stroke()
                // four-point star
                c.beginPath(); const sr = R * 0.22
                c.moveTo(x, y - sr); c.lineTo(x + sr * 0.25, y - sr * 0.25); c.lineTo(x + sr, y); c.lineTo(x + sr * 0.25, y + sr * 0.25)
                c.lineTo(x, y + sr); c.lineTo(x - sr * 0.25, y + sr * 0.25); c.lineTo(x - sr, y); c.lineTo(x - sr * 0.25, y - sr * 0.25); c.closePath()
                c.fillStyle = b[4]; c.fill()
            }
            dial(i + 3, h * 0.78, 13)
            // faceted diamond bosses on the top corner plates (upper faces catch the light)
            function diamond(x, y, r) {
                const faces = [[[0, -r], [r, 0], [0, 0], 0.75], [[r, 0], [0, r], [0, 0], 0.35], [[0, r], [-r, 0], [0, 0], 0.55], [[-r, 0], [0, -r], [0, 0], 1.0]]
                for (const [p1, p2, p0, lum] of faces) {
                    c.beginPath(); c.moveTo(x + p1[0], y + p1[1]); c.lineTo(x + p2[0], y + p2[1]); c.lineTo(x + p0[0], y + p0[1]); c.closePath()
                    c.fillStyle = lum > 0.9 ? m[4] : lum > 0.7 ? m[3] : lum > 0.5 ? m[2] : m[1]; c.fill()
                }
                c.beginPath(); c.moveTo(x, y - r); c.lineTo(x + r, y); c.lineTo(x, y + r); c.lineTo(x - r, y); c.closePath(); c.strokeStyle = m[0]; c.lineWidth = 0.9; c.stroke()
            }

            shadeByLight()
            // bright light off the top corner plates
            for (const [x, y, rad] of [[i + 20, i + 8, 14], [w - i - 10, i + 6, 12]]) {
                const g = c.createRadialGradient(x, y, 0, x, y, rad)
                g.addColorStop(0, "rgba(255,248,225,0.22)"); g.addColorStop(0.5, "rgba(255,245,215,0.08)"); g.addColorStop(1, "rgba(255,245,215,0)")
                c.save(); c.globalCompositeOperation = "source-atop"; c.fillStyle = g; c.fillRect(x - rad, y - rad, rad * 2, rad * 2); c.restore()
            }
            // a few rivets, irregular
            rivet(i, h * (0.41 + rnd() * 0.06), 2.4); rivet(w * (0.38 + rnd() * 0.08), h - i, 2.2); rivet(w - i, h * (0.35 + rnd() * 0.1), 2.3)
            if (broken) {   // torn ends: the top rail snaps, the right rail bends outward
                c.lineCap = "butt"
                c.beginPath(); c.moveTo(w - 74, h - i); c.lineTo(w - 68, h - i + 1.5); c.lineTo(w - 65, h - i - 1); c.strokeStyle = m[1]; c.lineWidth = rimW * 1.4; c.stroke()
                c.beginPath(); c.moveTo(w - i, h - 60); c.quadraticCurveTo(w - i + 1, h - 50, w - i + 6, h - 44); c.strokeStyle = m[0]; c.lineWidth = rimW * 1.8; c.stroke()
                c.beginPath(); c.moveTo(w - i, h - 60); c.quadraticCurveTo(w - i + 1, h - 50, w - i + 6, h - 44); c.strokeStyle = m[2]; c.lineWidth = rimW * 0.9; c.stroke()
            }
        }
    }
    // ---- letterpress: light ink on dark stock, mono type, worn edges ----
    // PrintedText draws mono glyphs one by one (so letter-spacing and small caps
    // are exact), then erodes the ink with seeded specks + a faint bleed.
    component PrintedText: Canvas {
        id: pt
        property string text
        property real size: 14
        property real spacing: 0                 // extra px between letters
        property bool italic: false
        property bool smallcaps: false           // initial full size, rest smaller capitals
        property color ink: "#d6cfbd"            // matte, slightly dull paint
        property real wear: 1                    // ink erosion amount
        property string surface: "stone"         // stone | wood (wood: ink thins along the grain)
        opacity: 0.88                            // absorbed: the surface shows through a little
        readonly property real adv: size * 0.6   // mono advance
        function runs() {                        // [char, size] pairs
            const out = []
            if (!smallcaps) { for (const ch of text) out.push([ch, size]); return out }
            let start = true
            for (const ch of text.toUpperCase()) { out.push([ch, start && ch !== " " ? size : size * 0.78]); start = ch === " " }
            return out
        }
        implicitWidth: { let w = 0; for (const [ch, s] of runs()) w += s * 0.6 + spacing; return Math.ceil(w - spacing + 2) }
        implicitHeight: Math.ceil(size * 1.35)
        onTextChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            let seed = 7; for (const ch of text) seed = (seed * 31 + ch.charCodeAt(0)) % 2147483647
            const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647
            const base = size * 1.05
            const drawAll = (dx, dy, alpha) => {
                let x = 1 + dx
                c.globalAlpha = alpha
                for (const [ch, s] of runs()) {
                    c.font = (italic ? "italic " : "") + "500 " + s + "px 'JetBrainsMono Nerd Font'"
                    c.fillText(ch, x, base + dy)
                    x += s * 0.6 + spacing
                }
                c.globalAlpha = 1
            }
            c.fillStyle = ink
            drawAll(0, 0, 1)                     // flat: no bleed, no glow
            // wear: specks of missing ink, denser near the glyph edges
            c.globalCompositeOperation = "destination-out"
            const n = Math.round(width * height / 7 * wear)
            for (let k = 0; k < n; k++) {
                const r = rnd() < 0.8 ? 0.5 : 1.0
                c.globalAlpha = 0.3 + rnd() * 0.6
                c.fillRect(rnd() * width, rnd() * height, r, r)
            }
            if (surface === "wood") {            // paint thinning over the grain: fine horizontal dropouts
                for (let y = 0; y < height; y += 1) {
                    if (rnd() < 0.42) { c.globalAlpha = 0.15 + rnd() * 0.35; const x0 = rnd() * width * 0.6; c.fillRect(x0, y, width * (0.25 + rnd() * 0.6), 0.6) }
                }
            }
            c.globalAlpha = 1; c.globalCompositeOperation = "source-over"
        }
    }
    // printer's rules: double (thick over thin), with an optional fleuron
    component PrintedRule: Canvas {
        property color ink: "#d6cfbd"; property bool flip: false
        opacity: 0.85
        implicitHeight: 9
        onPaint: {
            const c = getContext("2d"); c.reset(); c.fillStyle = ink
            c.fillRect(0, 2.5, width, 1.6); c.fillRect(0, 5.6, width, 0.8)          // thick over thin
            c.globalCompositeOperation = "destination-out"
            let s = 3; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647
            for (let k = 0; k < width * 0.9; k++) { c.globalAlpha = 0.3 + rnd() * 0.7; c.fillRect(rnd() * width, 2 + rnd() * 5, 0.6, 0.6) }
        }
    }
    // procedural runes: angular marks of 2-4 strokes on a 3x4 grid, seeded
    function runeStrokes(seed) {
        let s = seed * 9301 + 49297; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647
        const pts = [[0,0],[1,0],[2,0],[0,1.5],[1,1.5],[2,1.5],[0,3],[1,3],[2,3]]
        const out = [[1, 0, 1, 3]]                                   // a stave down the middle
        const n = 1 + Math.floor(rnd() * 3)
        for (let k = 0; k < n; k++) { const a = pts[Math.floor(rnd() * 9)], b = pts[Math.floor(rnd() * 9)]
            if (a !== b) out.push([a[0], a[1], b[0], b[1]]) }
        return out
    }
    // a bind-rune sigil: one stave, mirrored branches, a small ring -- seeded
    function drawSigil(c, seed, cx, cy, h) {
        let s = seed * 7919 + 13; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647
        const k = h / 2
        const strokes = [[0, -1, 0, 1]]
        const nb = 2 + Math.floor(rnd() * 2)
        for (let i = 0; i < nb; i++) {
            const y0 = -0.8 + rnd() * 1.4, dy = (rnd() - 0.5) * 0.9, len = 0.45 + rnd() * 0.35
            strokes.push([0, y0, len, y0 + dy]); strokes.push([0, y0, -len, y0 + dy])        // mirrored branch
        }
        const ringY = -0.15 + (rnd() - 0.5) * 0.6
        const pass = (col, lw, alpha) => { c.globalAlpha = alpha; c.strokeStyle = col; c.lineWidth = lw; c.lineCap = "round"
            for (const [x0, y0, x1, y1] of strokes) { c.beginPath(); c.moveTo(cx + x0 * k, cy + y0 * k); c.lineTo(cx + x1 * k, cy + y1 * k); c.stroke() }
            c.beginPath(); c.arc(cx, cy + ringY * k, k * 0.28, 0, 2 * Math.PI); c.stroke() }
        pass("rgba(90,160,255,1)", h * 0.32, 0.22); pass("rgba(130,195,255,1)", h * 0.16, 0.45); pass("#e2f1ff", Math.max(0.8, h * 0.075), 1)
        c.globalAlpha = 1
    }
    // subtle marks for the light ring's source: covenant ring, wolf's eye, spark
    function drawMark(c, kind, cx, cy, h) {
        const glow = (r, a) => { const g = c.createRadialGradient(cx, cy, 0, cx, cy, r); g.addColorStop(0, "rgba(150,205,255," + a + ")"); g.addColorStop(1, "rgba(90,150,245,0)"); c.fillStyle = g; c.fillRect(cx - r, cy - r, r * 2, r * 2) }
        // a little gap in the ring around the mark
        c.save(); c.globalCompositeOperation = "destination-out"; c.beginPath(); c.arc(cx, cy, h * 0.62, 0, 2 * Math.PI); c.fill(); c.restore()
        glow(h * 1.6, 0.45)
        c.lineCap = "round"; c.strokeStyle = "#e2f1ff"; c.fillStyle = "#f2f9ff"
        if (kind === "loop") {                       // the ring of light loops into the seal: same line, continuous
            c.restore && 0
            return
        }
        if (kind === "ring") {                       // covenant ring: thin double circle + a bright point
            c.lineWidth = 0.8; c.beginPath(); c.arc(cx, cy, h * 0.48, 0, 2 * Math.PI); c.stroke()
            c.globalAlpha = 0.6; c.beginPath(); c.arc(cx, cy, h * 0.3, 0, 2 * Math.PI); c.stroke(); c.globalAlpha = 1
            c.beginPath(); c.arc(cx, cy, h * 0.1, 0, 2 * Math.PI); c.fill()
        } else if (kind === "eye") {                 // wolf's eye: almond lids, glowing pupil
            const w = h * 0.62, t = h * 0.34
            c.lineWidth = 0.85; c.beginPath(); c.moveTo(cx - w, cy); c.quadraticCurveTo(cx, cy - t * 1.6, cx + w, cy); c.quadraticCurveTo(cx, cy + t * 1.6, cx - w, cy); c.stroke()
            const pg = c.createRadialGradient(cx, cy, 0, cx, cy, t); pg.addColorStop(0, "#ffffff"); pg.addColorStop(0.5, "#9fd2ff"); pg.addColorStop(1, "rgba(90,150,245,0)")
            c.fillStyle = pg; c.beginPath(); c.ellipse(cx - t * 0.5, cy - t * 0.85, t, t * 1.7); c.fill()
        } else {                                     // spark: four-point star
            const r = h * 0.55, n = r * 0.22
            c.beginPath(); c.moveTo(cx, cy - r); c.lineTo(cx + n, cy - n); c.lineTo(cx + r, cy); c.lineTo(cx + n, cy + n); c.lineTo(cx, cy + r); c.lineTo(cx - n, cy + n); c.lineTo(cx - r, cy); c.lineTo(cx - n, cy - n); c.closePath(); c.fill()
        }
    }
    // a glowing rune drawn into a canvas context at (x, y), height h
    function drawRune(c, seed, x, y, h, glow) {
        const k = h / 3, strokes = runeStrokes(seed)
        const pass = (col, lw, alpha) => { c.globalAlpha = alpha; c.strokeStyle = col; c.lineWidth = lw
            for (const [x0, y0, x1, y1] of strokes) { c.beginPath(); c.moveTo(x + x0 * k * 0.66, y + y0 * k); c.lineTo(x + x1 * k * 0.66, y + y1 * k); c.stroke() } }
        c.lineCap = "round"
        if (glow) { pass("rgba(90,160,255,1)", h * 0.55, 0.18); pass("rgba(120,190,255,1)", h * 0.3, 0.35) }
        pass(glow ? "#d8ecff" : "#6a7690", Math.max(0.9, h * 0.13), glow ? 1 : 0.5)
        c.globalAlpha = 1
    }
    // hover light wash (stand-in for the shader's hover light in this static mock)
    component HoverWash: Canvas {
        property real cx: width / 2; property real cy: height / 2; property real r: 90
        onPaint: { const c = getContext("2d"); c.reset(); const g = c.createRadialGradient(cx, cy, 0, cx, cy, r)
            g.addColorStop(0, "rgba(110,170,255,0.32)"); g.addColorStop(0.5, "rgba(80,140,240,0.12)"); g.addColorStop(1, "rgba(60,110,230,0)")
            c.fillStyle = g; c.fillRect(0, 0, width, height) }
    }
    // A: rune band just inside the rim
    component RuneBand: Canvas {
        property real inset: 7; property real h: 6
        onPaint: { const c = getContext("2d"); c.reset(); let seed = 11
            const step = h * 1.25
            for (let x = inset + 4; x < width - inset - h; x += step) { root.drawRune(c, seed++, x, inset, h, true); root.drawRune(c, seed++, x, height - inset - h, h, true) }
            for (let y = inset + h * 2; y < height - inset - h * 2.5; y += h * 1.9) { root.drawRune(c, seed++, inset - 1, y, h, true); root.drawRune(c, seed++, width - inset - h * 0.9, y, h, true) } }
    }
    // B: rune circle around a point (the icon)
    component RuneCircle: Canvas {
        property real rad: 19; property int count: 9
        width: rad * 2 + 12; height: rad * 2 + 12
        onPaint: { const c = getContext("2d"); c.reset(); const cx = width / 2, cy = height / 2
            c.strokeStyle = "rgba(140,195,255,0.55)"; c.lineWidth = 0.8; c.beginPath(); c.arc(cx, cy, rad + 4.5, 0, 2 * Math.PI); c.stroke()
            c.beginPath(); c.arc(cx, cy, rad - 4.5, 0, 2 * Math.PI); c.stroke()
            for (let k = 0; k < count; k++) { const a = k / count * 2 * Math.PI - Math.PI / 2
                c.save(); c.translate(cx + Math.cos(a) * rad, cy + Math.sin(a) * rad); c.rotate(a + Math.PI / 2); root.drawRune(c, 40 + k, -2.2, -3, 6, true); c.restore() } }
    }
    // C: a small rune seal over the rim
    component RuneSeal: Canvas {
        width: 20; height: 20
        onPaint: { const c = getContext("2d"); c.reset(); const cx = 10, cy = 10
            const g = c.createRadialGradient(cx, cy, 0, cx, cy, 10); g.addColorStop(0, "rgba(120,180,255,0.55)"); g.addColorStop(1, "rgba(60,110,230,0)"); c.fillStyle = g; c.fillRect(0, 0, 20, 20)
            c.beginPath(); c.arc(cx, cy, 7.5, 0, 2 * Math.PI); c.fillStyle = "#10141f"; c.fill(); c.strokeStyle = "#b9d6ff"; c.lineWidth = 1; c.stroke()
            root.drawRune(c, 77, cx - 2.6, cy - 4.5, 9, true) }
    }
    // a single sigil that casts a ring of light around the inside of a control
    component SigilRing: Canvas {
        property real inset: 6; property real rr: 4; property real sigil: 11; property int seed: 5
        property real pad: 8          // canvas reaches past the control so the sigil disc isn't clipped
        property string mark: ""      // ring | eye | spark: a subtle mark instead of the sigil disc
        property real progress: 1     // hover animation 0..1
        onProgressChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const x0 = inset + pad, y0 = inset + pad, w = width - (inset + pad) * 2, h = height - (inset + pad) * 2, r = rr
            const sx = x0 + 1, sy = y0 + h / 2                          // the sigil sits on the ring, left edge
            const ring = () => { c.beginPath(); c.moveTo(x0 + r, y0); c.lineTo(x0 + w - r, y0); c.quadraticCurveTo(x0 + w, y0, x0 + w, y0 + r)
                c.lineTo(x0 + w, y0 + h - r); c.quadraticCurveTo(x0 + w, y0 + h, x0 + w - r, y0 + h); c.lineTo(x0 + r, y0 + h)
                c.quadraticCurveTo(x0, y0 + h, x0, y0 + h - r); c.lineTo(x0, y0 + r); c.quadraticCurveTo(x0, y0, x0 + r, y0); c.closePath() }
            // interior wash: the ring lights the whole face, stronger near the sigil
            let g = c.createLinearGradient(x0, 0, x0 + w, 0); g.addColorStop(0, "rgba(110,170,255,0.30)"); g.addColorStop(1, "rgba(90,150,245,0.14)")
            c.save(); ring(); c.clip(); c.fillStyle = g; c.fillRect(x0, y0, w, h); c.restore()
            // the ring: glow passes + core, fading with distance from the sigil
            const along = c.createRadialGradient(sx, sy, 0, sx, sy, Math.max(w, h) * 1.1)
            along.addColorStop(0, "rgba(220,238,255,1)"); along.addColorStop(0.5, "rgba(150,200,255,0.8)"); along.addColorStop(1, "rgba(110,170,255,0.55)")
            c.save(); c.lineJoin = "round"
            if (mark !== "loop") {
            ring(); c.strokeStyle = "rgba(90,160,255,0.22)"; c.lineWidth = 5; c.stroke()
            ring(); c.strokeStyle = "rgba(120,190,255,0.4)"; c.lineWidth = 2.4; c.stroke()
            ring(); c.strokeStyle = along; c.lineWidth = 0.9; c.stroke()
            }
            c.restore()
            // the ring breaks around the sigil; the sigil is the source
            if (mark === "loop") {
                // non-icon hover: the seal at the top middle FORMS (an arc sweeping
                // round, led by a spark), then KINDLES and radiates light over the face.
                // No ring around the edge. progress 0..1 (the fade-out runs it backwards).
                const pr = progress
                const ease = t => t < 0 ? 0 : t > 1 ? 1 : 1 - Math.pow(1 - t, 3)
                const glowP = ease(pr)
                const lr = sigil * 0.55, lx = x0 + w / 2, ly = y0 + lr * 0.2
                // radiance: light spreading out from the seal across the face (behind the seal)
                if (glowP > 0) {
                    const reach = Math.max(w, h) * (0.35 + 0.75 * glowP)
                    c.save(); ring(); c.clip()
                    const rg = c.createRadialGradient(lx, ly, 0, lx, ly, reach)
                    rg.addColorStop(0, "rgba(170,215,255," + (0.62 * glowP) + ")"); rg.addColorStop(0.3, "rgba(115,175,250," + (0.32 * glowP) + ")"); rg.addColorStop(1, "rgba(70,130,235,0.04)")
                    c.fillStyle = rg; c.fillRect(x0, y0, w, h); c.restore()
                    // contained by the raised rim: its inner wall catches the light, a faint graze over the lip
                    const wall = c.createRadialGradient(lx, ly, 0, lx, ly, Math.max(w, h) * 0.9)
                    wall.addColorStop(0, "rgba(200,230,255," + (0.85 * glowP) + ")"); wall.addColorStop(1, "rgba(120,175,255," + (0.18 * glowP) + ")")
                    ring(); c.strokeStyle = wall; c.lineWidth = 1.2; c.stroke()
                    c.save(); c.beginPath(); c.rect(0, 0, width, height); ring(); c.clip("evenodd")
                    const lip = c.createRadialGradient(lx, ly, 0, lx, ly, Math.max(w, h) * 0.6)
                    lip.addColorStop(0, "rgba(140,200,255," + (0.16 * glowP) + ")"); lip.addColorStop(1, "rgba(140,200,255,0)")
                    ring(); c.strokeStyle = lip; c.lineWidth = 7; c.stroke(); c.restore()
                }
                // the seal: fades in with the light (no forming animation)
                if (glowP > 0) {
                    c.save()
                    c.beginPath(); c.arc(lx, ly, lr, 0, Math.PI * 2); c.strokeStyle = "rgba(90,160,255," + (0.25 * glowP) + ")"; c.lineWidth = 4.5; c.stroke()
                    c.beginPath(); c.arc(lx, ly, lr, 0, Math.PI * 2); c.strokeStyle = "rgba(130,195,255," + (0.5 * glowP) + ")"; c.lineWidth = 2.2; c.stroke()
                    c.beginPath(); c.arc(lx, ly, lr, 0, Math.PI * 2); c.strokeStyle = "rgba(235,245,255," + glowP + ")"; c.lineWidth = 0.9; c.stroke()
                    c.restore()
                }
                // its heart kindles once the ring has closed
                if (glowP > 0) {
                    const pg = c.createRadialGradient(lx, ly, 0, lx, ly, lr * 1.6)
                    pg.addColorStop(0, "rgba(255,255,255," + (0.95 * glowP) + ")"); pg.addColorStop(0.3, "rgba(175,218,255," + (0.6 * glowP) + ")"); pg.addColorStop(1, "rgba(90,150,245,0)")
                    c.fillStyle = pg; c.fillRect(lx - lr * 2, ly - lr * 2, lr * 4, lr * 4)
                }
                return
            }
            if (mark !== "") { root.drawMark(c, mark, sx, sy, sigil); return }
            const sg = c.createRadialGradient(sx, sy, 0, sx, sy, sigil * 1.9); sg.addColorStop(0, "rgba(140,200,255,0.6)"); sg.addColorStop(1, "rgba(90,150,245,0)")
            c.fillStyle = sg; c.fillRect(sx - sigil * 2.2, sy - sigil * 2.2, sigil * 4.4, sigil * 4.4)
            // a dark disc the ring runs into, with a fine bright edge; the sigil glows inside it
            c.beginPath(); c.arc(sx, sy, sigil * 0.85, 0, 2 * Math.PI); c.fillStyle = "rgba(8,12,22,0.92)"; c.fill()
            c.strokeStyle = "rgba(200,228,255,0.9)"; c.lineWidth = 0.9; c.stroke()
            root.drawSigil(c, seed, sx, sy, sigil * 1.15)
        }
    }
    // rose-cut facets: centre -> 6 -> 12 -> 24 (rim), as triangles [[x,y]x3, ring]
    function roseFacets(cx, cy, R) {
        const ring = (n, r, off) => { const p = []; for (let k = 0; k < n; k++) { const a = off + k * 2 * Math.PI / n; p.push([cx + Math.cos(a) * r, cy + Math.sin(a) * r]) } return p }
        const r1 = ring(6, R * 0.34, 0), r2 = ring(12, R * 0.68, Math.PI / 12), r3 = ring(24, R, 0)
        const t = []
        for (let i = 0; i < 6; i++) t.push([[cx, cy], r1[i], r1[(i + 1) % 6], 0])
        for (let i = 0; i < 6; i++) { const a = r1[i], b = r1[(i + 1) % 6], p0 = r2[(2 * i + 11) % 12], p1 = r2[2 * i], p2 = r2[2 * i + 1]
            t.push([a, p0, p1, 1]); t.push([a, p1, b, 1]); t.push([b, p1, p2, 1]) }
        for (let j = 0; j < 12; j++) { const a = r2[j], b = r2[(j + 1) % 12], q0 = r3[(2 * j + 1) % 24], q1 = r3[(2 * j + 2) % 24], q2 = r3[(2 * j + 3) % 24]
            t.push([a, q0, q1, 2]); t.push([a, q1, b, 2]); t.push([b, q1, q2, 2]) }
        return t
    }
    // paint the facets: brightness from each facet's angle to the light + jitter (sparkle mosaic)
    function paintFacets(c, cx, cy, R, lit, seed, alpha) {
        let s = seed * 7919 + 5; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647
        for (const [a, b, d, ring] of roseFacets(cx, cy, R)) {
            const mx = (a[0] + b[0] + d[0]) / 3 - cx, my = (a[1] + b[1] + d[1]) / 3 - cy
            const ml = Math.hypot(mx, my) || 1
            const tilt = [0.0, 0.45, 0.8][ring]                       // outer facets slope more
            const facing = (-(mx / ml) * 0.6 - (my / ml) * 0.8) * tilt   // toward the upper-left light
            let v = 0.5 + 0.55 * facing + (rnd() - 0.5) * 0.7
            if (rnd() < 0.12) v = rnd() < 0.5 ? 0.02 : 1.0                   // a few facets go black or white
            v = Math.max(0, Math.min(1, v))
            let col
            if (ring === 0) v = v * 0.35                                   // the table: a calm, darker window for the icon
            if (lit) col = [Math.round(30 + 150 * v), Math.round(70 + 150 * v), Math.round(200 + 55 * v)]
            else     col = [Math.round(14 + 110 * v), Math.round(18 + 118 * v), Math.round(30 + 140 * v)]
            if (rnd() < 0.1) col = lit ? [200, 170, 255] : [70, 60, 110]              // iridescent sheen
            else if (rnd() < 0.08) col = lit ? [150, 240, 240] : [40, 90, 100]
            c.beginPath(); c.moveTo(a[0], a[1]); c.lineTo(b[0], b[1]); c.lineTo(d[0], d[1]); c.closePath()
            c.fillStyle = "rgba(" + col[0] + "," + col[1] + "," + col[2] + "," + alpha + ")"; c.fill()
            c.strokeStyle = lit ? "rgba(255,255,255," + (0.35 * alpha) + ")" : "rgba(0,0,0," + (0.45 * alpha) + ")"; c.lineWidth = 0.4; c.stroke()
        }
    }
    // symbol crystal (smooth, chosen): round polished abyss crystal, icon
    // suspended at the centre. glow 0..1 drives every layer, so it can kindle.
    component SymbolCrystal: Item {
        id: sc
        property string glyph; property real glow: 0; property real d: 34; property int seed: 4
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
                g.addColorStop(0,    sc.mix([58, 74, 108, 1], [212, 236, 255, 1], core))
                g.addColorStop(0.45, sc.mix([34, 44, 69, 1],  [106, 169, 234, 1], mid))
                g.addColorStop(0.85, sc.mix([17, 22, 36, 1],  [44, 90, 168, 1], rim))
                g.addColorStop(1,    sc.mix([11, 15, 26, 1],  [22, 48, 94, 1], rim))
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
                Text { text: sc.glyph; color: "#bfe2ff"; opacity: (0.35 - index * 0.09) * sc.glow; font: tm.font; scale: 1 + (0.12 + index * 0.1) * sc.glow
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
    component Carved: Item {
        property string text; property color color: "#0c0d13"; property int size: 15; property bool bold: true; property real spacing: 0
        implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
        Text { id: t; text: parent.text; color: parent.color; font { family: root.font; pixelSize: parent.size; bold: parent.bold; letterSpacing: parent.spacing }
               style: Text.Raised; styleColor: Qt.rgba(0,0,0,0.65) }
    }
    component PrintHeader: RowLayout {
        property string text
        spacing: 8
        PrintedRule { Layout.fillWidth: true }
        Text { text: "\u2767"; color: "#d6cfbd"; opacity: 0.85; font { family: "FreeSerif"; pixelSize: 16 } }
        PrintedText { text: parent.text.split("").join(" "); size: 14; spacing: 1.5 }
        Text { text: "\u2619"; color: "#d6cfbd"; opacity: 0.85; font { family: "FreeSerif"; pixelSize: 16 } }
        PrintedRule { Layout.fillWidth: true }
    }
    component Header: RowLayout {
        id: hd
        property string metal: "gold"; property string text
        property real light: root.lightAt(hd)
        spacing: 6
        Canvas {   // thin metal rail fading out to the left
            Layout.fillWidth: true; implicitHeight: 5
            onPaint: { const c = getContext("2d"), m = root.metalStops(metal); c.reset()
                let g = c.createLinearGradient(0, 0, width, 0); g.addColorStop(0, "transparent"); g.addColorStop(1, m[2])
                c.fillStyle = g; c.fillRect(0, 1, width, 2)
                g = c.createLinearGradient(0, 0, width, 0); g.addColorStop(0, "transparent"); g.addColorStop(1, m[4])
                c.fillStyle = g; c.fillRect(0, 1, width, 1)
                c.globalCompositeOperation = "source-atop"; c.fillStyle = "rgba(0,0,0," + (0.62 * (1 - hd.light)).toFixed(3) + ")"; c.fillRect(0, 0, width, height) }
        }
        Item {
            implicitWidth: ttl.implicitWidth + 26; implicitHeight: 24
            Canvas {
                anchors.fill: parent
                onPaint: {
                    const c = getContext("2d"), m = root.metalStops(metal), w = width, h = height; c.reset()
                    const path = () => { c.beginPath(); c.moveTo(6, 1.5); c.lineTo(w - 6, 1.5); c.lineTo(w - 1.5, h / 2); c.lineTo(w - 6, h - 1.5); c.lineTo(6, h - 1.5); c.lineTo(1.5, h / 2); c.closePath() }
                    c.save(); c.shadowColor = "rgba(0,0,0,0.7)"; c.shadowBlur = 3; c.shadowOffsetY = 2
                    path(); const g = c.createLinearGradient(0, 0, 0, h); g.addColorStop(0, "#1b2744"); g.addColorStop(1, "#0d1428"); c.fillStyle = g; c.fill(); c.restore()
                    for (let k = 0; k < 7; k++) { c.fillStyle = "rgba(240,230,190," + (0.25 + (k % 3) * 0.2) + ")"; c.fillRect(5 + (k * 29) % (w - 10), 4 + (k * 13) % (h - 8), 0.9, 0.9) }
                    path(); c.strokeStyle = m[0]; c.lineWidth = 3; c.stroke()
                    path(); c.strokeStyle = m[2]; c.lineWidth = 1.4; c.stroke()
                    c.save(); c.translate(-0.4, -0.4); path(); c.strokeStyle = m[4]; c.globalAlpha = 0.5; c.lineWidth = 0.6; c.stroke(); c.restore()
                    c.globalCompositeOperation = "source-atop"; c.fillStyle = "rgba(0,0,0," + (0.62 * (1 - hd.light)).toFixed(3) + ")"; c.fillRect(0, 0, w, h)
                }
            }
            Carved { id: ttl; anchors.centerIn: parent; text: hd.text; color: Qt.darker(metal === "gold" ? "#e6c886" : "#cfd3dc", 1 + 0.5 * (1 - hd.light)); size: 14; spacing: 1.5 }
        }
        Canvas {
            Layout.fillWidth: true; implicitHeight: 5
            onPaint: { const c = getContext("2d"), m = root.metalStops(metal); c.reset()
                let g = c.createLinearGradient(0, 0, width, 0); g.addColorStop(0, m[2]); g.addColorStop(1, "transparent")
                c.fillStyle = g; c.fillRect(0, 1, width, 2)
                g = c.createLinearGradient(0, 0, width, 0); g.addColorStop(0, m[4]); g.addColorStop(1, "transparent")
                c.fillStyle = g; c.fillRect(0, 1, width, 1)
                c.globalCompositeOperation = "source-atop"; c.fillStyle = "rgba(0,0,0," + (0.62 * (1 - hd.light)).toFixed(3) + ")"; c.fillRect(0, 0, width, height) }
        }
    }
    component Plate: Item {      // raised stone plate: darker body, lit top edge, shadow below
        property bool raised: true
        property real lit: 1
        Rectangle { anchors.fill: parent; anchors.topMargin: 2; radius: 4; color: Qt.rgba(0, 0, 0, raised ? 0.45 : 0) }   // drop shadow
        Rectangle { anchors.fill: parent; anchors.bottomMargin: 1; radius: 4
            gradient: Gradient { GradientStop { position: 0; color: raised ? Qt.rgba(1,1,1,0.07 * lit) : Qt.rgba(0,0,0,0.35) } GradientStop { position: 1; color: raised ? Qt.rgba(0,0,0,0.18) : Qt.rgba(0,0,0,0.15) } } }
        Rectangle { anchors.fill: parent; radius: 4; color: Qt.rgba(0, 0, 0, 0.25 * (1 - lit)) }   // gentle: low buttons stay readable
    }
    // painted wood inside the gilding: dark stained oak at rest, worn cobalt
    // paint when selected / hovered. Bevel: lit top lip, shaded bottom.
    component Wood: Item {
        id: wd
        property bool painted: false; property string size: "big"; property real lit: 1
        Image { anchors.fill: parent; anchors.margins: 2; source: root.here + "wood-" + wd.size + (wd.painted ? "-painted" : "") + ".png"; fillMode: Image.Stretch; smooth: true }
        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 } height: 1.5; color: Qt.rgba(1, 0.92, 0.8, 0.16) }
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 } height: 2; color: Qt.rgba(0, 0, 0, 0.45) }
        Rectangle { anchors.fill: parent; anchors.margins: 2; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 0.95, 0.85, 0.05) } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.25) } } }  // satin sheen
        Rectangle { anchors.fill: parent; anchors.margins: 2; color: Qt.rgba(0, 0, 0, 0.25 * (1 - wd.lit)) }
    }
    component Chip: Item {
        id: chip
        property string text; property bool on: false; property string metal: "gold"
        property bool printed: false
        property bool sigil: false
        property string mark: ""
        property real lit: 1
        Component.onCompleted: Qt.callLater(() => lit = root.lightAt(chip))   // after layout has placed it
        implicitWidth: 118; implicitHeight: 34
        property bool wood: false
        Plate { anchors.fill: parent; visible: !on && !chip.wood; lit: chip.lit }
        Wood { anchors.fill: parent; visible: chip.wood; painted: false; size: "chip"; lit: chip.lit }
        Wood { anchors.fill: parent; visible: chip.wood && chip.on; painted: true; size: "chip"; lit: chip.lit; opacity: root.t }
        Rectangle { anchors.fill: parent; visible: on && !chip.wood; radius: 4; border.color: "#08090d"; border.width: 1
            gradient: Gradient { GradientStop { position: 0; color: "#a9cdf0" } GradientStop { position: 0.45; color: "#6f9cc9" } GradientStop { position: 1; color: "#3f6894" } }
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 5; rightMargin: 5; topMargin: 2 } height: 2; radius: 1; color: Qt.rgba(1,1,1,0.45 * chip.lit) }
            Rectangle { anchors.fill: parent; radius: 4; color: Qt.rgba(0, 0, 0, 0.25 * (1 - chip.lit)) } }
        MetalRim { anchors.fill: parent; metal: parent.metal; r: 4; inset: 2; rimW: 1.1; ornate: false; opacity: on ? 1 : 0.7; light: chip.lit }
        SigilRing { visible: chip.sigil; anchors.fill: parent; anchors.margins: -pad; z: 2; inset: 4.5; rr: 2.5; sigil: chip.mark === "" ? 10 : 7; seed: 9; mark: chip.mark; progress: root.t }
        PrintedText { anchors.centerIn: parent; visible: chip.printed; text: chip.text; size: 15; smallcaps: true; spacing: 0.5; surface: "wood"; ink: chip.on ? "#ddd6c4" : "#b3ad9e" }
        Carved { visible: !chip.printed; anchors.centerIn: parent; text: parent.text
                 color: chip.wood ? (on ? "#e6e9f0" : Qt.darker("#b9bcc6", 1 + 0.2 * (1 - chip.lit))) : Qt.darker(on ? "#10182a" : "#a9acba", on ? 1 : 1 + 0.2 * (1 - chip.lit)); bold: on; size: 15 }
    }
    component Big: Item {
        id: big
        property string metal: "gold"; property string glyph; property string label; property string sub
        property bool printed: false
        property string rune: ""        // A | B | C on hover
        property bool crystal: false
        property string mark: ""
        property string trim: "simple"        // decided: plain rim on every button (wrapped/band kept as options)
        property bool wood: false
        property bool hover: false
        property real lit: 1
        Component.onCompleted: Qt.callLater(() => lit = root.lightAt(big))
        implicitWidth: 188; implicitHeight: 76
        Plate { anchors.fill: parent; lit: big.lit; visible: !big.wood }
        Wood { anchors.fill: parent; visible: big.wood; painted: false; size: "big"; lit: big.lit }
        Wood { anchors.fill: parent; visible: big.wood && big.hover; painted: true; size: "big"; lit: big.lit; opacity: root.t }   // paint comes in with the light
        HoverWash { visible: big.rune !== "" && big.rune !== "D"; x: -60; y: -50; width: parent.width + 120; height: parent.height + 100
                    cx: big.rune === "B" ? 60 + 40 : big.rune === "C" ? 60 + 2 : width / 2; cy: height / 2; r: big.rune === "A" ? 150 : 95 }
        RimLight { anchors.fill: parent; z: 0; inset: 4.5; r: 4; glow: big.crystal && big.hover ? root.t : 0
                   srcX: bigCrystal.x + bigCrystal.parent.x + bigCrystal.width / 2; srcY: height / 2 }
        RuneBand { visible: big.rune === "A"; anchors.fill: parent; z: 2 }
        SigilRing { visible: big.rune === "D" && !big.crystal; anchors.fill: parent; anchors.margins: -pad; z: 2; inset: 7; sigil: big.mark === "" ? 14 : 9; seed: 3; mark: big.mark; progress: root.t }
        RuneCircle { visible: big.rune === "B"; z: 2; x: 40 - width / 2; anchors.verticalCenter: parent.verticalCenter }
        MetalRim { anchors.fill: parent; metal: parent.metal; r: 5; inset: 2.5; rimW: 1.5; ornate: false; light: big.lit; style: big.trim }
        RuneSeal { visible: big.rune === "C"; z: 3; x: -9; anchors.verticalCenter: parent.verticalCenter }
        Row {
            anchors.centerIn: parent; spacing: 12
            SymbolCrystal { id: bigCrystal; visible: big.crystal; glyph: big.glyph; glow: big.hover ? root.t : 0; d: 36; seed: big.hover ? 4 : 9; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: !big.crystal; text: parent.parent.glyph; color: big.printed ? "#cfc8b6" : Qt.darker("#a8c6e6", 1 + 0.2 * (1 - big.lit)); opacity: big.printed ? 0.85 : 1
                   font { family: root.font; pixelSize: 26 }
                   style: big.printed ? Text.Normal : Text.Raised; styleColor: Qt.rgba(0,0,0,0.7)
                   anchors.verticalCenter: parent.verticalCenter }
            Column {
                visible: big.printed
                spacing: 1
                PrintedText { text: big.label; size: 17; smallcaps: true; spacing: 0.6; surface: "wood"; ink: "#ddd6c4" }
                PrintedText { text: big.sub; size: 13; italic: true; surface: "wood"; ink: "#a8a293" }
            }
            Column {
                visible: !big.printed
                Carved { text: label; color: Qt.darker(metal === "gold" ? "#f1e5ac" : "#eef0f4", 1 + 0.2 * (1 - big.lit)); size: 16 }
                Carved { text: sub; color: "#9a9dab"; size: 13; bold: false }
            }
        }
    }
    component Panel: Item {
        id: p
        property string metal: "gold"
        property bool crystal: false
        property string mark: ""
        property string rune: ""
        property bool printed: false
        property bool wood: false
        width: 470; height: 540
        Image { anchors.fill: parent; source: root.here + "slab.png"; fillMode: Image.Pad; horizontalAlignment: Image.AlignRight; verticalAlignment: Image.AlignBottom }
        MetalRim { anchors.fill: parent; anchors.margins: -12; metal: p.metal; broken: true; inset: 16 }
        ColumnLayout {
            anchors { fill: parent; margins: 30; topMargin: 34 }
            spacing: 16
            Header { Layout.fillWidth: true; text: "CAPTURE"; metal: p.metal; visible: !p.printed }
            PrintHeader { Layout.fillWidth: true; text: "CAPTURE"; visible: p.printed }
            RowLayout { spacing: 8; Chip { text: "region"; on: true; metal: p.metal; wood: p.wood; printed: p.printed; sigil: p.rune === "D"; mark: p.mark } Chip { text: "window"; metal: p.metal; wood: p.wood; printed: p.printed } Chip { text: "screen"; metal: p.metal; wood: p.wood; printed: p.printed } }
            RowLayout { spacing: 14; Big { glyph: "\uf030"; label: "Screenshot"; sub: "→ clipboard"; metal: p.metal; wood: p.wood; hover: p.wood; printed: p.printed; rune: p.rune; mark: p.mark; crystal: p.crystal } Big { glyph: "\uf03d"; label: "Record"; sub: "no audio"; metal: p.metal; wood: p.wood; printed: p.printed; crystal: p.crystal } }
            // inks in use: the existing colour tokens, printed
            Column {
                visible: p.printed; spacing: 3
                Row { spacing: 10
                    PrintedText { text: "battery"; size: 14; ink: root.ink.textDim; italic: true }
                    PrintedText { text: "12% · plug in soon"; size: 14; ink: root.ink.criticalText } }
                Row { spacing: 10
                    PrintedText { text: "recording"; size: 14; ink: root.ink.textDim; italic: true }
                    PrintedText { text: "00:42 · desktop audio"; size: 14; ink: root.ink.accentText } }
                Row { spacing: 10
                    PrintedText { text: "uptime"; size: 14; ink: root.ink.textDim; italic: true }
                    PrintedText { text: "13h 22m"; size: 14; ink: root.ink.textBright } }
            }
            Header { Layout.fillWidth: true; text: "NETWORKS"; metal: p.metal; visible: !p.printed }
            PrintHeader { Layout.fillWidth: true; text: "NETWORKS"; visible: p.printed }
            Item {
                Layout.fillWidth: true; implicitHeight: 126
                Plate { anchors.fill: parent; raised: false }
                Column {
                    anchors { fill: parent; margins: 10 }
                    spacing: 4
                    Repeater {
                        model: [["sorryiroutedyou", true], ["Black Velvet", false], ["Camelia", false]]
                        RowLayout {
                            width: parent.width; height: 32
                            Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; border.color: modelData[1] ? "#08090d" : "#5a5c70"; border.width: 1
                                        color: modelData[1] ? "#7fa6cf" : "transparent" }
                            Text { visible: !p.printed; Layout.fillWidth: true; text: modelData[0]; color: modelData[1] ? "white" : "#d0d2dc"; font { family: root.font; pixelSize: 16; bold: modelData[1] } }
                            PrintedText { visible: p.printed; text: modelData[0]; size: 16; ink: modelData[1] ? root.ink.accentText : root.ink.textMain }
                            Item { visible: p.printed; Layout.fillWidth: true }
                            Text { visible: !p.printed; text: "5G"; color: "#8a8a8a"; font { family: root.font; pixelSize: 14 } }
                            PrintedText { visible: p.printed; text: "5G"; size: 14; italic: true; ink: root.ink.textDim }
                        }
                    }
                }
            }
        }
    }
    Row {
        x: 25; y: 30; spacing: 30
        Panel { metal: "silver"; wood: true; printed: true; rune: "D"; mark: "loop"; crystal: true }
    }
    // demo timeline at 60fps: rest 12f, kindle 18f (ease-out), hold 36f, fade 10f, rest 14f
    readonly property var timeline: (function () {
        const out = []
        for (let i = 0; i < 12; i++) out.push(0)
        for (let i = 1; i <= 18; i++) { const x = i / 18; out.push(1 - Math.pow(1 - x, 3)) }
        for (let i = 0; i < 36; i++) out.push(1)
        for (let i = 1; i <= 10; i++) out.push(1 - i / 10)
        for (let i = 0; i < 14; i++) out.push(0)
        return out })()
    property int frame: 0
    Timer {
        interval: 140; running: true; repeat: true
        onTriggered: {
            if (root.frame >= root.timeline.length) { running = false; quitT.start(); return }
            root.t = root.timeline[root.frame]
            const f = root.frame
            Qt.callLater(() => root.contentItem.grabToImage(r => r.saveToFile("/tmp/claude-1000/s/181442338160/scratchpad/lab/crystal2/frames/f" + String(f).padStart(3, "0") + ".png")))
            root.frame++
        }
    }
    Timer { id: quitT; interval: 600; onTriggered: Qt.quit() }
}
