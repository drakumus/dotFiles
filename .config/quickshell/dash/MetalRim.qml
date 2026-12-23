// Forged rim of the crafted theme (design/locked-2026-12-21): outer bead, groove, inner band, cast shadow,
// tarnish, brass rivets; `broken` tears it at the bottom-right where the slab is chipped; `ornate` adds the
// corner guard and clasps (the panel); without it, it is the plain slim rim of buttons and boxes.
import QtQuick

Canvas {
    id: cv
    property real r: 7; property real inset: 4
    property bool broken: false; property bool ornate: true; property real rimW: 3
    property int seed: 3
    property bool evenLight: false   // the panel's rim: no baked light from the upper left (the tab crystal lights it)
    onPaint: {
        const c = getContext("2d"); c.reset()
        const m = Theme.metalStops, w = width, h = height, i = inset
        const b = Theme.brassStops()        // brass: rivets + hubs in both day and night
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
        // No light is painted into the rim: the open tab's crystal lights it. The panel's rim is only toned down evenly.
        function shadeByLight() {
            if (!evenLight) return
            c.save(); c.globalCompositeOperation = "source-atop"; c.fillStyle = "rgba(0,0,0,0.33)"; c.fillRect(0, 0, w, h); c.restore()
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
        if (!ornate) return                    // buttons and boxes: the plain slim rim, nothing more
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
