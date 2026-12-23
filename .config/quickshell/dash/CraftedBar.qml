// The crafted bar (design/locked-bar-2026-12-22): a short slate piece on the left with the bell and
// keys crystals, and on the right the slate bar with five tab crystals running into the steel
// shoulder that carries the clock. The parent supplies state; clicks come back through tabClicked.
import QtQuick
import QtQuick.Effects

Item {
    id: bar
    height: 60
    property string activeTab: ""          // the open dash tab, or "" when closed
    readonly property string timeText: BarInfo.timeText
    readonly property string volumeIcon: BarInfo.volumeIcon         // SVG paths from the existing status scripts
    readonly property string batteryIcon: BarInfo.batteryIcon
    readonly property string networkGlyph: BarInfo.networkGlyph
    readonly property int notifCount: Notifs.unread
    readonly property bool recording: Capture.recording
    readonly property var workspaces: BarInfo.workspaces            // [{ id, name }] in order
    readonly property int activeWorkspace: BarInfo.activeWorkspace
    readonly property string workspaceName: BarInfo.workspaceName
    readonly property string submap: BarInfo.submap
    property int igniteMs: 130             // passed to the tab crystals and their light on the slate
    property bool flareHold: false         // arrival: the lit crystal flares until the smoke is gone
    property bool jump: false              // the tab is changing to the other side of the bar (a different panel): no cross-fade
    readonly property bool special: BarInfo.special           // show the phi rune instead of the workspace number
    signal tabClicked(string tab)
    signal workspaceClicked(int id)

    readonly property int rightW: Dims.rightW
    readonly property real rx: width - rightW
    // x centre of each tab's crystal, in bar coordinates (the dash anchors its panel to these)
    readonly property var tabX: { const o = {}; for (const t of Dims.tabOrder) o[t] = Dims.crystalX(t, width); return o }
    readonly property var leftTabs: [["tray", "\uf0f3"], ["keys", "\uf11c"]]
    readonly property var rightTabs: [["capture", "\uf030"], ["audio", "\uf028"], ["network", ""], ["system", "\uf2db"]]      // time is the gem set in the steel, not a crystal

    FontLoader { id: glyphFont; source: "bar/Metamorphous-Regular.ttf" }
    Image { x: 0; y: -2; width: Dims.leftW; height: Dims.barWindowH; source: "bar/left-hollow2.png"; smooth: true; mipmap: true }
    Image { x: bar.rx; y: -2; width: Dims.rightW; height: Dims.barWindowH; source: "bar/right-v7.png"; smooth: true; mipmap: true }
    // A lit crystal is a light source: abyssal light pools on the slate and steel round it. Drawn as soft
    // discs, masked by the bar's own shape so nothing lights the air beyond the stone's edge.
    Item { id: barMask; anchors.fill: parent; visible: false; layer.enabled: true
        Image { x: 0; y: -2; width: Dims.leftW; height: Dims.barWindowH; source: "bar/left-hollow2.png" }
        Image { x: bar.rx; y: -2; width: Dims.rightW; height: Dims.barWindowH; source: "bar/right-v7.png" } }
    Item { id: barLight; anchors.fill: parent; visible: false; layer.enabled: true
        Repeater { model: Dims.tabOrder
            Canvas {
                x: bar.tabX[modelData] - 170; y: Dims.crystalY - 170; width: 340; height: 340
                opacity: bar.activeTab === modelData ? 1 : 0      // which crystal (not `visible`: a canvas that starts hidden in this hidden layer never paints); the arrival's fade is on the composed light below
                Behavior on opacity { enabled: !bar.jump; NumberAnimation { duration: Light.crossFadeMs; easing.type: Easing.InOutSine } }     // switching tabs on one side: a level cross-fade, like the light on the panel
                onPaint: { const c = getContext("2d"); c.reset()
                    const w = c.createRadialGradient(170, 170, 16, 170, 170, 170)          // the wide soft source behind
                    w.addColorStop(0, "rgba(105,170,255,0.22)"); w.addColorStop(0.35, "rgba(90,150,245,0.12)"); w.addColorStop(0.7, "rgba(75,135,235,0.045)"); w.addColorStop(1, "rgba(60,120,230,0)")
                    c.fillStyle = w; c.fillRect(0, 0, 340, 340)
                    const f = c.createRadialGradient(170, 170, 16, 170, 170, 62)             // the intense light at the crystal
                    f.addColorStop(0, "rgba(125,195,255,0.55)"); f.addColorStop(0.45, "rgba(95,160,250,0.20)"); f.addColorStop(1, "rgba(60,120,230,0)")
                    c.fillStyle = f; c.fillRect(0, 0, 340, 340) } } } }
    MultiEffect { id: pool; anchors.fill: parent; source: barLight; maskEnabled: true; maskSource: barMask; opacity: 0 }
    // Fades with the orb, on the render thread: arriving from closed it stays dark until the orb catches. Started by
    // hand so the duration is the one in force at that moment (see BarTab).
    OpacityAnimator { id: poolUp; target: pool; to: 1 }
    OpacityAnimator { id: poolDown; target: pool; to: 0; duration: 260; easing.type: Easing.OutCubic }
    readonly property bool anyLit: activeTab !== ""
    onAnyLitChanged: {
        if (anyLit) { poolDown.stop(); poolUp.from = pool.opacity; poolUp.duration = Math.max(200, igniteMs); poolUp.easing.type = igniteMs > 200 ? Easing.InExpo : Easing.OutCubic; poolUp.start() }
        else { poolUp.stop(); poolDown.from = pool.opacity; poolDown.start() }
    }
    Component.onCompleted: { pool.opacity = anyLit ? 1 : 0; clock.opacity = timeLit ? 0 : 1; clockLit.opacity = timeLit ? 1 : 0 }
    Repeater { model: bar.leftTabs
        BarTab { tab: modelData[0]; cx: bar.tabX[modelData[0]]; on: bar.activeTab === modelData[0]; igniteMs: bar.igniteMs; flareHold: bar.flareHold; quick: bar.jump; glyph: modelData[1]; seed: 3 + index
            badge: modelData[0] === "tray" && bar.notifCount > 0 ? String(Math.min(bar.notifCount, 99)) : ""
            onPicked: t => bar.tabClicked(t) } }
    Repeater { model: bar.rightTabs
        BarTab { tab: modelData[0]; cx: bar.tabX[modelData[0]]; on: bar.activeTab === modelData[0]; igniteMs: bar.igniteMs; flareHold: bar.flareHold; quick: bar.jump; seed: 7 + index
            iconSource: modelData[0] === "audio" ? bar.volumeIcon : (modelData[0] === "system" ? bar.batteryIcon : "")
            glyph: iconSource !== "" ? "" : (modelData[0] === "network" ? bar.networkGlyph : modelData[1])
            onPicked: t => bar.tabClicked(t) } }
    // the time crystal: round and symbol-less, claw-set in the steel; the claws are drawn over it
    BarTab { tab: "time"; cx: bar.tabX.time; seed: 12; igniteMs: bar.igniteMs; flareHold: bar.flareHold; quick: bar.jump; on: bar.activeTab === "time"; onPicked: t => bar.tabClicked(t) }
    Image { x: bar.rx + 310; y: -2; width: 90; height: 62; source: "bar/right-claws-v7.png"; smooth: true; mipmap: true }
    Rectangle {                              // recording: a garnet dot on the capture crystal
        visible: bar.recording
        x: bar.tabX.capture + 9; y: 9; width: 8; height: 8; radius: 4; color: "#d0505c"; border.color: "#0a0d16"; border.width: 1
    }
    // workspace name in its carved ring on the left piece; submap after it
    Canvas {                                // phi, the golden-ratio rune: the special / scratchpad workspace
        visible: bar.special
        x: Dims.hollowX - 16; y: Dims.crystalY - 16; width: 32; height: 32
        onVisibleChanged: requestPaint()
        onPaint: { const c = getContext("2d"); c.reset(); const cx = 16, cy = 16, R = 6.4, S = R * 1.618034      // the stave overshoots the ring by the golden ratio
            c.lineCap = "round"
            const draw = (w, col) => { c.strokeStyle = col; c.lineWidth = w
                c.beginPath(); c.ellipse(cx - R, cy - R * 0.9, R * 2, R * 1.8); c.moveTo(cx, cy - S); c.lineTo(cx, cy + S); c.stroke() }
            draw(7, "rgba(223,233,255,0.07)"); draw(4.4, "rgba(223,233,255,0.14)"); draw(2.6, "rgba(4,6,10,0.55)"); draw(1.9, "#f6f9ff") }
    }
    Etched { visible: !bar.special; x: Dims.hollowX - 5; y: Dims.crystalY - 6; width: 10; height: 10; t: bar.workspaceName; fam: glyphFont.name       // in the carved ring, etched like the clock
        px: bar.workspaceName.length > 2 ? 13 : 23 }
    Text { x: Dims.leftW + 10; y: Dims.crystalY - height / 2; visible: bar.submap !== ""; text: bar.submap; color: "#d07a6e"
        font { family: "JetBrainsMono Nerd Font"; pixelSize: 16; bold: true } }
    // workspaces in the centre: the gold pips and the selected frame, unchanged
    Row { anchors.horizontalCenter: parent.horizontalCenter; y: 0; height: 46
        Repeater { model: bar.workspaces
            Item { width: sel ? 38 : 34; height: 46
                readonly property bool sel: modelData.id === bar.activeWorkspace
                // the original frame, drawn once and whole (tiling its edges doubled the scallops)
                Image { visible: parent.sel; anchors.centerIn: parent; width: 38; height: 37; source: "bar/tab_selected.png"; smooth: true }
                Text { anchors.centerIn: parent; text: parent.sel ? "\u25c6" : "\u25c7"; color: "#f1e5ac"; font { pixelSize: 15; bold: true }
                    style: Text.Raised; styleColor: "#806f3a" }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.workspaceClicked(modelData.id) } } } }
    // the clock, etched on the shoulder; blue while its tab is open
    // Two copies, white and abyssal blue, cross-faded on the render thread in step with the time crystal: when the
    // tab opens from closed the numerals stay white while the crystal is dark and turn with it as it catches.
    EtchedNum { id: clock; t: bar.timeText; fam: glyphFont.name; px: 25; active: false
        x: bar.rx + Dims.clockX - width / 2; y: Dims.crystalY - height / 2 }       // centred between the crystal's collar and the end rim
    EtchedNum { id: clockLit; t: bar.timeText; fam: glyphFont.name; px: 25; active: true; opacity: 0
        x: clock.x; y: clock.y }
    OpacityAnimator { id: aClock; target: clock }
    OpacityAnimator { id: aClockLit; target: clockLit }
    readonly property bool timeLit: activeTab === "time"
    onTimeLitChanged: {
        // on arrival they turn a little after the crystal catches: about 15% into the smoke's retreat, when the
        // retreating smoke has uncovered them
        const ms = timeLit ? (igniteMs > 200 ? Arrival.catchMs + 0.155 * Arrival.retreatMs : 180) : 260, ease = timeLit && igniteMs > 200 ? Easing.InExpo : Easing.OutCubic
        aClock.stop(); aClock.from = clock.opacity; aClock.to = timeLit ? 0 : 1; aClock.duration = ms; aClock.easing.type = ease; aClock.start()
        aClockLit.stop(); aClockLit.from = clockLit.opacity; aClockLit.to = timeLit ? 1 : 0; aClockLit.duration = ms; aClockLit.easing.type = ease; aClockLit.start()
    }
    MouseArea { x: bar.rx + 380; y: 0; width: 114; height: 50; cursorShape: Qt.PointingHandCursor; onClicked: bar.tabClicked("time") }
}
