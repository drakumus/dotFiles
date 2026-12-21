// SDDM login theme: the same Face.qml as the Quickshell lock screen
// (~/.config/quickshell/lock). Installed by ../install-sddm.sh into
// /usr/share/sddm/themes/dash (face/ is copied next to this file).
import QtQuick
import QtQuick.Window
import "face"

Rectangle {
    id: root
    width: 2560
    height: 1440
    color: "#1f2030"

    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool busy: false
    property string message: ""

    // the user to log in: last one, else the first in the list
    readonly property string user: userModel.lastUser !== "" ? userModel.lastUser
                                   : (userModel.count > 0 ? userModel.data(userModel.index(0, 0), Qt.UserRole + 1) : "")

    function sessionName(i) { return sessionModel.data(sessionModel.index(i, 0), Qt.UserRole + 4) ?? "" }

    Face {
        id: face
        anchors.fill: parent
        mode: "login"
        // KWin (the greeter compositor) may scale the screen: art stays at 2 physical px
        pixel: 1 / Screen.devicePixelRatio
        userName: root.user
        busy: root.busy
        message: root.message
        messageIsError: true
        capsOn: keyboard.capsLock
        stats: root.stats
        onSubmit: pw => {
            root.message = ""
            root.busy = true
            sddm.login(root.user, pw, root.session)
        }

        ToolButton {
            u: face.u
            visible: sessionModel.rowCount() > 1
            text: "\uf2d0  " + root.sessionName(root.session)
            onClicked: root.session = (root.session + 1) % sessionModel.rowCount()
        }
        ToolButton { u: face.u; visible: sddm.canSuspend; text: "\uf186"; onClicked: sddm.suspend() }
        ToolButton { u: face.u; visible: sddm.canReboot; text: "\uf01e"; onClicked: sddm.reboot() }
        ToolButton { u: face.u; visible: sddm.canPowerOff; text: "\uf011"; onClicked: sddm.powerOff() }
    }

    // ---- read-only readouts (same right side as the lock) ----------------
    // The greeter runs as the sddm user with no shell access, so it reads the
    // world-readable /proc and /sys files directly (needs
    // QML_XHR_ALLOW_FILE_READ=1 in the greeter environment; install-sddm.sh
    // sets it). Hardware aggregates only. No disk/volume/weather here: there's
    // no session yet (weather lives in the user's cache).
    property var stats: ({})
    property real prevTotal: 0
    property real prevIdle: 0
    property var hw: ({})            // hwmon name -> dir, found once
    function rd(path) {
        try {
            const x = new XMLHttpRequest()
            x.open("GET", "file://" + path, false)
            x.send()
            return (x.responseText ?? "").trim()
        } catch (e) { return "" }
    }
    function findHwmon() {
        const m = {}
        for (let i = 0; i < 16; i++) {
            const n = rd("/sys/class/hwmon/hwmon" + i + "/name")
            if (n !== "" && !m[n]) m[n] = "/sys/class/hwmon/hwmon" + i
        }
        hw = m
    }
    function poll() {
        const o = {}
        const st = rd("/proc/stat").split("\n")[0].split(/\s+/).slice(1, 9).map(Number)
        if (st.length === 8) {
            const total = st.reduce((a, b) => a + b, 0), idle = st[3] + st[4]
            if (prevTotal > 0 && total > prevTotal) o.cpu = 1 - (idle - prevIdle) / (total - prevTotal)
            prevTotal = total; prevIdle = idle
        }
        const t = parseInt(rd((hw.k10temp ?? "/x") + "/temp1_input")); if (t) o.cpuTemp = Math.round(t / 1000)
        const mi = {}
        for (const l of rd("/proc/meminfo").split("\n")) { const p = l.split(/:\s+/); mi[p[0]] = parseInt(p[1]) }
        if (mi.MemTotal) { o.mem = 1 - mi.MemAvailable / mi.MemTotal; o.memText = ((mi.MemTotal - mi.MemAvailable) / 1048576).toFixed(1) + "G used" }
        if (mi.SwapTotal) { o.swap = 1 - mi.SwapFree / mi.SwapTotal; o.swapText = ((mi.SwapTotal - mi.SwapFree) / 1048576).toFixed(1) + " / " + (mi.SwapTotal / 1048576).toFixed(1) + "G zram" }
        for (let c = 0; c < 3; c++) {
            const b = rd("/sys/class/drm/card" + c + "/device/gpu_busy_percent")
            if (b !== "") { o.igpu = parseInt(b) / 100; break }
        }
        const gt = parseInt(rd((hw.amdgpu ?? "/x") + "/temp1_input")); if (gt) o.igpuTemp = Math.round(gt / 1000)
        const ds = rd("/sys/bus/pci/devices/0000:01:00.0/power/runtime_status")
        if (ds !== "") { o.dgpuAwake = ds === "active"; o.dgpu = 0; o.dgpuText = "awake" }
        const cap = rd("/sys/class/power_supply/BAT0/capacity")
        if (cap !== "") {
            const status = rd("/sys/class/power_supply/BAT0/status")
            o.bat = parseInt(cap) / 100
            o.batCharging = status !== "Discharging"
            o.batText = status === "Discharging" ? (parseInt(rd("/sys/class/power_supply/BAT0/power_now")) / 1e6).toFixed(1) + "W draw"
                      : status === "Charging" ? "charging" : "plugged in"
        }
        for (const bl of ["amdgpu_bl1", "amdgpu_bl0", "amdgpu_bl2", "intel_backlight", "nvidia_0"]) {
            const b = parseInt(rd("/sys/class/backlight/" + bl + "/brightness")), mx = parseInt(rd("/sys/class/backlight/" + bl + "/max_brightness"))
            if (mx > 0) { o.brightness = Math.pow(b / mx, 0.25); break }
        }
        stats = o
    }
    Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.poll() }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.message = "wrong password"
            face.fail()
            face.focusInput()
        }
    }
    Component.onCompleted: { findHwmon(); face.focusInput() }
}
