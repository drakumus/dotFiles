// What the dash does with the machine's hardware (Machine.qml reads and drives it): the brightness it learns and moves with the
// sun, the keyboard light following the charger, and caps lock. Shared by the System tab and the OSD.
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

    // ---- screen brightness ----
    readonly property real brightness: Machine.screen.level
    // the user moved it (dash slider): apply, and teach auto
    function setBrightness(v) {
        userTouched = Date.now()
        Machine.screen.set(v)
        learn(Math.max(0.02, Math.min(1, v)))
        autoApplied = Math.round(Math.max(0.02, Math.min(1, v)) * 100) / 100
    }
    // the user used the brightness keys (already applied by brightnessctl)
    function brightnessKeyed() { userTouched = Date.now(); Machine.screen.refresh(true, () => learn(brightness)) }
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
        if (on) Machine.screen.refresh(true, () => {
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
        Machine.screen.refresh(false, autoDecide)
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
        if (Math.abs(autoTarget - brightness) > 0.012) { Machine.screen.set(autoTarget); autoApplied = autoTarget }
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
        Machine.screen.refresh()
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

    // ---- the keyboard light follows the charger ----
    // charge limit: fixed at 80% with asusctl, deliberately no UI
    property int kbdOnAC: 2
    Connections {
        target: Machine.battery
        function onPlugged(on) {
            const kb = Machine.keyboard
            if (on) kb.lightUp(hw.kbdOnAC)
            else {
                if (kb.level > 0) hw.kbdOnAC = kb.level      // the level is kept current by the System tab / set()
                kb.set(0)
            }
        }
    }
}
