// Night light via hyprsunset (started in hyprland.lua autostart).
// mode: "auto" = warm between sunset and sunrise (times from weather.sh /
// wttr.in, cached), "on" = always warm, "off". Mode and warmth persist in
// ~/.cache/dash/nightlight.json. Applied through `hyprctl hyprsunset ...`;
// re-applied every few minutes so it recovers if hyprsunset restarts.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: nl

    property string mode: "auto"
    property int temperature: 4800             // night warmth (K)
    property int dayTemperature: 6500          // day warmth (K); 6500 = no tint
    property real sunrise: 480                 // minutes after midnight (fallbacks)
    property real sunset: 1000
    property bool loaded: false

    property real nowMin: 0
    readonly property bool night: nowMin < sunrise || nowMin > sunset
    // manual day/night flip (System tab toggle); lasts until the next
    // sunrise/sunset, then the schedule takes over again
    property string override: ""               // "" | "day" | "night"
    onNightChanged: override = ""
    function toggle() { override = active ? "day" : "night" }
    readonly property bool active: override ? override === "night"
                                            : (mode === "on" || (mode === "auto" && night))

    function parseT(s) {
        const m = /(\d+):(\d+)\s*(AM|PM)/.exec(s ?? "")
        return m ? (parseInt(m[1]) % 12 + (m[3] === "PM" ? 12 : 0)) * 60 + parseInt(m[2]) : NaN
    }
    function hhmm(min) { const h = Math.floor(min / 60), m = Math.round(min % 60); return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m }

    // the tint in effect now: night level while active, day level in auto's
    // daytime, none when off
    readonly property int current: active ? temperature : (mode === "off" && !override ? 6500 : dayTemperature)
    function apply() {
        Quickshell.execDetached(current < 6500 ? ["hyprctl", "hyprsunset", "temperature", String(current)]
                                               : ["hyprctl", "hyprsunset", "identity"])
    }
    // coalesce slider drags into ~8 applies a second
    Timer { id: applySoon; interval: 120; onTriggered: nl.apply() }
    onCurrentChanged: if (loaded) applySoon.restart()
    onTemperatureChanged: if (loaded) save()
    onDayTemperatureChanged: if (loaded) save()
    onModeChanged: { override = ""; if (loaded) save() }

    // persistence
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.cache/dash/nightlight.json"
        blockLoading: true
        printErrors: false
    }
    function save() { store.setText(JSON.stringify({ mode: mode, temperature: temperature, day: dayTemperature }) + "\n") }
    Component.onCompleted: {
        try {
            const j = JSON.parse(store.text())
            if (j.mode) mode = j.mode
            if (j.temperature) temperature = j.temperature
            if (j.day) dayTemperature = j.day
        } catch (e) {}
        tick()
        loaded = true
        apply()
    }

    // sun times from the (cached) weather data
    Process {
        id: sun
        command: [Quickshell.shellDir + "/weather.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text).days[0]
                    const r = nl.parseT(d.sunrise), s = nl.parseT(d.sunset)
                    if (!isNaN(r)) nl.sunrise = r
                    if (!isNaN(s)) nl.sunset = s
                } catch (e) {}
            }
        }
    }
    Timer { interval: 30 * 60 * 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!sun.running) sun.running = true }

    function tick() { const d = new Date(); nowMin = d.getHours() * 60 + d.getMinutes() }
    Timer { interval: 60 * 1000; repeat: true; running: true; onTriggered: nl.tick() }
    Timer { interval: 5 * 60 * 1000; repeat: true; running: true; onTriggered: nl.apply() }
    // at login the dash starts before hyprsunset; retry shortly after start
    Timer { interval: 4000; running: true; onTriggered: nl.apply() }
    Timer { interval: 15000; running: true; onTriggered: nl.apply() }
}
