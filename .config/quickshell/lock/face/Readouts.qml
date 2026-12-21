// Readouts for the lock/login face. DISPLAY ONLY -- no input handlers here.
//
//  * The golden spiral (constant): fitted to the figure's curl -- wave tail
//    -> under him -> up the cape -> over his head -> into the eye at his
//    shoulder. r = r0 * phi^(-t/90), 8 quarter-turn steps.
//    It's also the day: the sun runs the full length from the eye (sunrise)
//    out to the wave tip (sunset), lighting it gold; at night the silver moon
//    winds back in, dimming it, to reach the eye at sunrise.
//  * Streaks: now and then a streak of light runs across the whole screen
//    along one of the spiral's whirling-square construction lines (exactly
//    horizontal / vertical), always in the direction the spiral turns.
//  (Clock, date and weather sit top-right in Face.qml.)
//
// Drawn in a nominal 2048x1152 space and scaled to the screen (u), so it lands
// in the same place on the lock (2048x1152) and SDDM (2560x1440). `stats` is
// filled by the host; anything missing is left out.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

Item {
    id: ro
    property var stats: ({})
    property real u: 1
    property real moonPhase: 0
    property bool spiralOnly: false         // layout work: hide the gauges
    property var spiralGeom: null           // {ex, ey, r0, start, sweep} override (layout work)
    property int replayN: 0                 // bump to fire a streak now
    onReplayNChanged: spiral.fireOne()

    readonly property var s: stats ?? {}
    function has(k) { return s[k] !== undefined && s[k] !== null }
    function pct(v) { return Math.round((v ?? 0) * 100) + "%" }

    property date now: new Date()
    Timer { interval: 30000; repeat: true; running: true; onTriggered: ro.now = new Date() }
    property real timeOverride: -1          // minutes after midnight (preview time-lapse)
    readonly property real nowMin: timeOverride >= 0 ? timeOverride
                                   : now.getHours() * 60 + now.getMinutes() + now.getSeconds() / 60

    // ---- the day on the spiral ----
    // Day: the sun travels the full length, from the eye (sunrise) out to the
    // wave tip (sunset), evenly through the 8 steps. Night: the reverse --
    // the moon winds back in from the tip, dimming the line behind it, and
    // reaches the eye at sunrise. The times live with the clock, not here.
    readonly property bool known: has("sunrise") && has("sunset")
    readonly property real riseMin: s.sunrise ?? 360
    readonly property real setMin: s.sunset ?? 1080
    readonly property bool isDay: known && nowMin >= riseMin && nowMin <= setMin
    readonly property real dayFrac: Math.max(0, Math.min(1, (nowMin - riseMin) / Math.max(1, setMin - riseMin)))
    readonly property real nightFrac: Math.max(0, Math.min(1, (((nowMin - setMin) % 1440 + 1440) % 1440) / Math.max(1, 1440 - (setMin - riseMin))))
    function hhmm(m) { m = Math.round(m); return String(Math.floor(m / 60) % 24).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0") }
    readonly property color dayCol: Theme.gold
    readonly property color nightCol: "#c9ccd4"          // silver: the moon side
    function rgba(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    Item {
        id: canvas
        width: 2048; height: 1152
        transform: Scale { xScale: ro.u; yScale: ro.u }

        Item {
            id: spiral
            width: 2048; height: 1152
            clip: true
            readonly property real phi: 1.6180339887
            readonly property var sg: ro.spiralGeom ?? {}
            readonly property real ex: sg.ex ?? 1030
            readonly property real ey: sg.ey ?? 470
            readonly property real r0: sg.r0 ?? 790
            readonly property real start: sg.start ?? 169
            readonly property real sweep: sg.sweep ?? 720
            // t runs from the wave tip (0, sunset) to the eye (sweep, sunrise)
            function at(t) {
                const a = (start - t) * Math.PI / 180, rr = r0 * Math.pow(phi, -t / 90)
                return Qt.point(ex + rr * Math.cos(a), ey + rr * Math.sin(a))
            }
            function poly(t0, t1) {
                const out = []
                for (let t = t0; t < t1; t += 1) out.push(at(t))
                out.push(at(t1))
                return out
            }
            readonly property var allPts: poly(0, sweep)
            // where "now" is; the lit stretch always runs from the eye to it
            readonly property real tNow: ro.isDay ? sweep * (1 - ro.dayFrac) : sweep * ro.nightFrac

            // ---- whirling-square construction lines (invisible rails) ----
            // A golden spiral's turn and scale are the same thing, so its
            // square corners can sit where every line is exactly horizontal or
            // vertical: corner k at 180 - atan(1/phi) - 90k deg from the eye.
            // k%4: 0 left side, 1 bottom, 2 right side, 3 top -- and the
            // spiral runs down, right, up, left past them, so dir = [+,+,-,-].
            readonly property real cornerA: Math.atan(1 / phi) * 180 / Math.PI
            readonly property real lineR0: r0 * Math.pow(phi, (180 - cornerA - start) / 90) * Math.cos(cornerA * Math.PI / 180)
            readonly property var lines: {
                const out = [], sgn = [1, 1, -1, -1]
                for (let k = 0; k < 10; k++) {
                    const rk = lineR0 / Math.pow(phi, k), sign = sgn[k % 4]
                    out.push({ vertical: k % 2 === 0, pos: k % 2 === 0 ? ex - sign * rk : ey + sign * rk, dir: sign })
                }
                return out
            }
            Repeater { id: streaks; model: 5; Streak { } }
            function fireOne() {
                const n = lines.length
                // outer lines a little more often than the tight inner ones
                const k = Math.min(n - 1, Math.floor(Math.pow(Math.random(), 1.6) * n))
                for (let i = 0; i < streaks.count; i++) {
                    const st = streaks.itemAt(i)
                    if (st && !st.busy) {
                        st.fire(lines[k], lines[k].dir,
                                260 + Math.random() * 420,       // length
                                1800 + Math.random() * 2200,     // ms to cross
                                0.28 + Math.random() * 0.32)     // brightness
                        return
                    }
                }
            }
            Timer {
                running: true; repeat: true; interval: 900
                onTriggered: { spiral.fireOne(); interval = 700 + Math.random() * 2300 }
            }

            // ---- the spiral: lit from the eye to "now" (gold by day, silver by night) ----
            readonly property var lit: ro.known ? poly(tNow, sweep) : []
            readonly property color litCol: ro.isDay ? ro.dayCol : ro.nightCol
            Shape {
                width: 2048; height: 1152
                preferredRendererType: Shape.CurveRenderer
                ShapePath {   // soft glow under the whole curve
                    strokeColor: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.08); strokeWidth: 8
                    fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathPolyline { path: spiral.allPts }
                }
                ShapePath {   // the line, unlit
                    strokeColor: ro.rgba(ro.dayCol, ro.known ? 0.4 : 0.85); strokeWidth: 1.6
                    fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathPolyline { path: spiral.allPts }
                }
                ShapePath {   // lit: glow + line
                    strokeColor: ro.rgba(spiral.litCol, 0.17); strokeWidth: 9
                    fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathPolyline { path: spiral.lit }
                }
                ShapePath {
                    strokeColor: spiral.lit.length ? spiral.litCol : "transparent"; strokeWidth: 2.6
                    fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathPolyline { path: spiral.lit }
                }
            }

            // now: the sun by day, the moon (current phase) the rest of the time
            Item {
                visible: ro.known
                readonly property point p: spiral.at(spiral.tNow)
                x: p.x; y: p.y
                Rectangle {
                    width: 48; height: 48; radius: 24; x: -24; y: -24
                    color: ro.rgba(ro.isDay ? Theme.goldSoft : ro.nightCol, 0.10)
                }
                Rectangle {
                    visible: ro.isDay
                    width: 28; height: 28; radius: 14; x: -14; y: -14
                    color: ro.rgba(Theme.goldSoft, 0.22)
                }
                Rectangle {
                    visible: ro.isDay
                    width: 14; height: 14; radius: 7; x: -7; y: -7
                    color: Theme.goldSoft
                    border.color: Theme.gold; border.width: 1.5
                }
                MoonPhase {
                    visible: !ro.isDay
                    width: 30; height: 30; x: -15; y: -15
                    phase: ro.moonPhase
                    litColor: "#e6e9f0"                                  // silver moon
                    rimColor: Qt.rgba(201 / 255, 204 / 255, 212 / 255, 0.6)
                    glowColor: Qt.rgba(201 / 255, 204 / 255, 212 / 255, 0.14)
                    darkColor: "#2c2e3a"
                }
            }
        }

    }
}
