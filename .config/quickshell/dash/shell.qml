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

    function close() { open = false }

    IpcHandler {
        target: "dash"
        function toggle(tab: string): void {
            if (root.open && root.tab === tab) { root.close(); return }
            root.setTab(tab)
            root.open = true
        }
        function close(): void { root.close() }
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

    // Click-outside catcher: everything below the bar's reserved zone.
    PanelWindow {
        visible: root.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "quickshell:catcher"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.close()
        }
    }

    // Where waybar's groups sit (logical px), measured by calibrate.sh.
    FileView {
        id: geoFile
        path: Quickshell.shellDir + "/bar-groups.json"
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var geo: { try { return JSON.parse(geoFile.text()) } catch (e) { return null } }
    readonly property real barBottom: geo?.barBottom ?? 42
    readonly property real screenW: geo?.screenWidth ?? 2048
    readonly property real panelW: 820       // every tab is laid out for this width

    PanelWindow {
        id: panel
        visible: root.open
        color: "transparent"

        // A full-width strip over the bar; the panel (frame) sits flush with
        // the left or right corner, on the side of the active group, so the
        // outline can rise around it. Only the body takes input (see mask):
        // clicks on the bar still reach waybar.
        anchors { top: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        margins { top: 0 }
        // The window is a fixed full-screen-height surface while open and the
        // panel is drawn inside it, so switching tabs never resizes the layer
        // surface (resizes mid-animation flashed stale strips below the
        // panel). The transparent area is outside the input mask, so clicks
        // there fall through to the click-outside catcher.
        // tallest the tab area may get: screen minus bar, the content's top
        // margin (16), footer (~16 + 16 spacing), bottom margin (34) and air
        readonly property real maxTabsH: (screen?.height ?? 1152) - root.barBottom - 120
        readonly property real targetBodyH: content.implicitHeight + 34
        property real bodyH: targetBodyH
        Behavior on bodyH {
            enabled: panel.visible
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        implicitHeight: screen?.height ?? 1152
        mask: Region { item: bodyFill }

        WlrLayershell.namespace: "quickshell:dash"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        property int lastIndex: 0
        readonly property var group: root.geo?.groups?.[root.tab] ?? null
        readonly property bool onLeft: root.sideOf(root.tab) === "left"
        readonly property real panelX: onLeft ? 0 : width - root.panelW
        property real tabL: group ? group.x - panelX : root.panelW - 90
        property real tabR: group ? group.x + group.w - panelX : root.panelW
        Behavior on tabL { enabled: !root.jump; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on tabR { enabled: !root.jump; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        function refade() { fadeIn.restart() }

        onVisibleChanged: if (visible) fadeIn.restart()
        // the Keys tab focuses its filter box; other tabs give focus back to
        // the body so Esc / Tab / number keys work
        Connections {
            target: root
            function onTabChanged() {
                if (root.tab !== "keys") bodyFill.forceActiveFocus()
                // new tab's content slides in from the side we're moving toward
                const dir = Math.sign(root.tabIndex - panel.lastIndex) || 1
                panel.lastIndex = root.tabIndex
                if (panel.visible) { slideX.from = 16 * dir; tabIn.restart() }
            }
            function onOpenChanged() {
                panel.lastIndex = root.tabIndex
                if (root.open && root.tab !== "keys") bodyFill.forceActiveFocus()
            }
        }

        Item {
            id: frame
            x: panel.panelX
            width: root.panelW
            height: root.barBottom + panel.bodyH
            clip: true
            NumberAnimation { id: fadeIn; target: frame; property: "opacity"; from: 0; to: 1; duration: 140 }

            readonly property real railY: root.barBottom - 1

            // Body. The tab part above it is waybar's own group background
            // (same colour, from dash-active.css); this strip covers the bar's
            // bottom border between the tab's sides so the two read as one.
            Rectangle {
                id: bodyFill
                y: frame.railY
                width: parent.width
                height: parent.height - y
                bottomLeftRadius: 15; bottomRightRadius: 15
                color: Theme.bg

                focus: true
                Keys.onEscapePressed: root.close()
                Keys.onTabPressed: root.cycleTab(1)
                Keys.onBacktabPressed: root.cycleTab(-1)
                Keys.onPressed: e => {
                    if (e.key >= Qt.Key_1 && e.key < Qt.Key_1 + root.tabs.length) root.setTab(root.tabs[e.key - Qt.Key_1][0])
                }
            }
            Rectangle {
                x: panel.tabL; y: frame.railY - 3
                width: panel.tabR - panel.tabL; height: 4
                color: Theme.bg
            }

            // soft glow, then the crisp line
            TabOutline {
                anchors.fill: parent
                railY: frame.railY; tabTop: (panel.group?.y ?? 0) + 1
                tabL: panel.tabL; tabR: panel.tabR
                lineWidth: 6
                color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.12)
            }
            TabOutline {
                anchors.fill: parent
                railY: frame.railY; tabTop: (panel.group?.y ?? 0) + 1
                tabL: panel.tabL; tabR: panel.tabR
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
                    left: parent.left; right: parent.right; top: parent.top
                    leftMargin: 22; rightMargin: 22
                    topMargin: root.barBottom + 16
                }
                spacing: 16

                // Every tab lives in one scroll area capped to the screen:
                // below the cap it's inert; past it the tab scrolls (fade at
                // the bottom) and the footer stays put. Any tab, any size.
                Flickable {
                    id: scroller
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(tabsCol.implicitHeight, panel.maxTabsH)
                    contentHeight: tabsCol.implicitHeight
                    clip: contentHeight > height
                    interactive: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    Connections { target: root; function onTabChanged() { scroller.contentY = 0 } }

                    ColumnLayout {
                        id: tabsCol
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
                            maxListHeight: (panel.screen?.height ?? 1152) - root.barBottom - 200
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
                    visible: scroller.contentHeight > scroller.height && !scroller.atYEnd
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: Theme.bg }
                    }
                }

                // Footer: hand-off to the full tools.
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Text {
                        visible: root.tab !== "tray"
                        readonly property var cmd: ({ tray: [], capture: ["xdg-open", Quickshell.env("HOME") + "/Videos/Recordings"], keys: ["kitty", "-e", "sh", "-c", "${EDITOR:-vim} ~/.config/waybar/keybinds.txt"],
                                                      audio: ["pavucontrol"], network: ["kitty", "-e", "nmtui"],
                                                      system: ["kitty", "-e", "htop"], time: ["xdg-open", "https://wttr.in"] })[root.tab]
                        text: ({ tray: "", capture: "recordings", keys: "edit keybinds.txt", audio: "pavucontrol", network: "nmtui", system: "htop", time: "wttr.in" })[root.tab] + " ↗"
                        color: footHov.hovered ? Theme.goldSoft : Theme.dim
                        font { family: Theme.font; pixelSize: 11 }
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
    }
}
