import QtQuick

// The Time tab's clock as an intricate timepiece (after the celestial clock reference).
// Every extra shows something real: minute pips lit to the minute, a 24 h ring with the daylight
// gilded and a travelling sun bead, a moon window with the real phase, a seconds GEAR that turns,
// a weekday dial and a date window. Gold by day, silver by night.
Window {
    id: root
    width: 1180; height: 520; visible: true; color: "#0c0d12"
    Image { anchors.fill: parent; source: "slab-sheet.png"; fillMode: Image.PreserveAspectCrop }
    FontLoader { id: glyph_; source: "Metamorphous-Regular.ttf"; onStatusChanged: if (status === FontLoader.Ready) { a.requestPaint(); b.requestPaint(); c.requestPaint(); d.requestPaint() } }
    readonly property string mono: "JetBrainsMono Nerd Font"

    component Timepiece: Canvas {
        id: tp
        property int hh: 13
        property int mm: 42
        property int ss: 17
        property int weekday: 1              // 0 = Monday
        property int date: 22
        property real moon: 0.42             // 0 new .. 0.5 full .. 1 new
        property real sunrise: 7 + 41 / 60   // hours
        property real sunset: 16 + 28 / 60
        readonly property bool day: (hh + mm / 60) >= sunrise && (hh + mm / 60) <= sunset
        height: width
        onPaint: {
            const c = getContext("2d"); c.reset()
            const k = width / 300; c.scale(k, k)
            const cx = 150, cy = 150, R = 140, TAU = Math.PI * 2
            const M = tp.day ? { hi: "#fff1c9", mid: "#cba65c", lo: "#5a4420", edge: "#1a1408" }
                             : { hi: "#f2f5fb", mid: "#8f99ad", lo: "#3a4050", edge: "#0b0d13" }
            const pt = (a, r) => [cx + Math.cos(a) * r, cy + Math.sin(a) * r]
            const clockA = f => f * TAU - Math.PI / 2                      // 0..1 round the dial, 0 at 12
            function ring(r, w, pal) {                                      // a forged ring
                c.lineCap = "butt"
                c.strokeStyle = pal.edge; c.lineWidth = w + 2.4; c.beginPath(); c.arc(cx, cy, r, 0, TAU); c.stroke()
                c.strokeStyle = pal.mid; c.lineWidth = w; c.beginPath(); c.arc(cx, cy, r, 0, TAU); c.stroke()
                c.strokeStyle = pal.lo; c.lineWidth = w * 0.45; c.beginPath(); c.arc(cx + 0.5, cy + 0.5, r + w * 0.2, 0.2, 2.2); c.stroke()
                c.strokeStyle = pal.hi; c.lineWidth = Math.max(0.8, w * 0.3); c.beginPath(); c.arc(cx - 0.4, cy - 0.4, r - w * 0.18, 3.3, 5.5); c.stroke()
            }
            function stud(x, y, r, pal) {
                c.beginPath(); c.arc(x, y, r + 0.8, 0, TAU); c.fillStyle = pal.edge; c.fill()
                const g = c.createRadialGradient(x - r * 0.4, y - r * 0.4, 0, x, y, r); g.addColorStop(0, pal.hi); g.addColorStop(0.55, pal.mid); g.addColorStop(1, pal.lo)
                c.beginPath(); c.arc(x, y, r, 0, TAU); c.fillStyle = g; c.fill()
            }
            function notch(a, r0, r1, lit, w) {
                const p0 = pt(a, r0), p1 = pt(a, r1)
                c.lineCap = "butt"
                c.strokeStyle = "rgba(210,222,245,0.26)"; c.lineWidth = w; c.beginPath(); c.moveTo(p0[0] + 0.7, p0[1] + 0.7); c.lineTo(p1[0] + 0.7, p1[1] + 0.7); c.stroke()
                c.strokeStyle = lit ? "#eef3fb" : "#05060a"; c.lineWidth = w; c.beginPath(); c.moveTo(p0[0], p0[1]); c.lineTo(p1[0], p1[1]); c.stroke()
            }
            function etched(txt, x, y, px, col) {                           // glowing etched glyphs
                c.font = px + "px '" + glyph_.name + "'"; c.textAlign = "center"; c.textBaseline = "middle"
                c.fillStyle = "rgba(220,232,255,0.07)"
                for (let i = 0; i < 8; i++) c.fillText(txt, x + Math.cos(i * 0.785) * 1.6, y + Math.sin(i * 0.785) * 1.6)
                c.fillStyle = "rgba(4,6,10,0.6)"; c.fillText(txt, x + 0.6, y + 0.7)
                c.fillStyle = col || "#f4f8ff"; c.fillText(txt, x, y)
            }
            function moonDisc(x, y, r, phase) {
                c.beginPath(); c.arc(x, y, r, 0, TAU); c.fillStyle = "#0b0f19"; c.fill()
                const kk = Math.cos(phase * TAU), wax = phase < 0.5
                const g = c.createRadialGradient(x - r * 0.3, y - r * 0.35, 0, x, y, r * 1.1); g.addColorStop(0, "#ffffff"); g.addColorStop(0.6, "#d5dcea"); g.addColorStop(1, "#8791a6")
                c.save(); c.beginPath(); c.arc(x, y, r, 0, TAU); c.clip()
                c.beginPath(); c.arc(x, y, r, -Math.PI / 2, Math.PI / 2, !wax)
                c.save(); c.translate(x, y); c.scale(Math.max(0.02, Math.abs(kk)), 1); c.arc(0, 0, r, Math.PI / 2, -Math.PI / 2, wax ? kk > 0 : kk < 0); c.restore()
                c.fillStyle = g; c.fill(); c.restore()
            }
            // ---- body: shadow, face, bezel ----
            c.beginPath(); c.arc(cx + 2, cy + 3, R + 3, 0, TAU); c.fillStyle = "rgba(0,0,0,0.5)"; c.fill()
            const face = c.createRadialGradient(cx - 30, cy - 40, 10, cx, cy, R); face.addColorStop(0, "#1b2238"); face.addColorStop(0.7, "#0e1220"); face.addColorStop(1, "#080a12")
            c.beginPath(); c.arc(cx, cy, R - 4, 0, TAU); c.fillStyle = face; c.fill()
            ring(R - 3, 7, M)
            for (let i = 0; i < 72; i++) { const p = pt(i * TAU / 72, R - 3); stud(p[0], p[1], 1.25, M) }             // beaded bezel
            // ---- minute track: 60 pips, lit up to the minute ----
            for (let i = 0; i < 60; i++) notch(clockA(i / 60), R - 11, R - (i % 5 === 0 ? 21 : 16), i <= tp.mm, i % 5 === 0 ? 1.8 : 1.1)
            ring(R - 24, 1.4, M)
            // ---- chapter ring: Roman numerals ----
            const rom = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
            for (let i = 0; i < 12; i++) { const p = pt(clockA(i / 12), R - 39); etched(rom[i], p[0], p[1], i % 3 === 0 ? 17 : 13.5) }
            ring(R - 54, 1.4, M)
            // ---- 24 h ring: daylight gilded, night dark, a sun bead travelling once a day (noon at the top) ----
            const r24 = R - 60, a24 = h => (h / 24) * TAU + Math.PI / 2                 // midnight at the bottom
            c.lineCap = "butt"
            c.strokeStyle = "#05060a"; c.lineWidth = 6.5; c.beginPath(); c.arc(cx, cy, r24, 0, TAU); c.stroke()
            c.strokeStyle = "#141a2a"; c.lineWidth = 4.6; c.beginPath(); c.arc(cx, cy, r24, 0, TAU); c.stroke()
            c.strokeStyle = "rgba(222,195,139,0.28)"; c.lineWidth = 7.5; c.beginPath(); c.arc(cx, cy, r24, a24(tp.sunrise), a24(tp.sunset)); c.stroke()
            c.strokeStyle = "#dec38b"; c.lineWidth = 3.4; c.beginPath(); c.arc(cx, cy, r24, a24(tp.sunrise), a24(tp.sunset)); c.stroke()
            for (let h = 0; h < 24; h++) notch(a24(h), r24 - 2.3, r24 + 2.3, false, 0.8)
            ring(R - 66, 1.2, M)
            { const p = pt(a24(tp.hh + tp.mm / 60), r24)
              if (tp.day) { const g = c.createRadialGradient(p[0], p[1], 0, p[0], p[1], 11); g.addColorStop(0, "rgba(255,225,160,0.6)"); g.addColorStop(1, "rgba(255,200,120,0)"); c.fillStyle = g; c.fillRect(p[0] - 12, p[1] - 12, 24, 24) }
              stud(p[0], p[1], 3.6, tp.day ? { hi: "#fff6da", mid: "#e8c987", lo: "#8a6a2c", edge: "#1a1408" } : { hi: "#ffffff", mid: "#cdd5e4", lo: "#6d778c", edge: "#06070b" }) }
            // ---- inner face: a celestial grid, a few stars ----
            const RF = R - 69
            c.lineWidth = 0.6
            for (const rr of [RF * 0.36, RF * 0.68, RF * 0.97]) { c.strokeStyle = "rgba(150,170,215,0.20)"; c.beginPath(); c.arc(cx, cy, rr, 0, TAU); c.stroke() }
            for (let i = 0; i < 12; i++) { const p0 = pt(i * TAU / 12 + 0.26, RF * 0.16), p1 = pt(i * TAU / 12 + 0.26, RF * 0.97)
                c.strokeStyle = "rgba(150,170,215,0.13)"; c.beginPath(); c.moveTo(p0[0], p0[1]); c.lineTo(p1[0], p1[1]); c.stroke() }
            let sd = 7
            for (let i = 0; i < 26; i++) { sd = (sd * 1103515245 + 12345) & 0x7fffffff; const a = (sd % 6283) / 1000; sd = (sd * 1103515245 + 12345) & 0x7fffffff; const rr = (0.2 + (sd % 760) / 1000) * RF
                const p = pt(a, rr); c.beginPath(); c.arc(p[0], p[1], i % 6 === 0 ? 1.1 : 0.6, 0, TAU); c.fillStyle = i % 6 === 0 ? "rgba(240,246,255,0.9)" : "rgba(200,215,245,0.55)"; c.fill() }
            // ---- moon window at 12 ----
            { const p = pt(clockA(0), RF * 0.56); c.beginPath(); c.arc(p[0], p[1], 13.6, 0, TAU); c.fillStyle = M.edge; c.fill()
              c.beginPath(); c.arc(p[0], p[1], 12.6, 0, TAU); c.fillStyle = M.mid; c.fill()
              c.beginPath(); c.arc(p[0] - 0.4, p[1] - 0.4, 12.2, 3.3, 5.4); c.strokeStyle = M.hi; c.lineWidth = 1; c.stroke()
              moonDisc(p[0], p[1], 10.4, tp.moon) }
            // ---- seconds gear at 6: it turns; a small crystal on its rim marks the second ----
            { const p = pt(clockA(0.5), RF * 0.56), gr = 15, teeth = 20, rot = (tp.ss / 60) * TAU
              c.beginPath()
              for (let i = 0; i < teeth * 2; i++) { const a = rot + i * Math.PI / teeth, rr = i % 2 ? gr : gr - 3.2
                  const a0 = a - Math.PI / teeth * 0.32, a1 = a + Math.PI / teeth * 0.32
                  c.lineTo(p[0] + Math.cos(a0) * rr, p[1] + Math.sin(a0) * rr); c.lineTo(p[0] + Math.cos(a1) * rr, p[1] + Math.sin(a1) * rr) }
              c.closePath(); c.fillStyle = M.edge; c.fill()
              const g = c.createRadialGradient(p[0] - 5, p[1] - 6, 0, p[0], p[1], gr); g.addColorStop(0, M.hi); g.addColorStop(0.5, M.mid); g.addColorStop(1, M.lo)
              c.save(); c.translate(p[0], p[1]); c.scale(0.92, 0.92); c.translate(-p[0], -p[1]); c.fillStyle = g; c.fill(); c.restore()
              c.beginPath(); c.arc(p[0], p[1], gr - 6.2, 0, TAU); c.fillStyle = "#0b0f19"; c.fill()
              for (let i = 0; i < 5; i++) { const a = rot + i * TAU / 5; c.strokeStyle = M.mid; c.lineWidth = 2; c.beginPath(); c.moveTo(p[0], p[1]); c.lineTo(p[0] + Math.cos(a) * (gr - 5), p[1] + Math.sin(a) * (gr - 5)); c.stroke() }
              stud(p[0], p[1], 2.6, M)
              const m = [p[0] + Math.cos(rot - Math.PI / 2) * (gr - 4.6), p[1] + Math.sin(rot - Math.PI / 2) * (gr - 4.6)]
              c.beginPath(); c.arc(m[0], m[1], 3.6, 0, TAU); c.fillStyle = "rgba(60,140,255,0.35)"; c.fill()
              const cg = c.createRadialGradient(m[0] - 0.6, m[1] - 0.7, 0, m[0], m[1], 2.2); cg.addColorStop(0, "#ffffff"); cg.addColorStop(0.5, "#9fd6ff"); cg.addColorStop(1, "#1f4f9c")
              c.beginPath(); c.arc(m[0], m[1], 2.2, 0, TAU); c.fillStyle = cg; c.fill() }
            // ---- weekday dial at 9: seven pips, a pointer to today ----
            { const p = pt(clockA(0.75), RF * 0.56), wr = 12
              c.beginPath(); c.arc(p[0], p[1], wr + 2.2, 0, TAU); c.fillStyle = "#05060a"; c.fill()
              c.beginPath(); c.arc(p[0], p[1], wr + 1.2, 0, TAU); c.fillStyle = "#0e1322"; c.fill()
              c.strokeStyle = M.mid; c.lineWidth = 1; c.beginPath(); c.arc(p[0], p[1], wr + 1.6, 0, TAU); c.stroke()
              for (let i = 0; i < 7; i++) { const a = clockA(i / 7); c.beginPath(); c.arc(p[0] + Math.cos(a) * (wr - 2.4), p[1] + Math.sin(a) * (wr - 2.4), i === tp.weekday ? 1.7 : 1.0, 0, TAU); c.fillStyle = i === tp.weekday ? "#f4f8ff" : (i > 4 ? "#6a7389" : "#39415a"); c.fill() }
              const a = clockA(tp.weekday / 7); c.strokeStyle = M.hi; c.lineWidth = 1.4; c.lineCap = "round"; c.beginPath(); c.moveTo(p[0], p[1]); c.lineTo(p[0] + Math.cos(a) * (wr - 5.2), p[1] + Math.sin(a) * (wr - 5.2)); c.stroke()
              stud(p[0], p[1], 1.7, M) }
            // ---- date window at 3 ----
            { const p = pt(clockA(0.25), RF * 0.56)
              c.fillStyle = M.edge; c.fillRect(p[0] - 13.2, p[1] - 10.2, 26.4, 20.4)
              c.fillStyle = M.mid; c.fillRect(p[0] - 12.2, p[1] - 9.2, 24.4, 18.4)
              c.fillStyle = "#0b0f19"; c.fillRect(p[0] - 10.4, p[1] - 7.4, 20.8, 14.8)
              etched(String(tp.date), p[0], p[1] + 0.5, 13) }
            // ---- hands ----
            function hand(a, len, tail, w, pierced) {
                c.save(); c.translate(cx, cy); c.rotate(a + Math.PI / 2)
                const shape = () => { c.beginPath(); c.moveTo(-w * 0.5, tail); c.lineTo(-w * 0.5, -len * 0.50); c.quadraticCurveTo(-w * 2.3, -len * 0.64, -w * 0.3, -len * 0.84)
                    c.lineTo(0, -len); c.lineTo(w * 0.3, -len * 0.84); c.quadraticCurveTo(w * 2.3, -len * 0.64, w * 0.5, -len * 0.50); c.lineTo(w * 0.5, tail); c.closePath() }
                c.save(); c.translate(1.6, 2.2); shape(); c.fillStyle = "rgba(0,0,0,0.45)"; c.fill(); c.restore()
                shape(); c.fillStyle = M.edge; c.fill()
                c.save(); c.scale(0.86, 0.985); const g = c.createLinearGradient(-w * 2, 0, w * 2, 0); g.addColorStop(0, M.hi); g.addColorStop(0.5, M.mid); g.addColorStop(1, M.lo); shape(); c.fillStyle = g; c.fill(); c.restore()
                if (pierced) { c.beginPath(); c.moveTo(0, -len * 0.56); c.quadraticCurveTo(-w * 1.15, -len * 0.65, 0, -len * 0.78); c.quadraticCurveTo(w * 1.15, -len * 0.65, 0, -len * 0.56); c.fillStyle = "#0a0d16"; c.fill() }
                c.restore()
            }
            hand(clockA(((tp.hh % 12) + tp.mm / 60) / 12), RF * 0.62 + 20, 14, 5.2, true)
            hand(clockA((tp.mm + tp.ss / 60) / 60), R - 27, 20, 3.6, true)
            { const a = clockA(tp.ss / 60), p0 = pt(a + Math.PI, 22), p1 = pt(a, R - 14)                            // the second hand: a line of light
              c.lineCap = "round"
              for (const [w, col] of [[7, "rgba(60,140,255,0.12)"], [3.6, "rgba(60,140,255,0.30)"], [1.5, "#8fd0ff"], [0.6, "#f2faff"]]) { c.strokeStyle = col; c.lineWidth = w; c.beginPath(); c.moveTo(p0[0], p0[1]); c.lineTo(p1[0], p1[1]); c.stroke() } }
            // ---- hub: a small sunburst ----
            c.beginPath(); for (let i = 0; i < 24; i++) { const p = pt(i * TAU / 24, i % 2 ? 6.2 : 10.5); i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1]) } c.closePath(); c.fillStyle = M.edge; c.fill()
            c.beginPath(); for (let i = 0; i < 24; i++) { const p = pt(i * TAU / 24, i % 2 ? 5.4 : 9.4); i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1]) } c.closePath(); c.fillStyle = M.mid; c.fill()
            stud(cx, cy, 4.2, M)
        }
    }

    Text { x: 24; y: 12; text: "TIMEPIECE — day (gold) at 13:42:17, Tue 22"; color: "#8f8a7c"; font { family: root.mono; pixelSize: 13 } }
    Timepiece { id: a; x: 30; y: 40; width: 440 }
    Text { x: 520; y: 12; text: "night (silver) at 21:10:48"; color: "#8f8a7c"; font { family: root.mono; pixelSize: 13 } }
    Timepiece { id: b; x: 520; y: 40; width: 300; hh: 21; mm: 10; ss: 48 }
    Text { x: 870; y: 12; text: "at 160 px and 110 px"; color: "#8f8a7c"; font { family: root.mono; pixelSize: 13 } }
    Timepiece { id: c; x: 870; y: 40; width: 160 }
    Timepiece { id: d; x: 1050; y: 40; width: 110; hh: 21; mm: 10; ss: 48 }
    Timer { interval: 1800; running: true; onTriggered: root.contentItem.grabToImage(r => { r.saveToFile("/home/zoci/.config/quickshell/dash/design/infographics/clock.png"); Qt.quit() }) }
}
