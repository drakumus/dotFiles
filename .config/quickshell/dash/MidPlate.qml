// The middle of the bar: the workspaces. A forged, pierced steel plate (design/bar3d/midplate.py) carries the gold
// pips and the frame round the current one; it is held between the two stones by magic. A steel knob is set
// into each stone's end (CraftedBar draws it, under the stone), and a band of runes floats round it (RuneBand.qml), one
// rune per workspace, the current one in front. A line of light runs from the knob's tip and parts into a
// half-clear V whose sides run into the plate's horn tips. When a workspace is made or removed the plate slides to
// its new length, the line and the V come apart into strands and settle again, and the bands spin and are knocked.
// Otherwise nothing here moves or repaints.
// By day there are no knobs, line, V or runes, and no light at rest. The heads of Ornstein's spears stand in the stones' ends.
// A workspace made: lightning strikes from both spears and meets at the middle of the plate. One closed: the plate's charge
// runs back out into the spears (Bolt.qml). A move between two: a streak of lightning along the pips' line rides with the frame (Zap.qml).
import QtQuick
import QtQuick.Effects

Item {
    id: mid
    property var workspaces: []            // [{ id }] in order
    property int activeWorkspace: 0
    property real leftEnd: 0               // x where the left stone ends, and where the right one starts
    property real rightEnd: width
    signal picked(int id)

    readonly property var shown: workspaces.slice(0, 10)                       // the plate is rendered long enough for ten
    readonly property int n: Math.max(1, shown.length)
    readonly property real pitch: 36                                           // one station per workspace (the plate's seats are cut to this)
    readonly property real cy: Dims.crystalY
    readonly property int moveMs: 200              // as long as Hyprland takes to change workspace (workspacesOut: speed 1.94 = 194 ms)
    property real half: n * pitch / 2 + 46.5       // centre to horn tip; the render's ends are 46.5 px beyond the stations
    property real strand: 0                        // 0 = line and V, 1 = strands
    property real lit: 0.35                        // how bright the magic is; flares when the workspaces change
    readonly property int selIndex: { for (let i = 0; i < shown.length; i++) if (shown[i].id === activeWorkspace) return i; return -1 }
    property real selPos: Math.max(0, selIndex)    // where the frame is, in stations; it travels at the plate's pace
    property bool ready: false
    Behavior on half { enabled: mid.ready; NumberAnimation { duration: mid.moveMs; easing.type: Easing.InOutCubic } }
    Behavior on selPos { enabled: mid.ready; NumberAnimation { duration: mid.moveMs; easing.type: Easing.InOutCubic } }
    property bool shrinking: false                 // the last change took a workspace away: the V is pushed in rather than drawn out
    property int lastN: n
    onNChanged: { shrinking = n < lastN; lastN = n; if (ready) { shift.restart(); if (Theme.day) settle.restart(); spin = shrinking ? -1 : 1; knock.restart(); Qt.callLater(roll) } }
    SequentialAnimation { id: shift
        ParallelAnimation {
            NumberAnimation { target: mid; property: "strand"; to: 1; duration: 100; easing.type: Easing.InOutSine }
            NumberAnimation { target: mid; property: "lit"; to: 1; duration: 100 } }
        PauseAnimation { duration: mid.moveMs - 100 }                                   // the strands are out for as long as the plate is moving
        ParallelAnimation {
            NumberAnimation { target: mid; property: "strand"; to: 0; duration: 450; easing.type: Easing.InOutSine }
            NumberAnimation { target: mid; property: "lit"; to: 0.35; duration: 550; easing.type: Easing.InOutSine } } }
    // The band of runes on each stone's knob has a rune for every workspace (1 .. 10). It rolls to bring the current
    // workspace's rune to the front; when a workspace is added or taken away it also spins a whole turn (one way for
    // added, the other for taken away) and is knocked along its knob: toward the stone when the plate grows toward it,
    // toward the plate when the plate draws back.
    property url frameSource: Theme.day ? "bar/pip-frame-3d-v3.png" : "bar/pip-frame-silver-v3.png"
    property real frameShadow: 1      // how dark the frame's shadow on the plate is (0 = none)
    property real thread: 2.2     // how thick the resting line and the V's sides are drawn (was 1.1)
    property real turn: 0.05                       // turns; rune i is in front at (i + 0.5) / 10
    property real kick: 0                          // -1 = knocked toward the plate, 1 = toward the stone
    property real spin: 0                          // whole turns still owed to the next roll
    function roll() {
        const i = ((activeWorkspace - 1) % 10 + 10) % 10, front = (i + 0.5) / 10
        let dt = front - (turn - Math.floor(turn)); dt -= Math.round(dt)                // the short way round
        if (!ready) { turn = front; spin = 0; return }
        rollAnim.stop(); rollAnim.to = turn + dt + spin; rollAnim.duration = spin ? 650 : moveMs; spin = 0; rollAnim.start() }
    NumberAnimation { id: rollAnim; target: mid; property: "turn"; easing.type: Easing.OutCubic }
    SequentialAnimation { id: knock
        NumberAnimation { target: mid; property: "kick"; to: mid.shrinking ? -1 : 1; duration: 90; easing.type: Easing.OutQuad }
        NumberAnimation { target: mid; property: "kick"; to: 0; duration: 560; easing.type: Easing.OutElastic; easing.amplitude: 1.1; easing.period: 0.45 } }
    onActiveWorkspaceChanged: { Qt.callLater(roll); if (ready && Theme.day) settle.restart() }
    Component.onCompleted: { roll(); wasIds = workspaces.map(w => w.id); wasSel = selIndex; ready = true }
    onHalfChanged: magic.requestPaint()
    onStrandChanged: magic.requestPaint()
    onLitChanged: magic.requestPaint()
    onLeftEndChanged: magic.requestPaint()
    onRightEndChanged: magic.requestPaint()

    // By day (see the top). Hyprland reports a move and the workspace it makes or closes one after the other, so what happened is
    // read a moment later, from the plate as it was and as it is.
    // One made and another closed at once (leaving an empty workspace for a new one): both play, as one swing. The plate's charge
    // runs out into the spears, and as it reaches them they strike back.
    property var wasIds: []
    property int wasSel: -1
    readonly property int swingMs: 330             // from the closing's start to the making's: the first bolts are just arriving
    Timer { id: settle; interval: 25; onTriggered: {
        const ids = mid.workspaces.map(w => w.id), made = mid.wasIds.length > 0 && ids.some(i => !mid.wasIds.includes(i)), closed = mid.wasIds.some(i => !ids.includes(i))
        const a = mid.wasSel, b = mid.selIndex, s = 1 + Math.floor(Math.random() * 400); mid.wasIds = ids; mid.wasSel = b
        const now = Date.now()
        if (made || closed) zap.stop()
        if (closed) { boltOut.strike(true, s); sparksOut.strike(true, s); mid.outAt = now
            if (!made && now - mid.inAt < 200) { bolt.stop(); sparks.stop(); mid.strikeSoon() } }      // reported a little after the making: that waits its turn after all
        if (made) mid.strikeSoon()
        else if (!closed && a >= 0 && b >= 0 && a !== b) zap.go(mid.pipX(a), mid.pipX(b), s) } }
    property real outAt: 0                         // when the last closing and making began
    property real inAt: 0
    function strikeSoon() { const wait = outAt + swingMs - Date.now(); if (wait > 0) { swing.interval = wait; swing.restart() } else { swing.stop(); strikeIn() } }
    Timer { id: swing; onTriggered: mid.strikeIn() }
    function strikeIn() { const s = 1 + Math.floor(Math.random() * 400); inAt = Date.now(); bolt.strike(false, s); sparks.strike(false, s) }
    function pipX(i) { return width / 2 + (i + 0.5 - n / 2) * pitch - zap.x }
    property real hold: -1                         // testing: >= 0 freezes the effect there
    property int holdKind: 0                       // ...0 made, 1 closed, 2 moved (from pip 1 to pip `selIndex`), 3 closed and made at once
    onHoldChanged: if (hold >= 0) { const ms = hold * (holdKind === 3 ? swingMs + bolt.dur : bolt.dur), at = m => Math.max(0, Math.min(1, m / bolt.dur))
        for (const b of [bolt, sparks]) { b.seed = 7; b.t = holdKind === 0 ? at(ms) : holdKind === 3 ? at(ms - swingMs) : 1 }
        for (const b of [boltOut, sparksOut]) { b.seed = 21; b.undo = 1; b.t = holdKind === 1 || holdKind === 3 ? at(ms) : 1 }
        if (holdKind === 2) { zap.xa = Qt.binding(() => pipX(0)); zap.xb = Qt.binding(() => pipX(selIndex)); zap.seed = 7; zap.t = hold } }
    Bolt { id: bolt; anchors.fill: parent; visible: Theme.day; cy: mid.cy; xl: mid.leftEnd + 2; xr: mid.rightEnd - 4.5; xm: mid.width / 2; plate: mid.half }          // a workspace made
    Bolt { id: boltOut; anchors.fill: parent; visible: Theme.day; cy: mid.cy; xl: bolt.xl; xr: bolt.xr; xm: bolt.xm; plate: mid.half }      // one closed
    Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint(); id: magic; anchors.fill: parent; visible: !Theme.day
        onPaint: { const c = getContext("2d"); c.reset()
            const cx = width / 2, cy = mid.cy, k = mid.lit, s = mid.strand, yt = 24
            const bright = 0.4 + 0.6 * k, lerp = (a, b, t) => a + (b - a) * t
            const glow = (path, core, m) => { c.lineCap = "round"
                // At rest: a glow, a tighter glow and the pale core. While lit up (hot: 0 at rest, 1 at full) the glows
                // strengthen, a wide haze comes up round them and a white-hot centre runs down the core.
                const hot = Math.max(0, (k - 0.35) / 0.65)
                for (const [w, a, col] of [[core + 14, 0.06 * hot, "50,120,255,"], [core + 9, 0.07 + 0.05 * hot, "60,140,255,"], [core + 4, 0.16 + 0.12 * hot, "70,150,255,"], [core, 0.9 + 0.1 * hot, "170,218,255,"], [core * 0.45, 1.5 * hot, "240,248,255,"]]) {
                    if (a <= 0) continue
                    c.strokeStyle = Theme.lc("rgba(" + col + Math.min(1, a * m * bright) + ")"); c.lineWidth = w; path(); c.stroke() } }
            let side = 0
            for (const [xe, xp, dir] of [[mid.leftEnd - 3, cx - mid.half, 1], [mid.rightEnd + 3, cx + mid.half, -1]]) {
                // From the tip of the stone's knob to the plate. At rest: one line that parts into a V whose two sides run into the horn
                // tips, with a thin veil of light between them. Changing: fine strands that arch out and land along the
                // plate's whole end. It is one set of strands throughout. Each has a place at rest ON one of the V's two
                // sides (the upper ones on the upper side, the lower on the lower): to settle, its foot slides along the
                // crescent to the horn tip, its arch flattens onto the side and its root zips up into the shared line.
                // A side grows brighter as strands arrive on it, and the veil is whatever lies between the two outermost
                // strands, so the still picture is what the strands turn into, not something faded in over them.
                // When a workspace is taken away the plate's end draws back, and the strands' other pose is used instead:
                // the V is pushed in toward the plate -- the line runs on almost to the plate and the two sides are
                // squeezed toward the centre line -- and it comes apart into its threads, spread over the plate's end.
                const x0 = xe + 41 * dir, L = (xp - x0) * dir, xf = xp - Math.min(62, L * 0.6) * dir
                const cres = u => xp + dir * 16 * (1 - Math.pow(Math.abs(u), 2.4))                  // the plate's end at height u (-1 top .. 1 bottom)
                let sd = 7 + side * 40; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647
                let sd2 = 91 + side * 17; const rnd2 = () => (sd2 = (sd2 * 16807) % 2147483647) / 2147483647
                const N = 16, st = [], push = mid.shrinking, xk = xp - Math.min(30, L * 0.3) * dir          // pushed in, the threads part this close to the plate
                for (let i = 0; i < N; i++) { const u = (i / (N - 1)) * 2 - 1, sy = u < 0 ? -1 : 1
                    const a1 = 0.25 + 0.5 * rnd(), w = 0.5 + 0.6 * rnd(), far = 0.45 + 0.3 * rnd(), lift = u * (10 + 9 * rnd()) + (rnd() - 0.5) * 7, j = (rnd() - 0.5) * 5, back = Math.min(70 + 40 * rnd(), L * 0.5)
                    let lag = rnd(); if (i === 0 || i === N - 1) lag = 0.15                           // the outermost two lead the way home: they carry the veil
                    // each strand keeps its own time. p: 0 = at rest on its side of the V, 1 = out on its arch
                    const q = Math.max(0, Math.min(1, s * 1.5 - lag * 0.5)), pp = q * q * (3 - 2 * q), ue = lerp(sy, u, pp)
                    const r1 = rnd2(), r2 = rnd2()
                    st.push(push ? { i: i, a1: a1, w: w, p: pp, ue: ue, xj: lerp(xf, xk, pp),
                        c1x: lerp(xf + 30 * dir, xk + (9 + 5 * r1) * dir, pp), c1y: lerp(cy, cy + j * 0.5, pp),
                        c2x: lerp(xp - 5 * dir, cres(u) - (9 + 7 * r2) * dir, pp), c2y: lerp(cy + sy * 6, cy + u * yt * 0.30 + (r1 - 0.5) * 3, pp),
                        ex: cres(ue), ey: cy + ue * (yt - 0.5 * pp) }
                    : { i: i, a1: a1, w: w, p: pp, ue: ue, xj: lerp(xf, x0, pp),
                        c1x: lerp(xf + 30 * dir, x0 + L * far * dir, pp), c1y: lerp(cy, cy + j, pp),
                        c2x: lerp(xp - 5 * dir, cres(u) - back * dir, pp), c2y: lerp(cy + sy * 6, cy + lift * 1.25, pp),
                        ex: cres(ue), ey: cy + ue * (yt - 0.5 * pp) }) }
                const trace = o => { c.moveTo(x0, cy); c.lineTo(o.xj, cy); c.bezierCurveTo(o.c1x, o.c1y, o.c2x, o.c2y, o.ex, o.ey) }
                let home = 0, arrived = [0, 0]
                for (const o of st) { home += (1 - o.p) / N; arrived[o.i < N / 2 ? 0 : 1] += Math.max(0, 1 - o.p / 0.3) / (N / 2) }
                // the veil: between the two outermost strands, its mouth along the plate's crescent
                const A = st[0], B = st[N - 1], veil = push ? 0.45 + 0.55 * home * home : home * home      // pushed in, the veil stays: it is squeezed, not gone
                const g = c.createLinearGradient(xf, 0, xp + 16 * dir, 0); g.addColorStop(0, Theme.lc("rgba(120,180,255,0)")); g.addColorStop(0.4, Theme.lc("rgba(110,170,255," + 0.30 * veil + ")")); g.addColorStop(1, Theme.lc("rgba(70,130,255," + 0.15 * veil + ")"))
                c.fillStyle = g; c.beginPath(); c.moveTo(A.xj, cy); c.bezierCurveTo(A.c1x, A.c1y, A.c2x, A.c2y, A.ex, A.ey)
                for (let m = 1; m < 20; m++) { const u = lerp(A.ue, B.ue, m / 20); c.lineTo(cres(u), cy + u * yt) }
                c.lineTo(B.ex, B.ey); c.bezierCurveTo(B.c2x, B.c2y, B.c1x, B.c1y, B.xj, cy); c.closePath(); c.fill()
                // the V's two sides, each as bright as the share of its strands that have come home to it
                const sideTo = sy => c.bezierCurveTo(xf + 30 * dir, cy, xp - 5 * dir, cy + sy * 6, xp, cy + sy * yt)
                for (const sy of [-1, 1]) { const m = arrived[sy < 0 ? 0 : 1]; if (m > 0) glow(() => { c.beginPath(); c.moveTo(x0, cy); c.lineTo(xf, cy); sideTo(sy) }, mid.thread, 0.62 * m) }
                if (s > 0) { c.lineCap = "round"
                    for (const o of st) { const al = Math.min(1, o.p * 3.4)                          // a strand only gives up its own light as it lies down on the side
                        if (al <= 0) continue
                        c.beginPath(); trace(o)
                        c.strokeStyle = Theme.lc("rgba(70,140,255," + 0.09 * al * bright + ")"); c.lineWidth = o.w + 3; c.stroke()
                        c.strokeStyle = Theme.lc("rgba(" + (o.i % 3 ? "170,215,255," : "214,200,255,") + o.a1 * al + ")"); c.lineWidth = o.w; c.stroke() } }
                side++
            } } }
    // The band of runes floating round each stone's knob, between its collar and the bead at its tip.
    RuneBand { visible: !Theme.day; x: mid.leftEnd + 21.5 - width / 2 - 2 * mid.kick; y: mid.cy - height / 2; dir: 1; turn: mid.turn; lit: mid.lit; spread: 1 + 0.14 * Math.abs(mid.kick) }
    RuneBand { visible: !Theme.day; x: mid.rightEnd - 21.5 - width / 2 + 2 * mid.kick; y: mid.cy - height / 2; dir: -1; turn: mid.turn; lit: mid.lit; spread: 1 + 0.14 * Math.abs(mid.kick) }
    // the plate, rendered at its longest: its left half and its right half, pulled together
    Item { anchors.fill: parent; layer.enabled: true; layer.effect: CastShadow {}
        Item { x: mid.width / 2 - mid.half - 4; y: -2; width: mid.half + 4; height: Dims.barWindowH; clip: true
            Image { width: 464; height: Dims.barWindowH; source: Theme.art("bar/mid-plate-v2.png"); smooth: true; mipmap: true } }
        Item { x: mid.width / 2; y: -2; width: mid.half + 4; height: Dims.barWindowH; clip: true
            Image { x: parent.width - 464; width: 464; height: Dims.barWindowH; source: Theme.art("bar/mid-plate-v2.png"); smooth: true; mipmap: true } }
    }
    // The pips: drawn diamonds, so each sits exactly in the middle of its station. The stations are measured from the
    // plate's moving left end and the frame slides between them at the same pace, so pips, frame and plate travel
    // together while the plate grows or shrinks.
    Item { id: field; x: mid.width / 2 - (mid.half - 46.5) - 4; y: 0; width: 2 * (mid.half - 46.5) + 8; height: Dims.barH; clip: true
        // The gold frame round the current workspace: the old frame remade in the round to the plate's measurements
        // (design/bar3d/pipframe.py). One gold rod is the whole knot: a trapezoid bar on each side and a loop at each
        // corner. Under it a darker rod mirrors the bars inward; top and bottom it lies on the plate's inner bar, and
        // the opening between the two is over the plate's seat. The middle is open.
        Image { x: 4 + (mid.selPos + 0.5) * mid.pitch - 22; y: mid.cy - 22; width: 44; height: 44; visible: mid.selIndex >= 0
            source: mid.frameSource; smooth: true; mipmap: true
            // the frame stands proud of the plate: its shadow on the steel under it is what parts the two silvers
            layer.enabled: mid.frameShadow > 0
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#00040c"; shadowOpacity: mid.frameShadow; shadowBlur: 0.45; shadowScale: 1.09; shadowVerticalOffset: 1.4; shadowHorizontalOffset: 0.4 } }       // scaled up a little, so it shows on both sides too
        Repeater { model: mid.shown
            Item { x: 4 + index * mid.pitch; y: mid.cy - 23; width: mid.pitch; height: 46
                // As the old bar drew them, but drawn shapes (a font diamond gets colour fringes): a hollow diamond, filled for the current workspace. The fill follows the frame
                // itself: it drains from a pip as the frame leaves it and fills the next as the frame comes over it.
                Rectangle { anchors.centerIn: parent; anchors.verticalCenterOffset: 1; width: 8; height: 8; rotation: 45; antialiasing: true; color: "transparent"; border { width: 1.1; color: Theme.lc("#56607a") } }
                Rectangle { anchors.centerIn: parent; width: 8; height: 8; rotation: 45; antialiasing: true; color: "transparent"; border { width: 1.1; color: Theme.lc("#e3e9f2") } }
                Rectangle { anchors.centerIn: parent; width: 8; height: 8; rotation: 45; antialiasing: true; color: Theme.lc("#e3e9f2")
                    opacity: mid.selIndex < 0 ? 0 : Math.max(0, 1 - Math.abs(mid.selPos - index)); visible: opacity > 0 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mid.picked(modelData.id) } } } }
    Bolt { id: sparks; front: true; anchors.fill: parent; visible: Theme.day; cy: mid.cy; xl: bolt.xl; xr: bolt.xr; xm: bolt.xm; plate: mid.half }
    Bolt { id: sparksOut; front: true; anchors.fill: parent; visible: Theme.day; cy: mid.cy; xl: bolt.xl; xr: bolt.xr; xm: bolt.xm; plate: mid.half }
    Zap { id: zap; xk: mid.pipX(mid.selPos); x: mid.width / 2 - mid.half; width: 2 * mid.half; height: Dims.barH; cy: mid.cy + 0.5; visible: Theme.day }
}
