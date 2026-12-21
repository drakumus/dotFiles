// Laptop hardware the dash reads and drives: screen brightness, keyboard
// backlight, battery charge limit, AC state and caps lock. Shared by the
// System tab and the OSD.
//
// Keyboard backlight follows the charger: plugging in sets it to the gold
// (#dec38b) static effect at the level last used on AC; unplugging remembers
// that level and turns it off. It only acts on plug/unplug, so changing the
// level by hand in between is respected.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: hw

    // ---- screen brightness (perceived 0..1, same curve as brightnessctl -e4) ----
    readonly property string blDir: "/sys/class/backlight/amdgpu_bl1"
    property real blRaw: 0
    property real blMax: 1
    readonly property real brightness: blMax > 0 ? Math.pow(blRaw / blMax, 1 / 4) : 0

    // Read the real value. FileView.reload() is async (text() right after it
    // returns the previous read), so this uses a tiny process and an
    // optional callback that runs once the fresh value is in.
    function refreshBrightness(force, then) {
        // while our own writes are in flight the sysfs value is stale; keep
        // showing what we asked for instead of snapping back
        if (!force && (blWriter.running || Date.now() - lastWrite < 600)) { if (then) then(); return }
        if (then) blReader.callbacks.push(then)
        if (!blReader.running) blReader.running = true
    }
    Process {
        id: blReader
        property var callbacks: []
        command: ["cat", hw.blDir + "/brightness", hw.blDir + "/max_brightness"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split(/\s+/).map(x => parseInt(x))
                if (v.length === 2 && v[1] > 0) { hw.blRaw = v[0]; hw.blMax = v[1] }
                const cbs = blReader.callbacks; blReader.callbacks = []
                for (const f of cbs) f()
            }
        }
    }
    // apply a level (no learning). Writes are coalesced: one brightnessctl
    // at a time, and only the latest requested level is sent next, so
    // out-of-order processes can't leave the screen on an old value.
    property real wantLevel: -1
    property real sentLevel: -1
    property double lastWrite: 0
    function applyBrightness(v) {
        v = Math.round(Math.max(0.02, Math.min(1, v)) * 100) / 100
        blRaw = Math.round(blMax * Math.pow(v, 4))          // optimistic
        wantLevel = v
        lastWrite = Date.now()
        if (!blWriter.running) writeNext()
    }
    function writeNext() {
        if (wantLevel < 0 || wantLevel === sentLevel) return
        sentLevel = wantLevel
        blWriter.command = ["brightnessctl", "-q", "-e4", "-n2", "set", Math.round(wantLevel * 100) + "%"]
        blWriter.running = true
    }
    Process {
        id: blWriter
        onExited: { hw.lastWrite = Date.now(); hw.writeNext() }
    }
    // the user moved it (dash slider): apply, and teach auto
    function setBrightness(v) {
        userTouched = Date.now()
        applyBrightness(v)
        learn(Math.max(0.02, Math.min(1, v)))
        autoApplied = Math.round(Math.max(0.02, Math.min(1, v)) * 100) / 100
    }
    // the user used the brightness keys (already applied by brightnessctl)
    function brightnessKeyed() { userTouched = Date.now(); refreshBrightness(true, () => learn(brightness)) }
    property double userTouched: 0

    // ---- auto brightness (no light sensor on this laptop: follows the sun) ----
    // Two remembered levels, day and night; eases between them over ~40 min
    // around sunset/sunrise (times from NightLight). Adjusting brightness
    // while auto is on updates the level for the current part of the day.
    property bool autoBrightness: false
    property real dayLevel: 0.8
    property real nightLevel: 0.35
    readonly property real nightness: {
        const m = NightLight.nowMin, rise = NightLight.sunrise, set = NightLight.sunset, r = 20
        if (m >= rise + r && m <= set - r) return 0
        if (m >= set + r || m <= rise - r) return 1
        if (m > set - r) return (m - (set - r)) / (2 * r)
        return 1 - (m - (rise - r)) / (2 * r)
    }
    readonly property real autoTarget: dayLevel + (nightLevel - dayLevel) * nightness
    function learn(v) {
        if (!autoBrightness) return
        autoApplied = v
        if (nightness < 0.5) dayLevel = v; else nightLevel = v
        saveAuto()
    }
    function setAuto(on) {
        autoBrightness = on
        userTouched = Date.now()
        if (on) refreshBrightness(true, () => {
            if (nightness < 0.5) dayLevel = brightness; else nightLevel = brightness
            autoApplied = brightness
            saveAuto()
        })
        else saveAuto()
    }
    // only the minute timer moves brightness, never a reaction to the user,
    // and it leaves it alone for 10 s after the user touched it
    property real autoApplied: -1
    function autoStep() {
        if (Date.now() - userTouched < 10000) return
        refreshBrightness(false, autoDecide)
    }
    function autoDecide() {
        // changed by something else since auto last set it (keys, another
        // tool): that's the user's choice, learn it instead of overriding
        const ref = autoApplied >= 0 ? autoApplied : autoTarget
        if (Math.abs(brightness - ref) > 0.02 && Math.abs(brightness - autoTarget) > 0.02) {
            learn(brightness)
            autoApplied = brightness
            return
        }
        if (Math.abs(autoTarget - brightness) > 0.012) { applyBrightness(autoTarget); autoApplied = autoTarget }
        else autoApplied = brightness
    }
    // human-readable state for the System tab
    readonly property string autoStatus: {
        const pct = v => Math.round(v * 100) + "%"
        const n = nightness
        const phase = n <= 0 ? "day" : n >= 1 ? "night" : (NightLight.nowMin > 720 ? "dimming" : "brightening")
        const now = phase === "day" ? "day level " + pct(dayLevel)
                  : phase === "night" ? "night level " + pct(nightLevel)
                  : phase + " " + pct(autoTarget) + " → " + pct(phase === "dimming" ? nightLevel : dayLevel)
        const next = phase === "day" ? "night " + pct(nightLevel) + " from " + NightLight.hhmm(NightLight.sunset - 20)
                   : phase === "night" ? "day " + pct(dayLevel) + " from " + NightLight.hhmm(NightLight.sunrise - 20) : ""
        return now + (next ? "  ·  " + next : "")
    }
    Timer { interval: 60 * 1000; repeat: true; running: hw.autoBrightness; onTriggered: hw.autoStep() }
    FileView { id: autoStore; path: Quickshell.env("HOME") + "/.cache/dash/brightness.json"; blockLoading: true; printErrors: false }
    function saveAuto() { autoStore.setText(JSON.stringify({ auto: autoBrightness, day: dayLevel, night: nightLevel }) + "\n") }
    Component.onCompleted: {
        try {
            const j = JSON.parse(autoStore.text())
            dayLevel = j.day ?? dayLevel; nightLevel = j.night ?? nightLevel
            autoBrightness = !!j.auto
        } catch (e) {}
        refreshBrightness()
    }

    // ---- keyboard backlight: 0 off .. 3 high ----
    readonly property var kbdNames: ["off", "low", "med", "high"]
    property int kbd: 0
    property int kbdOnAC: 2
    function refreshKbd() { kbdFile.reload() }          // value lands in onLoaded
    function setKbd(level) {
        kbd = level
        Quickshell.execDetached(["asusctl", "leds", "set", kbdNames[level]])
    }
    FileView {
        id: kbdFile
        path: "/sys/class/leds/asus::kbd_backlight/brightness"
        printErrors: false
        onLoaded: hw.kbd = parseInt(text()) || 0
    }

    // ---- caps lock ----
    // Watched, not announced: the dash reads the caps lock LED every 120 ms
    // (an in-process sysfs read) and emits capsToggled on a change. A
    // Hyprland Caps_Lock bind was unreliable (caps lock changes the very
    // modifier state the bind is matched against).
    property bool caps: false
    property bool capsKnown: false
    signal capsToggled()
    function refreshCaps(then) { if (then) then() }      // kept for the old IPC path
    property string capsPath: ""
    Process {
        running: true
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock | head -1"]
        stdout: StdioCollector { onStreamFinished: hw.capsPath = text.trim() ? text.trim() + "/brightness" : "" }
    }
    FileView {
        id: capsFile
        path: hw.capsPath
        printErrors: false
        onLoaded: {
            const on = text().trim() !== "0" && text().trim() !== ""
            if (!hw.capsKnown) { hw.caps = on; hw.capsKnown = true; return }
            if (on !== hw.caps) { hw.caps = on; hw.capsToggled() }
        }
    }
    Timer {
        interval: 120
        repeat: true
        running: hw.capsPath !== ""
        onTriggered: capsFile.reload()
    }

    // ---- AC + keyboard-follows-charger (+ the bar battery outline) ----
    property bool onAC: true
    property bool acKnown: false
    // charge limit: fixed at 80% with asusctl, deliberately no UI
    FileView {
        id: acFile
        path: "/sys/class/power_supply/AC0/online"
        printErrors: false
        onLoaded: {
            const now = text().trim() === "1"
            if (hw.acKnown && now !== hw.onAC) {
                if (now) {
                    Quickshell.execDetached(["sh", "-c", "asusctl aura effect static -c dec38b && asusctl leds set " + hw.kbdNames[hw.kbdOnAC]])
                    hw.kbd = hw.kbdOnAC
                } else {
                    if (hw.kbd > 0) hw.kbdOnAC = hw.kbd      // kbd is kept current by the System tab / setKbd
                    hw.setKbd(0)
                }
            }
            if (hw.acKnown && now !== hw.onAC) Quickshell.execDetached(["pkill", "-RTMIN+12", "-x", "waybar"])  // bar battery outline
            hw.onAC = now
            hw.acKnown = true
        }
    }
    // Instant: udev announces plug/unplug (power_supply events); re-read then.
    // The slow poll below is only a fallback in case the monitor dies.
    Process {
        id: acEvents
        running: true
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=power_supply"]
        stdout: SplitParser { onRead: line => { if (line.indexOf("power_supply") >= 0) acDebounce.restart() } }
        onExited: acRestart.start()
    }
    Timer { id: acDebounce; interval: 150; onTriggered: { acFile.reload(); Quickshell.execDetached(["pkill", "-RTMIN+12", "-x", "waybar"]) } }
    Timer { id: acRestart; interval: 5000; onTriggered: acEvents.running = true }
    Timer {
        interval: 15000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: acFile.reload()
    }
}
