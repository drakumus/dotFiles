//@ pragma IconTheme Papirus-Dark
// Gold dropdown dash for waybar. Tabs: Keys, Capture, Audio, Network, System, Tray, Time.
//
// Driven over IPC from waybar (see ~/.config/waybar/config):
//   qs -c dash ipc call dash toggle <tab>
// Hangs from the top corner on the side of the bar its group sits on: the
// bell (Tray) and Keys are on the left, the rest on the right. Clicking the group whose tab is showing closes the panel; another group
// switches tabs in one click. Esc or a click anywhere off the bar closes it
// (a transparent catcher covers the screen below waybar's reserved zone; a
// Hyprland focus grab would swallow the first click on the bar instead).
// While open, the dash writes ~/.config/waybar/dash-active.css so waybar
// lights up that group.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire

ShellRoot {
    id: root

    property bool open: false
    // always-on services (singletons are created on first use)
    readonly property bool nightLightActive: NightLight.active
    property string tab: "audio"
    // same order as the groups on the bar
    readonly property var tabs: [["tray", "\uf0f3  Tray"], ["keys", "\uf11c  Keys"], ["capture", "\uf030  Capture"], ["audio", "\uf028  Audio"],
                                 ["network", "\uf1eb  Network"], ["system", "\uf2db  System"], ["time", "\uf017  Time"]]
    readonly property int tabIndex: Math.max(0, tabs.findIndex(t => t[0] === tab))
    // dash tab at bar position n (1-based, left to right, from bar-groups.json)
    function tabAt(n) {
        const g = geo?.groups ?? {}
        const order = Object.keys(g).sort((a, b) => g[a].x - g[b].x)
        return order[n - 1] ?? ""
    }
    function cycleTab(dir) { setTab(tabs[(tabIndex + dir + tabs.length) % tabs.length][0]) }
    // Switching to a tab on the other side of the bar (or opening) moves the
    // panel: skip the tab-outline slide and fade in instead.
    property bool jump: false
    function sideOf(t) {
        const g = geo?.groups?.[t]
        return g && g.x + g.w / 2 < screenW / 2 ? "left" : "right"
    }
    function setTab(t) {
        if (!open || sideOf(t) !== sideOf(tab)) {
            jump = true
            Qt.callLater(() => jump = false)
            if (open) panel.refade()
        }
        tab = t
    }

    function close() { openSoon.stop(); kindleAt.stop(); flareOff.stop(); slowIgnite = false; flareHold = false; pendingTab = ""; open = false }
    property var measure: () => ""
    // testing: show the panel on a HEADLESS output, taking no keyboard and no clicks (dash testScreen true|false)
    property bool testOnHeadless: false
    property real smokeDbg: -1          // testing: hold the arrival smoke at this progress (dash smokeAt 0.4; -1 = off)

    IpcHandler {
        target: "dash"
        function toggle(tab: string): void { root.toggleTab(tab) }
        function close(): void { root.close() }
        function tabHeights(): string { return root.measure() }
        function testScreen(on: string): void { root.testOnHeadless = on === "true" }
        // A/B switches for the two optimisations: dash setSmokeScale 1|0.5 ; dash setHaze shader|canvas
        function setSmokeScale(v: string): void { Theme.smokeScale = parseFloat(v) }
        function setHaze(mode: string): void { Theme.hazeInShader = mode !== "canvas" }
        function smokeAt(p: string): void { root.smokeDbg = parseFloat(p) }
        function setMetal(m: string): void { Theme.metal = m }
        function setCraftedBar(on: string): void { Theme.craftedBar = on === "true" }
        // SUPER+ALT+<n>: toggle the panel at bar position n (1 = leftmost),
        // read from the measured layout, so it follows the bar's order
        function position(n: int): void { const t = root.tabAt(n); if (t) toggle(t) }
        // Capture tab with the clipboard search focused (SUPER+SHIFT+V)
        function clipboard(): void {
            root.setTab("capture")
            root.open = true
            captureTab.focusSearch()
        }
        // start/stop recording with the Capture tab's area + audio (SUPER+CTRL+R)
        function record(): void {
            const wasOpen = root.open
            root.close()
            Capture.toggleRecording(wasOpen ? 0.35 : 0)
        }
        // recording mode: masks IPs / network names / location / hostname
        function setDemo(on: string): void { Theme.demo = on === "true" }
        // notifications: clear history / toggle do-not-disturb
        function clearNotifications(): void { Notifs.clearAll() }
        function dnd(): void { Notifs.dnd = !Notifs.dnd }
        // flip day/night warmth now (until the next sunrise/sunset)
        function nightToggle(): void { NightLight.toggle() }
        // debug: caps watcher state; capsWatch("<file>") points it elsewhere ("" = LED)
        function capsState(): string { return JSON.stringify({ path: Hardware.capsPath, caps: Hardware.caps, known: Hardware.capsKnown }) }
        function capsWatch(path: string): void { Hardware.capsKnown = false; Hardware.capsPath = path }
        function nightState(): string {
            return JSON.stringify({ mode: NightLight.mode, override: NightLight.override, night: NightLight.night,
                                    active: NightLight.active, current: NightLight.current })
        }
        // OSD popup: volume | mic | brightness | caps (brightness/caps are
        // sent by the Hyprland binds; volume/mic are detected automatically)
        function osd(kind: string): void {
            if (kind === "caps") Hardware.refreshCaps(() => osdPopup.show("caps"))
            else {
                if (kind === "brightness") Hardware.brightnessKeyed()   // teaches auto brightness
                osdPopup.show(kind)
            }
        }
        // Accent colour, live (demo/preview): dash setAccent "#6fb7a8"
        function setAccent(c: string): void { Theme.accent = c }
        // Dial look, live: ticked | ring | segments
        function setStyle(style: string): void { Theme.dialStyle = style }
        // Demo/screenshot helper: open the password row for a network.
        function netPrompt(ssid: string): void { networkTab.promptSsid = ssid }
        // Set output volume 0..1 the same way the dial does (scriptable/testable).
        function setVolume(v: string): void {
            const node = Pipewire.defaultAudioSink
            if (node?.audio) node.audio.volume = Math.max(0, Math.min(1, parseFloat(v)))
        }
    }

    // --- waybar group highlight -------------------------------------------
    // style.css @imports dash-active.css and waybar has reload_style_on_change,
    // so rewriting this file restyles the bar live.
    readonly property string highlightCss: open
        ? "/* written by the quickshell dash: " + tab + " tab open */\n"
          + "window#waybar #g-" + tab + " { background-color: #1f2030; border-bottom-color: transparent; }\n"
          + "window#waybar #g-" + tab + " label { color: #f1e5ac; }\n"
        : "/* written by the quickshell dash: closed */\n"
    onHighlightCssChanged: highlightFile.setText(highlightCss)
    FileView {
        id: highlightFile
        path: Quickshell.env("HOME") + "/.config/waybar/dash-active.css"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: highlightFile.setText(highlightCss)

    NotifPopups {
        geo: root.geo
        suppressed: root.open && root.tab === "tray"
    }

    // caps lock popup: the dash watches the LED itself (Hardware.capsToggled)
    Connections {
        target: Hardware
        function onCapsToggled() { osdPopup.show("caps") }
    }

    Osd {
        id: osdPopup
        geo: root.geo
        dashOpen: root.open
        dashTab: root.tab
    }

    // The crafted bar (design/locked-bar-2026-12-22). Until Theme.craftedBar is set it only
    // appears on HEADLESS test outputs, over whatever is there, and reserves no space.
    // Opening from closed: the tab's crystal on the bar kindles first (on the render thread), and the panel is
    // put on screen a frame later. Mapping the panel's window stalls the dash for ~0.3 s; this way that time
    // reads as the crystal igniting instead of as nothing happening.
    property string pendingTab: ""
    Timer { id: openSoon; interval: 40; onTriggered: { root.open = true; root.pendingTab = "" } }
    function toggleTab(t) {
        if (root.open && root.tab === t) { root.close(); return }
        if (root.open) { root.setTab(t); return }
        if (root.pendingTab === t) return
        root.slowIgnite = true; kindleAt.restart()                  // before the tab changes: the crystal reads it as it starts to light
        root.flareHold = true; flareOff.restart()                   // ...and it flares until the smoke has gone
        root.setTab(t); root.pendingTab = t
        root.smokeT0 = Date.now()                                   // the arrival's clock starts now
        const g = geo?.groups?.[t]
        root.open = true; root.pendingTab = ""                      // the panel's window is always up: no stall to hide, so it opens at once
    }
    property real smokeT0: 0
    // The tab's crystal lights only once the smoke has covered the panel: its light then expands and drives the smoke off.
    // That delay cannot be a timer: putting the panel on screen stalls this thread for an unknown time, and the orb lit
    // late. Instead the crystal starts lighting at the click, on the render thread, over exactly the time the smoke takes
    // to give way, on a curve that stays dark almost to the end and then catches (BarTab.igniteMs).
    readonly property int smokeDur: 1550      // ms: the whole arrival: smoke covers by 0.194 (300 ms), the crystal catches at catchAt (550 ms),
                                              // then the smoke retreats over 1000 ms with the light following it
    readonly property real catchAt: 0.355
    property bool slowIgnite: false
    property bool flareHold: false
    Timer { id: flareOff; interval: 1.05 * root.smokeDur; onTriggered: root.flareHold = false }      // after the arrival; the flare's own fade is scheduled in BarTab
    property bool kindled: true
    Timer { id: kindleAt; interval: (root.catchAt + 0.06) * root.smokeDur; onTriggered: root.slowIgnite = false }
    BarStatus { id: barStatus }
    Variants {
        model: Quickshell.screens.filter(s => Theme.craftedBar || s.name.startsWith("HEADLESS"))
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 62
            color: "transparent"
            exclusionMode: Theme.craftedBar ? ExclusionMode.Normal : ExclusionMode.Ignore
            exclusiveZone: 52
            WlrLayershell.namespace: "quickshell:bar"
            WlrLayershell.layer: Theme.craftedBar ? WlrLayer.Top : WlrLayer.Overlay
            CraftedBar {
                anchors.left: parent.left; anchors.right: parent.right
                activeTab: root.open ? root.tab : root.pendingTab
                igniteMs: root.slowIgnite ? root.catchAt * root.smokeDur : 130
                arrivalMs: root.smokeDur
                flareHold: root.flareHold
                jump: root.jump
                timeText: barStatus.timeText
                volumeIcon: barStatus.volumeIcon
                batteryIcon: barStatus.batteryIcon
                networkGlyph: barStatus.networkGlyph
                notifCount: Notifs.unread
                recording: Capture.recording
                workspaces: barStatus.workspaces
                activeWorkspace: barStatus.activeWorkspace
                workspaceName: barStatus.workspaceName
                submap: barStatus.submap
                special: barStatus.special
                onTabClicked: t => root.toggleTab(t)
                onWorkspaceClicked: id => Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
            }
        }
    }

    // Where waybar's groups sit (logical px), measured by calibrate.sh.
    FileView {
        id: geoFile
        path: Quickshell.shellDir + "/bar-groups.json"
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var fileGeo: { try { return JSON.parse(geoFile.text()) } catch (e) { return null } }
    // With the crafted bar the crystal positions are known exactly, so nothing is measured.
    readonly property var craftedGeo: {
        const w = Quickshell.screens[0]?.width ?? 2048, rx = w - 494, g = {}
        const cx = { tray: 34, keys: 110, capture: rx + 51, audio: rx + 127, network: rx + 203, system: rx + 279, time: rx + 355 }
        for (const t in cx) g[t] = { x: cx[t] - 26, w: 52 }
        return { barBottom: 52, screenWidth: w, groups: g }
    }
    readonly property var geo: Theme.craftedBar ? craftedGeo : fileGeo
    readonly property real barBottom: geo?.barBottom ?? 42
    readonly property real screenW: geo?.screenWidth ?? 2048
    readonly property real panelW: 640       // every tab is laid out for this width

    PanelWindow {
        id: panel
        // Always on screen. Putting a window on screen stalls the dash (0.3 s on the performance profile, 1.2 s on
        // power-saver, measured), and that stall used to sit between the click and the panel. So the window stays
        // up: closed, it shows nothing, takes no clicks (empty mask) and no keys.
        // ...except while a fullscreen window covers the bar: then nothing of the dash sits over it (it comes back if
        // a panel is opened by its keybind).
        visible: !barStatus.barHidden || root.open
        color: "transparent"

        // A full-width strip over the bar; the panel (frame) sits flush with
        // the left or right corner, on the side of the active group, so the
        // outline can rise around it. Only the body takes input (see mask):
        // clicks on the bar still reach waybar.
        anchors { top: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        margins { top: 0 }
        // The window is a fixed full-screen-height surface while open and the
        // panel is drawn inside it. The transparent area is outside the input
        // mask, so clicks there fall through to the click-outside catcher.
        // The panel is one fixed slab (Theme.panelH): tabs shorter than it leave
        // bare stone, taller ones scroll.
        readonly property real gap: 8                 // air between the bar and the slab
        readonly property real edge: 14               // ...and between the slab and the screen edge
        screen: (root.testOnHeadless ? Quickshell.screens.find(s => s.name.startsWith("HEADLESS")) : null) ?? Quickshell.screens[0]
        implicitHeight: screen?.height ?? 1152
        // explicit geometry: a Region bound to the item did not follow when the frame (its parent) moved to the other side of the screen
        // Open: everything below the bar is this window's, so a click off the slab closes the panel (closer, below)
        // while clicks on the bar still reach the bar. Closed: nothing.
        mask: Region { x: 0; y: root.barBottom; width: root.open ? panel.width : 0; height: root.open ? panel.height - root.barBottom : 0 }

        WlrLayershell.namespace: "quickshell:dash"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open && !root.testOnHeadless ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        property int lastIndex: 0
        readonly property var group: root.geo?.groups?.[root.tab] ?? null
        readonly property bool onLeft: root.sideOf(root.tab) === "left"
        readonly property real panelX: onLeft ? edge : root.screenW - root.panelW - edge      // from the screen, not the window: the window has no width until it is mapped
        property real tabL: group ? group.x - panelX : root.panelW - 90
        property real tabR: group ? group.x + group.w - panelX : root.panelW
        Behavior on tabL { enabled: !root.jump; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on tabR { enabled: !root.jump; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        function refade() { fadeIn.restart() }

        // true once the window has been up for a moment: until then nothing animates into place
        property bool settled: false
        Timer { id: settle; interval: 250; onTriggered: panel.settled = true }
        // the crystal's light spreads over the slab as the smoke drains off it, not before
        Timer { id: kindleSoon; interval: 330; onTriggered: tabLight.kindle() }
        function arrived() {                               // the panel has just been opened
            settled = false
            frame.opacity = 1; frame.joinSmoke(); settle.restart()
            if (frame.smoking) tabLight.arrive()          // on the arrival's clock, with the orb and the smoke
            else tabLight.kindle()
        }
        MouseArea {                                        // click anywhere off the slab: close
            id: closer
            anchors.fill: parent
            enabled: root.open
            acceptedButtons: Qt.AllButtons
            onPressed: root.close()
        }
        // the Keys tab focuses its filter box; other tabs give focus back to
        // the body so Esc / Tab / number keys work
        Connections {
            target: root
            function onTabChanged() {
                if (root.tab !== "keys") bodyFill.forceActiveFocus()
                // new tab's content slides in from the side we're moving toward
                const dir = Math.sign(root.tabIndex - panel.lastIndex) || 1
                panel.lastIndex = root.tabIndex
                if (root.open) { slideX.from = 16 * dir; tabIn.restart() }      // the light cross-fades by itself (tabLight.onLxChanged)
            }
            function onOpenChanged() {
                panel.lastIndex = root.tabIndex
                if (root.open) panel.arrived(); else { panel.settled = false; frame.smoking = false; frame.smoke = 1 }
                if (root.open && root.tab !== "keys") bodyFill.forceActiveFocus()
            }
        }

        Item {
            id: frame
            // 20 px larger than the slab on every side but the top: the rim overhangs the slab, and while the arrival
            // smoke plays the frame is drawn through a layer, which only holds what lies inside the frame.
            readonly property real pad: 20
            x: panel.panelX - pad
            width: root.panelW + 2 * pad
            height: root.barBottom + panel.gap + Theme.panelH + pad
            NumberAnimation { id: fadeIn; target: frame; property: "opacity"; from: 0; to: 1; duration: 140 }

            // Arrival: the panel phases in out of black smoke that billows from the tab's crystal (shaders/smoke.frag).
            // The frame is only rendered through the shader while that plays.
            // The smoke itself is drawn by smokeOver (below); this is the arrival's clock for everything else here:
            // screen coordinates, and it picks up at whatever progress that one has reached.
            // Its progress is read off the wall clock every frame, never animated: an animation started here stands
            // still while the dash is stalled putting this window on screen, and then runs late.
            property real smoke: 1
            property bool smoking: false
            visible: root.open && !(smoking && smoke < 0.20)       // only while open, and not before the smoke has covered the whole slab (0.194), however quickly this window arrives
            onVisibleChanged: if (visible && root.open && root.tab !== "keys") bodyFill.forceActiveFocus()      // hidden items lose focus: take Esc / Tab / number keys back
            Timer {
                interval: 16; repeat: true
                running: frame.smoking
                onTriggered: {
                    const p = (Date.now() - root.smokeT0) / root.smokeDur
                    if (p >= 1) { frame.smoke = 1; frame.smoking = false } else frame.smoke = Math.max(0, p)
                }
            }
            function joinSmoke() {
                const p0 = (Date.now() - root.smokeT0) / root.smokeDur
                if (p0 < 0 || p0 >= 1) { smoke = 1; smoking = false; return 0 }          // opened some other way: no smoke
                smoke = p0; smoking = true; smokeOver.play(p0)
                return Math.max(0, (root.catchAt - p0) * root.smokeDur)       // ms until it starts to give way
            }

            // Body: the stone slab in its forged rim, hanging under the bar.
            Item {
                id: bodyFill
                x: frame.pad
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: {} }      // the slab itself: clicks stop here, they do not close
                y: root.barBottom + panel.gap
                width: root.panelW
                height: Theme.panelH
                // The stone is lit live: a normal map under one point light, the open tab's crystal (shaders/slab.frag).
                Image { id: slabNormal; anchors.fill: parent; source: "panel/slab-normal-640x970.png"; smooth: true; visible: false }
                ShaderEffect {
                    anchors.fill: parent
                    property var source: slabNormal
                    property real spread: tabLight.spread
                    property point lightPos: Qt.point(tabLight.lx, -(panel.gap + 26))
                    property size size: Qt.size(width, height)
                    property point lightPosB: Qt.point(tabLight.prevLx, -(panel.gap + 26))
                    property real gainB: tabLight.prevGain
                    property real gainA: tabLight.share
                    property real front: tabLight.front
                    property real hazeK: Theme.hazeInShader ? 1 : 0
                    fragmentShader: "shaders/slab-v6.frag.qsb"
                }
                MetalRim { anchors.fill: parent; anchors.margins: -12; metal: Theme.metal; broken: true; inset: 16; evenLight: true }
                // The open tab's crystal on the bar is a light source: its soft light falls on the slab below it.
                Canvas {
                    id: tabLight
                    anchors.fill: parent
                    visible: !Theme.hazeInShader       // the haze is normally part of the stone's shader now; this canvas is the old way (dash setHaze canvas)
                    property real lx: panel.group ? panel.group.x + panel.group.w / 2 - panel.panelX : width / 2
                    // Switching tabs: a level cross-fade between two lights. The new crystal's light comes up at full reach
                    // as the old one (prevLx) goes down, their shares always adding to one, so the stone keeps an even
                    // brightness while the light visibly moves from one crystal to the other.
                    property real lastLx: NaN
                    property real prevLx: 0
                    property real share: 1                 // the current light's share
                    readonly property real prevGain: 1 - share
                    onShareChanged: { Theme.lightGain = share; Theme.prevGain = 1 - share; requestPaint() }
                    NumberAnimation { id: prevFade; target: tabLight; property: "share"; from: 0; to: 1; duration: 750; easing.type: Easing.InOutSine }
                    onLxChanged: {
                        if (panel.settled && !root.jump && !isNaN(lastLx) && lastLx !== lx) { prevLx = lastLx; Theme.prevLightX = panel.panelX + lastLx; prevFade.restart() }
                        lastLx = lx; requestPaint()
                    }
                    // When the panel opens (or the tab changes) the light spreads out from the crystal across the slab.
                    property real spread: 1
                    onSpreadChanged: { requestPaint(); Theme.lightSpread = spread }
                    readonly property real wx: panel.panelX + lx
                    onWxChanged: Theme.lightX = wx
                    Component.onCompleted: Theme.lightX = wx
                    NumberAnimation { id: spreadIn; target: tabLight; property: "spread"; from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
                    function kindle() { spreadIn.restart() }
                    // Arriving from closed: the spread is read off the same clock as the orb and the smoke (it starts when
                    // the orb catches, at 0.42 of the arrival), not started by a timer that the mapping stall can delay.
                    // `front` (px from the crystal): the light is at full reach, but only as far out as this front, which
                    // trails the smoke's retreating edge by a fixed distance at the same speed. Between the two there is a
                    // band of stone that the smoke has left and the light has not yet reached.
                    property real front: 1e6
                    onFrontChanged: { Theme.lightFront = front; requestPaint() }
                    function arrive() { spreadIn.stop(); spread = 1; front = 0; byClock.start() }
                    Timer {
                        id: byClock
                        interval: 16; repeat: true
                        onTriggered: {
                            const p = (Date.now() - root.smokeT0) / root.smokeDur, burn = (p - root.catchAt) / (1 - root.catchAt)
                            // the smoke's edge is at about burn * 1610 - 120 px (smoke.frag); the light follows 230 px behind
                            if (burn >= 1.25) { tabLight.front = 1e6; stop() } else tabLight.front = Math.max(0, burn * 1610 - 350)
                        }
                    }
                    onPaint: {
                        const c = getContext("2d"); c.reset()
                        const sy = -(panel.gap + 26), R = 110 + 990 * spread, k = 0.5 * (1.35 - 0.35 * spread) * share      // a haze over stone and rim; the stone itself is lit by its shader
                        const g = c.createRadialGradient(lx, sy, 0, lx, sy, R)
                        for (const [pos, a] of [[0, 0.34], [0.12, 0.19], [0.25, 0.13], [0.4, 0.085], [0.55, 0.055], [0.75, 0.03], [1, 0]])
                            g.addColorStop(pos, "rgba(100,165,250," + (a * k * Math.max(0, Math.min(1, (front - pos * R) / 150))).toFixed(3) + ")")     // only as far as the front
                        c.fillStyle = g; c.fillRect(0, 0, width, height)
                        if (prevGain > 0.01) {          // the previous crystal's haze, fading
                            const kb = 0.5 * prevGain, gb = c.createRadialGradient(prevLx, sy, 0, prevLx, sy, 1100)
                            gb.addColorStop(0, "rgba(120,185,255," + (0.34 * kb) + ")"); gb.addColorStop(0.12, "rgba(105,170,250," + (0.19 * kb) + ")")
                            gb.addColorStop(0.4, "rgba(85,145,240," + (0.085 * kb) + ")"); gb.addColorStop(0.75, "rgba(70,130,235," + (0.03 * kb) + ")"); gb.addColorStop(1, "rgba(60,120,230,0)")
                            c.fillStyle = gb; c.fillRect(0, 0, width, height)
                        }
                    }
                }

                focus: true
                Keys.onEscapePressed: root.close()
                Keys.onTabPressed: root.cycleTab(1)
                Keys.onBacktabPressed: root.cycleTab(-1)
                Keys.onPressed: e => {
                    if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { const t = root.tabAt(e.key - Qt.Key_0); if (t) root.setTab(t) }
                }
            }

            ColumnLayout {
                id: content
                transform: Translate { id: contentShift; x: 0 }
                ParallelAnimation {
                    id: tabIn
                    NumberAnimation { id: slideX; target: contentShift; property: "x"; to: 0; duration: 220; easing.type: Easing.OutCubic }
                    NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutQuad }
                }
                anchors {
                    fill: bodyFill
                    leftMargin: 26; rightMargin: 26
                    topMargin: 30; bottomMargin: 24
                }
                spacing: 16

                // Every tab lives in one scroll area capped to the screen:
                // below the cap it's inert; past it the tab scrolls (fade at
                // the bottom) and the footer stays put. Any tab, any size.
                Flickable {
                    id: scroller
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: tabsCol.implicitHeight
                    clip: contentHeight > height
                    interactive: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    Connections { target: root; function onTabChanged() { scroller.contentY = 0 } }

                    ColumnLayout {
                        id: tabsCol
                        Component.onCompleted: root.measure = () => { let o = []; for (const c of tabsCol.children) o.push(Math.round(c.implicitHeight)); return o.join(" ") }
                        width: scroller.width
                        spacing: 16

                        TrayTab {
                            Layout.fillWidth: true
                            visible: root.tab === "tray"
                            active: root.open && root.tab === "tray"
                        }
                        KeysTab {
                            Layout.fillWidth: true
                            visible: root.tab === "keys"
                            active: root.open && root.tab === "keys"
                            // room below the bar minus filter box, footer and margins
                            maxListHeight: Theme.panelH - 150
                            onCloseRequested: root.close()
                            onCycle: dir => root.cycleTab(dir)
                        }
                        CaptureTab {
                            id: captureTab
                            Layout.fillWidth: true
                            visible: root.tab === "capture"
                            active: root.open && root.tab === "capture"
                            onCloseRequested: root.close()
                            onCycle: dir => root.cycleTab(dir)
                        }
                        AudioTab {
                            Layout.fillWidth: true
                            visible: root.tab === "audio"
                            active: root.open && root.tab === "audio"
                        }
                        NetworkTab {
                            id: networkTab
                            Layout.fillWidth: true
                            visible: root.tab === "network"
                            active: root.open && root.tab === "network"
                        }
                        SystemTab {
                            Layout.fillWidth: true
                            visible: root.tab === "system"
                            active: root.open && root.tab === "system"
                        }
                        TimeTab {
                            Layout.fillWidth: true
                            visible: root.tab === "time"
                            active: root.open && root.tab === "time"
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: -40
                    implicitHeight: 24
                    z: 1
                    visible: scroller.contentHeight > scroller.height && !scroller.atYEnd
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: "#1a1c2a" }
                    }
                }

                // Footer: hand-off to the full tools.
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    T {
                        role: "caption"
                        visible: root.tab !== "tray"
                        readonly property var cmd: ({ tray: [], capture: ["xdg-open", Quickshell.env("HOME") + "/Videos/Recordings"], keys: ["kitty", "-e", "sh", "-c", "${EDITOR:-vim} ~/.config/waybar/keybinds.txt"],
                                                      audio: ["pavucontrol"], network: ["kitty", "-e", "nmtui"],
                                                      system: ["kitty", "-e", "htop"], time: ["xdg-open", "https://wttr.in"] })[root.tab]
                        text: ({ tray: "", capture: "recordings", keys: "edit keybinds.txt", audio: "pavucontrol", network: "nmtui", system: "htop", time: "wttr.in" })[root.tab] + " ↗"
                        color: footHov.hovered ? Theme.title : Theme.textDim
                        HoverHandler { id: footHov; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: {
                                Quickshell.execDetached(parent.cmd)
                                root.close()
                            }
                        }
                    }
                }
            }
        }

        // The arrival smoke: plain transparent smoke laid over the finished panel, which is drawn straight to the
        // screen underneath. Its progress runs on the render thread from the click. It is drawn into a layer at
        // Theme.smokeScale of the screen's pixels (0.5 = a quarter of the work; smoke is soft, so it should not show).
        ShaderEffect {
            id: smokeOver
            x: frame.x - 24; y: 0; width: frame.width + 48; height: frame.height + 30
            visible: frame.smoking || root.smokeDbg >= 0
            property real progress: 0
            property point origin: Qt.point(frame.x - 24, 0)
            property point lightPos: Qt.point(Theme.lightX, 26)
            property size size: Qt.size(width, height)
            property vector4d rect: Qt.vector4d(panel.panelX, root.barBottom + panel.gap, root.panelW, Theme.panelH)
            fragmentShader: "shaders/smokefx-v10.frag.qsb"
            layer.enabled: Theme.smokeScale < 0.99
            layer.smooth: true
            layer.textureSize: Qt.size(Math.ceil(width * (panel.screen?.devicePixelRatio ?? 1.25) * Theme.smokeScale), Math.ceil(height * (panel.screen?.devicePixelRatio ?? 1.25) * Theme.smokeScale))
            UniformAnimator { id: smokeRun; target: smokeOver; uniform: "progress"; to: 1 }
            function play(p0) { smokeRun.stop(); progress = p0; smokeRun.from = p0; smokeRun.duration = (1 - p0) * root.smokeDur; smokeRun.start() }
            Connections { target: root; function onSmokeDbgChanged() { if (root.smokeDbg >= 0) { smokeRun.stop(); smokeOver.progress = root.smokeDbg } } }
        }
    }
}
