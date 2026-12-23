// The weather, fetched once for everyone (the Time tab shows it; the night light wants sunrise and sunset).
// weather.sh asks wttr.in by IP and caches for 20 minutes, so polling it every 10 is cheap.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: wx
    readonly property var data: poll.value                       // { now, days[], stale, age, error }
    readonly property var today: (data.days ?? [])[0] ?? ({})
    readonly property real sunrise: parseT(today.sunrise)        // minutes after midnight; NaN until known
    readonly property real sunset: parseT(today.sunset)
    function refresh() { poll.now() }
    function parseT(s) {                                         // "07:54 AM" -> minutes
        const m = /(\d+):(\d+)\s*(AM|PM)/.exec(s ?? "")
        if (!m) return NaN
        return (parseInt(m[1]) % 12 + (m[3] === "PM" ? 12 : 0)) * 60 + parseInt(m[2])
    }
    function hhmm(min) { if (isNaN(min)) return "--:--"; const h = Math.floor(min / 60), m = Math.round(min % 60); return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m }
    JsonPoll { id: poll; command: [Quickshell.shellDir + "/weather.sh"]; interval: 10 * 60 * 1000 }
}
