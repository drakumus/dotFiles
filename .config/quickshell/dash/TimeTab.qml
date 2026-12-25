// Time tab: clock and current weather, a three-day forecast row,
// then month calendar with the moon phase, and the sun arc with night light. Weather/sun times come from Weather.qml (weather.sh: wttr.in, by IP,
// cached 20 min); the moon is computed locally so it works offline.
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: tab
    spacing: 14

    property bool active: false
    property var now: new Date()
    readonly property var w: Weather.data

    readonly property var today: (w.days ?? [])[0] ?? ({})
    readonly property real nowMin: now.getHours() * 60 + now.getMinutes() + now.getSeconds() / 60
    readonly property real sunriseMin: Weather.sunrise
    readonly property real sunsetMin: Weather.sunset
    readonly property bool isDay: isNaN(sunriseMin) ? (now.getHours() >= 7 && now.getHours() < 17)
                                                    : nowMin >= sunriseMin && nowMin <= sunsetMin

    // --- helpers ----------------------------------------------------------
    function pad(n) { return (n < 10 ? "0" : "") + n }
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7))
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7)
    }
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
    onActiveChanged: if (active) Weather.refresh()      // weather.sh only hits the network when its cache is >20 min old


    // --- clock + now ------------------------------------------------------
    // The timepiece stands in the middle; the time is set to its left and the weather to its right, each hugging it.
    // (It used to stand at the left with both beside it in one row, which with the larger body type was wider than
    // the panel. The fix is the arrangement: the art keeps its size.)
    Item {
        id: head
        Layout.fillWidth: true
        implicitHeight: 210

        ColumnLayout {   // the time, its lines ending at the timepiece
            anchors { left: parent.left; right: piece.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
            spacing: 0
            Row {
                Layout.alignment: Qt.AlignRight
                T {
                    role: "display"
                    id: bigClock
                    font.family: Theme.clockFont
                    text: tab.pad(tab.now.getHours()) + ":" + tab.pad(tab.now.getMinutes())
                }
                T {
                    role: "title1"
                    anchors.baseline: bigClock.baseline
                    leftPadding: 4
                    text: tab.pad(tab.now.getSeconds())
                    color: Theme.gold
                }
            }
            T {
                role: "body"
                Layout.alignment: Qt.AlignRight
                text: tab.now.toLocaleDateString(Qt.locale(), "dddd")
            }
            T {
                role: "body"
                Layout.alignment: Qt.AlignRight
                text: tab.now.toLocaleDateString(Qt.locale(), "MMMM d")
            }
            T {
                role: "caption"
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: 4
                text: "week " + tab.isoWeek(tab.now) + " · day " + Math.floor((tab.now - new Date(tab.now.getFullYear(), 0, 0)) / 86400000)
            }
        }

        Timepiece {   // dead centre of the panel, whatever the text either side of it measures
            id: piece
            anchors.centerIn: parent
            width: 210; height: 210
            now: tab.now
            night: !tab.isDay
        }

        ColumnLayout {   // the weather, its lines starting at the timepiece: big line, body lines, caption lines
            anchors { left: piece.right; leftMargin: 16; right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 0
            Row {
                visible: tab.w.now !== undefined
                spacing: 10
                Text {
                    // same height as the temperature, so line 1 matches the clock's
                    height: bigTemp.height
                    verticalAlignment: Text.AlignVCenter
                    text: tab.glyph(tab.w.now?.code, tab.isDay)
                    color: Theme.accent
                    font { family: Theme.font; pixelSize: Theme.iconXL }
                }
                T {
                    id: bigTemp
                    role: "display"
                    font.family: Theme.clockFont
                    text: (tab.w.now?.temp ?? "-") + "°"
                }
            }
            T {
                role: "body"
                visible: tab.w.now !== undefined
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                text: tab.w.now?.desc ?? ""
            }
            T {
                role: "caption"
                visible: tab.w.now !== undefined
                Layout.topMargin: 4
                text: "feels " + (tab.w.now?.feels ?? "-") + "°"
            }
            T {
                role: "caption"
                visible: tab.w.now !== undefined
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: "\ue373 " + (tab.w.now?.humidity ?? "-") + " · \ue34b " + (tab.w.now?.wind ?? "-") + " " + (tab.w.now?.windDir ?? "")
            }
            T {
                role: "caption"
                visible: tab.w.now !== undefined && tab.w.stale
                text: "offline " + Math.round((tab.w.age ?? 0) / 3600) + "h"
            }
            T {
                role: "body"
                visible: tab.w.now === undefined
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: tab.w.error ? "\ue312  no weather yet" : "\ue312  …"
                color: Theme.textDim
            }
        }
    }

    // --- three-day forecast ------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        visible: (tab.w.days ?? []).length > 0
        spacing: 0
        Repeater {
            model: tab.w.days ?? []
            Item {
                id: day
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1        // equal thirds
                implicitHeight: dayCol.implicitHeight
            RowLayout {
                id: dayCol
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                Text {
                    text: tab.glyph(day.modelData.code, true)
                    color: Theme.gold
                    font { family: Theme.font; pixelSize: Theme.iconL }
                }
                ColumnLayout {
                    spacing: 0
                    T {
                        role: "label"
                        text: day.index === 0 ? "TODAY"
                            : new Date(day.modelData.date + "T12:00").toLocaleDateString(Qt.locale(), "ddd")
                    }
                    Row {
                        spacing: 8
                        T {
                            role: "title2"
                            text: day.modelData.hi + "°/" + day.modelData.lo + "°"
                            color: Theme.textMain
                        }
                        T {
                            role: "caption"
                            anchors.baseline: parent.children[0].baseline
                            text: "\ue371 " + day.modelData.rain + "%"
                        }
                    }
                }
            }
            }
        }
    }

    Divider {}

    // --- calendar + moon | sun + night light -------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        // calendar, with the moon under it
        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 7 * Theme.sp(32)
            spacing: 6
            MonthCalendar {
                Layout.fillWidth: true
                today: tab.now
            }
            Item { implicitHeight: 6 }
                SectionLabel { text: "MOON" }
                RowLayout {
                    spacing: 12
                    MoonPhase {
                        implicitWidth: 46; implicitHeight: 46
                        phase: tab.moonAge / tab.synodic
                    }
                    ColumnLayout {
                        spacing: 1
                        T {
                            role: "title2"
                            text: tab.moonName
                        }
                        T {
                            role: "caption"
                            text: Math.round(tab.moonIllum * 100) + "% lit · " + tab.moonNext
                        }
                    }
                }
        }

        Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Theme.line(0.18) }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: Theme.sp(180)
            Layout.alignment: Qt.AlignTop
            spacing: 6

            SectionLabel { text: "SUN" }
            SunArc {
                Layout.fillWidth: true
                implicitHeight: Theme.sp(62)
                sunrise: isNaN(tab.sunriseMin) ? 480 : tab.sunriseMin
                sunset: isNaN(tab.sunsetMin) ? 1000 : tab.sunsetMin
                nowMin: tab.nowMin
            }
            RowLayout {
                Layout.fillWidth: true
                T {
                    role: "body"
                    text: "\ue34c " + Weather.hhmm(tab.sunriseMin)
                }
                Item { Layout.fillWidth: true }
                T {
                    role: "body"
                    text: "\ue34d " + Weather.hhmm(tab.sunsetMin)
                }
            }
            T {
                role: "caption"
                Layout.alignment: Qt.AlignHCenter
                text: tab.isDay ? tab.dur(tab.sunsetMin - tab.nowMin) + " of light left"
                                : tab.dur(tab.sunsetMin - tab.sunriseMin) + " of daylight"
            }

            // night light (hyprsunset): auto = sunset to sunrise
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8
                SectionLabel { text: "NIGHT" }
                T {
                    role: "caption"
                    text: NightLight.active ? "\uf186  " + NightLight.temperature + "K"
                        : NightLight.mode === "auto" ? "from " + NightLight.hhmm(NightLight.sunset) : "off"
                    color: NightLight.active ? Theme.accentText : Theme.textDim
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

        }
    }
}
