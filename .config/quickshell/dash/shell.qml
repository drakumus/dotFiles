//@ pragma IconTheme Papirus-Dark
// The dash: the crafted bar along the top and the stone panel that hangs under it.
// Tabs: Tray, Keys (left crystals); Capture, Audio, Network, System, Time (right crystals).
//
// Driven by clicks on the bar's crystals and over IPC (Hyprland binds, toggle.sh):
//   qs -c dash ipc call dash toggle <tab>
// Clicking the crystal whose tab is showing closes the panel; another crystal switches tabs. Esc or a click
// anywhere off the slab closes it. The panel's window is always on screen (see `panel`); closed, it shows
// nothing and takes no input.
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
    // dash tab at bar position n (1-based, left to right)
    function tabAt(n) { return Dims.tabOrder[n - 1] ?? "" }
    function cycleTab(dir) { setTab(tabs[(tabIndex + dir + tabs.length) % tabs.length][0]) }
    // Switching to a tab on the other side of the bar (or opening) moves the
    // panel: nothing slides or cross-fades, it fades in instead.
    property bool jump: false
    function sideOf(t) { return Dims.onLeft(t) ? "left" : "right" }
    function setTab(t) {
        if (!open || sideOf(t) !== sideOf(tab)) {
            jump = true
            Qt.callLater(() => jump = false)
            if (open) panel.refade()
        }
        tab = t
    }

    function close() { kindleAt.stop(); flareOff.stop(); slowIgnite = false; flareHold = false; open = false }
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
        function smokeAt(p: string): void { root.smokeDbg = parseFloat(p) }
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
        // Demo/screenshot helper: open the password row for a network.
        function netPrompt(ssid: string): void { networkTab.promptSsid = ssid }
        // Set output volume 0..1 the same way the dial does (scriptable/testable).
        function setVolume(v: string): void {
            const node = Pipewire.defaultAudioSink
            if (node?.audio) node.audio.volume = Math.max(0, Math.min(1, parseFloat(v)))
        }
    }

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

    // Opening from closed starts the arrival: smoke pours from the tab's dark crystal, the crystal catches, and its
    // light drives the smoke off (see smokeOver, Light.qml, BarTab). Everything is timed from Arrival.t0.
    function toggleTab(t) {
        if (root.open && root.tab === t) { root.close(); return }
        if (root.open) { root.setTab(t); return }
        root.slowIgnite = true; kindleAt.restart()                  // before the tab changes: the crystal reads it as it starts to light
        root.flareHold = true; flareOff.restart()                   // ...and it flares until the smoke has gone
        root.setTab(t)
        Arrival.start()                                             // the arrival's clock starts now
        root.open = true
    }
    // The tab's crystal lights only once the smoke has covered the panel: its light then expands and drives the smoke off.
    // The crystal starts lighting at the click, on the render thread, over exactly the time the smoke takes to give
    // way, on a curve that stays dark almost to the end and then catches (BarTab.igniteMs). Timing: Arrival.qml.
    property bool slowIgnite: false
    property bool flareHold: false
    Timer { id: flareOff; interval: 1.05 * Arrival.dur; onTriggered: root.flareHold = false }      // after the arrival; the flare's own fade is scheduled in BarTab
    Timer { id: kindleAt; interval: Arrival.catchMs + 90; onTriggered: root.slowIgnite = false }
    BarStatus { id: barStatus }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: Dims.barWindowH
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: Dims.barH
            WlrLayershell.namespace: "quickshell:bar"
            WlrLayershell.layer: WlrLayer.Top
            CraftedBar {
                anchors.left: parent.left; anchors.right: parent.right
                activeTab: root.open ? root.tab : ""
                igniteMs: root.slowIgnite ? Arrival.catchMs : 130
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

    // Layout lives in Dims.qml. `geo` is the same information in the shape the popups and the OSD take.
    readonly property real screenW: Quickshell.screens[0]?.width ?? 2048
    readonly property var geo: {
        const g = {}
        for (const t of Dims.tabOrder) g[t] = { x: Dims.crystalX(t, screenW) - 26, w: 52 }
        return { barBottom: Dims.barH, screenWidth: screenW, groups: g }
    }
    readonly property real barBottom: Dims.barH
    readonly property real panelW: Dims.panelW       // every tab is laid out for this width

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
        // The panel is one fixed slab (Dims.panelH): tabs shorter than it leave
        // bare stone, taller ones scroll.
        readonly property real gap: Dims.panelGap
        readonly property real edge: Dims.panelEdge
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
        // The tab's crystal is the panel's light (Light.qml). When it changes with the panel open on the same side,
        // the light cross-fades from the old crystal; otherwise it jumps.
        readonly property real crystalX: Dims.crystalX(root.tab, root.screenW)
        onCrystalXChanged: Light.moveTo(crystalX, root.open && panel.settled && !root.jump)
        Component.onCompleted: Light.moveTo(crystalX, false)
        readonly property bool onLeft: root.sideOf(root.tab) === "left"
        readonly property real panelX: onLeft ? edge : root.screenW - root.panelW - edge      // from the screen, not the window: the window has no width until it is mapped
        function refade() { fadeIn.restart() }

        // true once the window has been up for a moment: until then nothing animates into place
        property bool settled: false
        Timer { id: settle; interval: 250; onTriggered: panel.settled = true }
        function arrived() {                               // the panel has just been opened
            settled = false
            frame.opacity = 1; frame.joinSmoke(); settle.restart()
            if (frame.smoking) Light.arrive()             // on the arrival's clock, with the orb and the smoke
            else Light.kindle()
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
                if (root.open) { slideX.from = 16 * dir; tabIn.restart() }      // the light cross-fades by itself (panel.onCrystalXChanged)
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
            height: root.barBottom + panel.gap + Dims.panelH + pad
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
                    const p = Arrival.progress()
                    if (p >= 1) { frame.smoke = 1; frame.smoking = false } else frame.smoke = Math.max(0, p)
                }
            }
            function joinSmoke() {
                const p0 = Arrival.progress()
                if (p0 < 0 || p0 >= 1) { smoke = 1; smoking = false; return }          // opened some other way: no smoke
                smoke = p0; smoking = true; smokeOver.play(p0)
            }

            // Body: the stone slab in its forged rim, hanging under the bar.
            Item {
                id: bodyFill
                x: frame.pad
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: {} }      // the slab itself: clicks stop here, they do not close
                y: root.barBottom + panel.gap
                width: root.panelW
                height: Dims.panelH
                // The stone is lit live: a normal map under one point light, the open tab's crystal (shaders/slab.frag).
                Image { id: slabNormal; anchors.fill: parent; source: "panel/slab-normal-640x970.png"; smooth: true; visible: false }
                ShaderEffect {
                    anchors.fill: parent
                    readonly property real ly: Light.y - (root.barBottom + panel.gap)       // the crystal, in the slab's own coordinates
                    property var source: slabNormal
                    property size size: Qt.size(width, height)
                    property point lightPos: Qt.point(Light.x - panel.panelX, ly)
                    property point lightPosB: Qt.point(Light.prevX - panel.panelX, ly)
                    property real gainA: Light.share
                    property real gainB: Light.prevGain
                    property real spread: Light.spread
                    property real reach: Light.reach
                    property real reachB: Light.fullReach
                    property real front: Light.front
                    property real lift: Light.lift
                    property real frontRamp: Light.frontRamp
                    property real hazeR: Light.hazeRadius
                    fragmentShader: "shaders/slab-v7.frag.qsb"
                }
                MetalRim { anchors.fill: parent; anchors.margins: -Dims.rimOverhang; broken: true; inset: 16; evenLight: true }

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
                            maxListHeight: Dims.panelH - 150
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
        // Arrival.smokeScale of the screen's pixels (half = a quarter of the work; smoke is soft, so it does not show).
        ShaderEffect {
            id: smokeOver
            x: frame.x - 24; y: 0; width: frame.width + 48; height: frame.height + 30
            visible: frame.smoking || root.smokeDbg >= 0
            property real progress: 0
            property point origin: Qt.point(frame.x - 24, 0)
            property point lightPos: Qt.point(Light.x, Light.y)
            property size size: Qt.size(width, height)
            property vector4d rect: Qt.vector4d(panel.panelX, root.barBottom + panel.gap, root.panelW, Dims.panelH)
            property real coverAt: Arrival.coverAt
            property real catchAt: Arrival.catchAt
            property real overhang: Dims.rimOverhang
            fragmentShader: "shaders/smoke-v11.frag.qsb"
            layer.enabled: true
            layer.smooth: true
            layer.textureSize: Qt.size(Math.ceil(width * (panel.screen?.devicePixelRatio ?? 1.25) * Arrival.smokeScale), Math.ceil(height * (panel.screen?.devicePixelRatio ?? 1.25) * Arrival.smokeScale))
            UniformAnimator { id: smokeRun; target: smokeOver; uniform: "progress"; to: 1 }
            function play(p0) { smokeRun.stop(); progress = p0; smokeRun.from = p0; smokeRun.duration = (1 - p0) * Arrival.dur; smokeRun.start() }
            Connections { target: root; function onSmokeDbgChanged() { if (root.smokeDbg >= 0) { smokeRun.stop(); smokeOver.progress = root.smokeDbg } } }
        }
    }
}
