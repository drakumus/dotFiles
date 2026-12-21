// Time tab: clock + current weather, month calendar, sun arc, moon phase and a
// three-day forecast. Weather/sun times come from weather.sh (wttr.in, by IP,
// cached 20 min); the moon is computed locally so it works offline.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: tab
    spacing: 14

    property bool active: false
    property var now: new Date()
    property var w: ({})

    readonly property var today: (w.days ?? [])[0] ?? ({})
    readonly property real nowMin: now.getHours() * 60 + now.getMinutes() + now.getSeconds() / 60
    readonly property real sunriseMin: parseT(today.sunrise)
    readonly property real sunsetMin: parseT(today.sunset)
    readonly property bool isDay: isNaN(sunriseMin) ? (now.getHours() >= 7 && now.getHours() < 17)
                                                    : nowMin >= sunriseMin && nowMin <= sunsetMin

    // --- helpers ----------------------------------------------------------
    function pad(n) { return (n < 10 ? "0" : "") + n }
    function parseT(s) {                         // "07:54 AM" -> minutes
        const m = /(\d+):(\d+)\s*(AM|PM)/.exec(s ?? "")
        if (!m) return NaN
        return (parseInt(m[1]) % 12 + (m[3] === "PM" ? 12 : 0)) * 60 + parseInt(m[2])
    }
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7))
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7)
    }
    function hhmm(min) { return isNaN(min) ? "--:--" : pad(Math.floor(min / 60)) + ":" + pad(Math.round(min % 60)) }
    function dur(min) { return isNaN(min) ? "" : Math.floor(min / 60) + "h " + Math.round(min % 60) + "m" }

    // WorldWeatherOnline codes (what wttr.in reports) -> Nerd Font weather glyphs
    function glyph(code, day) {
        const c = parseInt(code)
        if (c === 113) return day ? "\ue30d" : "\ue32b"
        if (c === 116) return day ? "\ue302" : "\ue37e"
        if ([119, 122].includes(c)) return "\ue312"
        if ([143, 248, 260].includes(c)) return "\ue313"
        if ([200, 386, 389].includes(c)) return "\ue31d"
        if ([176, 263, 266, 293, 296, 353].includes(c)) return "\ue319"
        if ([299, 302, 305, 308, 356, 359].includes(c)) return "\ue318"
        if ([179, 182, 185, 281, 284, 311, 314, 317, 320, 350, 362, 365, 374, 377].includes(c)) return "\ue3ad"
        if ([227, 230, 323, 326, 329, 332, 335, 338, 368, 371, 392, 395].includes(c)) return "\ue31a"
        return "\ue312"
    }

    // Moon: age in days since a known new moon, mean synodic month.
    readonly property real synodic: 29.530588853
    readonly property real moonAge: {
        const ref = Date.UTC(2000, 0, 6, 18, 14) / 86400000
        const d = now.getTime() / 86400000 - ref
        return ((d % synodic) + synodic) % synodic
    }
    readonly property real moonIllum: (1 - Math.cos(2 * Math.PI * moonAge / synodic)) / 2
    readonly property string moonName: {
        const names = ["New Moon", "Waxing Crescent", "First Quarter", "Waxing Gibbous",
                       "Full Moon", "Waning Gibbous", "Last Quarter", "Waning Crescent"]
        return names[Math.floor((moonAge / synodic) * 8 + 0.5) % 8]
    }
    readonly property string moonNext: {
        const half = synodic / 2
        const toFull = moonAge < half ? half - moonAge : synodic - moonAge + half
        const toNew = synodic - moonAge
        return toFull < toNew ? "full in " + Math.round(toFull) + "d" : "new in " + Math.round(toNew) + "d"
    }

    // --- data -------------------------------------------------------------
    Timer {
        interval: 1000
        repeat: true
        running: tab.active
        triggeredOnStart: true
        onTriggered: tab.now = new Date()
    }
    Process {
        id: fetch
        command: [Quickshell.shellDir + "/weather.sh"]
        stdout: StdioCollector {
            onStreamFinished: { try { tab.w = JSON.parse(text) } catch (e) {} }
        }
    }
    Timer {                     // weather.sh only hits the network when its cache is >20 min old
        interval: 10 * 60 * 1000
        repeat: true
        running: tab.active
        triggeredOnStart: true
        onTriggered: if (!fetch.running) fetch.running = true
    }


    // --- clock + now ------------------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        ColumnLayout {
            spacing: 0
            Row {
                Text {
                    id: bigClock
                    text: tab.pad(tab.now.getHours()) + ":" + tab.pad(tab.now.getMinutes())
                    color: Theme.goldSoft
                    font { family: Theme.font; pixelSize: 50; bold: true }
                }
                Text {
                    anchors.baseline: bigClock.baseline
                    leftPadding: 4
                    text: tab.pad(tab.now.getSeconds())
                    color: Theme.gold
                    font { family: Theme.font; pixelSize: 16 }
                }
            }
            Text {
                text: tab.now.toLocaleDateString(Qt.locale(), "dddd · MMMM d")
                color: Theme.text
                font { family: Theme.font; pixelSize: 13 }
            }
            Text {
                text: "week " + tab.isoWeek(tab.now) + " · day " + Math.floor((tab.now - new Date(tab.now.getFullYear(), 0, 0)) / 86400000)
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10 }
            }
        }

        Item { Layout.fillWidth: true }

        ColumnLayout {
            spacing: 1
            visible: tab.w.now !== undefined
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 10
                Text {
                    text: tab.glyph(tab.w.now?.code, tab.isDay)
                    color: Theme.accent
                    font { family: Theme.font; pixelSize: 34 }
                }
                Text {
                    text: (tab.w.now?.temp ?? "-") + "°"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 32; bold: true }
                }
            }
            Text {
                Layout.alignment: Qt.AlignRight
                text: tab.w.now?.desc ?? ""
                color: Theme.goldSoft
                font { family: Theme.font; pixelSize: 12 }
            }
            Text {
                Layout.alignment: Qt.AlignRight
                text: "feels " + (tab.w.now?.feels ?? "-") + "° · \ue373 " + (tab.w.now?.humidity ?? "-") + "%"
                      + " · \ue34b " + (tab.w.now?.wind ?? "-") + " " + (tab.w.now?.windDir ?? "")
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10 }
            }
            Text {
                Layout.alignment: Qt.AlignRight
                text: (Theme.demo ? "Somewhere, Earth" : (tab.w.area ?? "")) + (tab.w.stale ? "  · offline, " + Math.round((tab.w.age ?? 0) / 3600) + "h old" : "")
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10; italic: true }
            }
        }
        Text {
            visible: tab.w.now === undefined
            text: tab.w.error ? "\ue312  no weather yet" : "\ue312  …"
            color: Theme.dim
            font { family: Theme.font; pixelSize: 12 }
        }
    }

    Divider {}

    // --- calendar | sun + moon -------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        MonthCalendar {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 7 * 36
            today: tab.now
        }

        Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18) }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 180
            Layout.alignment: Qt.AlignTop
            spacing: 6

            SectionLabel { text: "SUN" }
            SunArc {
                Layout.fillWidth: true
                implicitHeight: 62
                sunrise: isNaN(tab.sunriseMin) ? 480 : tab.sunriseMin
                sunset: isNaN(tab.sunsetMin) ? 1000 : tab.sunsetMin
                nowMin: tab.nowMin
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "\ue34c " + tab.hhmm(tab.sunriseMin)
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 11 }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "\ue34d " + tab.hhmm(tab.sunsetMin)
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 11 }
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: tab.isDay ? tab.dur(tab.sunsetMin - tab.nowMin) + " of light left"
                                : tab.dur(tab.sunsetMin - tab.sunriseMin) + " of daylight"
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10 }
            }

            // night light (hyprsunset): auto = sunset to sunrise
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8
                SectionLabel { text: "NIGHT" }
                Text {
                    text: NightLight.active ? "\uf186  " + NightLight.temperature + "K"
                        : NightLight.mode === "auto" ? "from " + NightLight.hhmm(NightLight.sunset) : "off"
                    color: NightLight.active ? Qt.lighter(Theme.accent, 1.25) : Theme.dim
                    font { family: Theme.font; pixelSize: 10 }
                }
            }
            ChoiceChips {
                Layout.fillWidth: true
                model: [["auto", "auto"], ["on", "on"], ["off", "off"]]
                current: NightLight.mode
                onPicked: v => NightLight.mode = v
            }
            ChoiceChips {
                Layout.fillWidth: true
                visible: NightLight.mode !== "off"
                model: [[4300, "warm"], [4800, "soft"], [5300, "mild"]]
                current: NightLight.temperature
                onPicked: v => NightLight.temperature = v
            }

            Item { implicitHeight: 4 }
            SectionLabel { text: "MOON" }
            RowLayout {
                spacing: 12
                MoonPhase {
                    implicitWidth: 46; implicitHeight: 46
                    phase: tab.moonAge / tab.synodic
                }
                ColumnLayout {
                    spacing: 1
                    Text {
                        text: tab.moonName
                        color: Theme.goldSoft
                        font { family: Theme.font; pixelSize: 12; bold: true }
                    }
                    Text {
                        text: Math.round(tab.moonIllum * 100) + "% lit · " + tab.moonNext
                        color: Theme.dim
                        font { family: Theme.font; pixelSize: 10 }
                    }
                }
            }
        }
    }

    Divider {}

    // --- forecast ---------------------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: tab.w.days ?? []
            Rectangle {
                id: day
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: 52
                radius: 8
                color: Theme.surface
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    Text {
                        text: tab.glyph(day.modelData.code, true)
                        color: Theme.gold
                        font { family: Theme.font; pixelSize: 22 }
                    }
                    ColumnLayout {
                        spacing: 0
                        Text {
                            text: day.index === 0 ? "TODAY"
                                : new Date(day.modelData.date + "T12:00").toLocaleDateString(Qt.locale(), "ddd").toUpperCase()
                            color: Theme.dim
                            font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 1.2 }
                        }
                        Text {
                            text: day.modelData.hi + "° / " + day.modelData.lo + "°"
                            color: Theme.text
                            font { family: Theme.font; pixelSize: 12; bold: true }
                        }
                        Text {
                            text: "\ue371 " + day.modelData.rain + "%"
                            color: Theme.dim
                            font { family: Theme.font; pixelSize: 10 }
                        }
                    }
                }
            }
        }
    }
}
