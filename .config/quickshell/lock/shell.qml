// Lock screen (replaces hyprlock). Same face as the SDDM login theme:
// face/Face.qml. Started by hypridle's lock_cmd (`qs -c lock`).
//
// Safety: ext-session-lock fails CLOSED -- if this process dies while
// locked, Hyprland keeps the screen locked (misc.allow_session_lock_restore
// lets a new locker take over). From a TTY: `hyprlock` or `qs -c lock`.
//
// Preview without locking: LOCK_PREVIEW=1 qs -c lock   (an overlay window;
// `qs -c lock ipc call lock quit` or Esc twice closes it)
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pam
import "face"

ShellRoot {
    id: root

    readonly property bool preview: Quickshell.env("LOCK_PREVIEW") === "1"

    // ---- state shared by every screen's face ----
    property bool busy: false
    property string message: ""
    property bool messageIsError: false
    property bool caps: false
    signal failed()

    // ---- auth (PAM, same stack as hyprlock: /etc/pam.d/hyprlock -> login) ----
    property string pending: ""
    PamContext {
        id: pam
        config: "hyprlock"
        onResponseRequiredChanged: {
            if (!responseRequired) return
            respond(root.pending)
            root.pending = ""
        }
        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) { root.unlock(); return }
            root.message = result === PamResult.MaxTries ? "too many attempts" : "wrong password"
            root.messageIsError = true
            root.failed()
        }
        onError: err => {
            root.busy = false
            root.message = "authentication error"
            root.messageIsError = true
            root.failed()
        }
    }
    function auth(pw) {
        if (busy) return
        message = ""; messageIsError = false
        busy = true
        pending = pw
        pam.start()
    }

    function unlock() {
        lockedHint.run(false)
        lock.locked = false
        quitTimer.start()
    }
    Timer { id: quitTimer; interval: 300; onTriggered: Qt.quit() }

    // logind LockedHint: hypridle (inhibit_sleep = 3) holds suspend until it's set
    Process {
        id: lockedHint
        function run(v) {
            command = ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
                       "org.freedesktop.login1.Session", "SetLockedHint", "b", v ? "true" : "false"]
            running = true
        }
    }

    // ---- caps lock (keyboard LED, polled) ----
    property string capsPath: ""
    Process {
        running: true
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock | head -1"]
        stdout: StdioCollector { onStreamFinished: root.capsPath = text.trim() ? text.trim() + "/brightness" : "" }
    }
    FileView {
        id: capsFile
        path: root.capsPath
        printErrors: false
        onLoaded: root.caps = text().trim() === "1"
    }
    Timer { interval: 150; repeat: true; running: root.capsPath !== ""; onTriggered: capsFile.reload() }

    // ---- read-only readouts for the right side (lockstats.sh: hardware
    // aggregates + cached weather; no names/content, no network) ----
    property var stats: ({})
    // Day or night, for the face: normally it goes by the sun. The dash can be held at one (dash theme day|night), and
    // before the first readings are in (they carry the sun times) what the dash last showed is the best guess.
    FileView { id: themeMode; path: Quickshell.env("HOME") + "/.local/state/dash/theme-mode"; printErrors: false; blockLoading: true }
    FileView { id: themeNow; path: Quickshell.env("HOME") + "/.local/state/dash/theme-now"; printErrors: false; blockLoading: true }
    readonly property string dayHint: {
        const held = (themeMode.text() ?? "").trim(), now = (themeNow.text() ?? "").trim()
        if (held === "day" || held === "night") return held
        return stats.sunrise === undefined && (now === "day" || now === "night") ? now : ""
    }
    property bool fakeDay: false
    property bool forceGrid: false
    property real fakeMin: -1                  // preview: pretend time (minutes after midnight)
    NumberAnimation { id: lapse; target: root; property: "fakeMin"; from: 0; to: 1439.9 }
    property var ringGeom: null
    property var spiralGeom: null
    property int replayN: 0
    property real prevTotal: 0
    property real prevIdle: 0
    function wxGlyph(code) {
        const c = parseInt(code)
        if (c === 113) return "\udb81\udd99"
        if (c === 116) return "\udb81\udd95"
        if (c === 119 || c === 122) return "\udb81\udd90"
        if ([143, 248, 260].includes(c)) return "\udb81\udd91"
        if ([200, 386, 389, 392, 395].includes(c)) return "\udb81\udd93"
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371].includes(c)) return "\udb81\udd98"
        return "\udb81\udd97"
    }
    Process {
        id: statsProc
        command: [Quickshell.shellDir + "/lockstats.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                let j
                try { j = JSON.parse(text) } catch (e) { return }
                const y = j.sys ?? {}, o = {}
                if (root.prevTotal > 0 && y.cpuTotal > root.prevTotal)
                    o.cpu = 1 - (y.cpuIdle - root.prevIdle) / (y.cpuTotal - root.prevTotal)
                else if (root.stats.cpu !== undefined) o.cpu = root.stats.cpu
                root.prevTotal = y.cpuTotal ?? 0; root.prevIdle = y.cpuIdle ?? 0
                const gb = kb => (kb / 1048576).toFixed(1)
                if (y.cpuTemp !== undefined) o.cpuTemp = y.cpuTemp
                if (y.memTotal) { o.mem = 1 - y.memAvail / y.memTotal; o.memText = gb(y.memTotal - y.memAvail) + "G used" }
                if (y.swapTotal) { o.swap = 1 - y.swapFree / y.swapTotal; o.swapText = gb(y.swapTotal - y.swapFree) + " / " + gb(y.swapTotal) + "G zram" }
                if (y.igpuBusy !== undefined) { o.igpu = y.igpuBusy / 100; o.igpuTemp = y.igpuTemp }
                if (y.dgpuState) { o.dgpuAwake = y.dgpuState === "active"; o.dgpu = (y.dgpuUtil ?? 0) / 100; o.dgpuText = (y.dgpuTemp ?? 0) + "°C · " + Math.round(y.dgpuPower ?? 0) + "W" }
                const root_ = (y.disks ?? []).find(d => d.mount === "/")
                if (root_) { o.disk = root_.used / root_.size; o.diskText = Math.round(root_.used / 1e9) + "G / " + (root_.size / 1e12).toFixed(1) + "T" }
                if (y.batCap !== undefined) {
                    o.bat = y.batCap / 100
                    o.batCharging = y.batStatus !== "Discharging"
                    o.batText = y.batStatus === "Discharging" ? ((y.batPower ?? 0) / 1e6).toFixed(1) + "W draw" : y.batStatus === "Charging" ? "charging" : "plugged in"
                }
                if (j.volume !== null && j.volume !== undefined) { o.volume = j.volume; o.muted = j.muted }
                if (j.brightness !== null && j.brightness !== undefined) o.brightness = Math.pow(j.brightness, 0.25)   // perceived, like the dash
                const w = j.weather ?? {}
                if (w.temp) { o.weatherTemp = w.temp; o.weatherDesc = w.desc; o.weatherGlyph = root.wxGlyph(w.code) }
                if (w.sunrise !== undefined) { o.sunrise = w.sunrise; o.sunset = w.sunset }
                if (root.fakeDay) { const n = new Date(); const m = n.getHours() * 60 + n.getMinutes(); o.sunrise = m - 380; o.sunset = m + 150 }
                root.stats = o
            }
        }
    }
    Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!statsProc.running) statsProc.running = true }

    IpcHandler {
        target: "lock"
        // preview / testing helpers
        function quit(): void { if (root.preview) Qt.quit() }
        function setMessage(m: string, isError: string): void { if (root.preview) { root.message = m; root.messageIsError = isError === "true" } }
        function setCaps(on: string): void { if (root.preview) { root.capsPath = ""; root.caps = on === "true" } }
        function shake(): void { if (root.preview) root.failed() }
        // preview only: run a password through PAM (never available when really locked)
        function testAuth(pw: string): void { if (root.preview) root.auth(pw) }
        // preview only: pretend it's mid-afternoon on the daylight curve
        // preview only: move/resize/turn the day-night ring live
        function ring(cx: string, cy: string, r: string, rot: string): void {
            if (root.preview) root.ringGeom = { cx: +cx, cy: +cy, r: +r, rot: +rot }
        }
        // preview only: golden spiral eye x/y, outer radius, start angle, sweep (deg)
        function spiral(ex: string, ey: string, r0: string, start: string, sweep: string): void {
            if (root.preview) root.spiralGeom = { ex: +ex, ey: +ey, r0: +r0, start: +start, sweep: +sweep }
        }
        // preview only: replay the construction animation
        function replay(): void { if (root.preview) root.replayN++ }
        // preview only: show a given time (minutes after midnight; -1 = real)
        // preview only: show the spiral's geometry grid as if hovered
        function grid(on: string): void { if (root.preview) root.forceGrid = on === "true" }
        function fakeTime(min: string): void { if (root.preview) root.fakeMin = +min }
        // preview only: run a whole day, midnight to midnight, in N seconds
        function timelapse(seconds: string): void {
            if (!root.preview) return
            lapse.duration = (+seconds) * 1000
            lapse.restart()
        }
        function fakeDay(): void { if (root.preview) root.fakeDay = true }
        function state(): string { return root.preview ? JSON.stringify({ busy: root.busy, message: root.message }) : "" }
    }

    // ---- the lock ----
    WlSessionLock {
        id: lock
        locked: !root.preview
        onSecureChanged: if (secure) lockedHint.run(true)

        WlSessionLockSurface {
            id: surface
            color: "#1f2030"
            LockFace { anchors.fill: parent; screenRef: surface.screen; lockRoot: root }
        }
    }

    // ---- preview: same face in an overlay window, nothing locked ----
    Variants {
        model: root.preview ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            color: "#1f2030"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:lock-preview"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            LockFace { anchors.fill: parent; screenRef: win.screen; lockRoot: root }
        }
    }
}
