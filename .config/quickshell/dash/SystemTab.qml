// System tab: usage gauges (compute + every mounted disk) + detail readouts +
// power profile picker.
// Polls sysinfo.sh only while this tab is visible.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: tab
    spacing: 14

    property bool active: false
    property var s: ({})
    property real cpu: 0
    property real prevTotal: 0
    property real prevIdle: 0

    function gb(kb) { return (kb / 1048576).toFixed(1) }
    function fmtUptime(sec) {
        const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60)
        return (d > 0 ? d + "d " : "") + h + "h " + m + "m"
    }

    Process {
        id: poll
        command: [Quickshell.shellDir + "/sysinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                let j
                try { j = JSON.parse(text) } catch (e) { return }
                if (tab.prevTotal > 0 && j.cpuTotal > tab.prevTotal)
                    tab.cpu = 1 - (j.cpuIdle - tab.prevIdle) / (j.cpuTotal - tab.prevTotal)
                tab.prevTotal = j.cpuTotal
                tab.prevIdle = j.cpuIdle
                tab.s = j
            }
        }
    }
    Timer {
        interval: 1500
        repeat: true
        triggeredOnStart: true
        running: tab.active
        onTriggered: {
            if (!poll.running) poll.running = true
            Hardware.refreshBrightness()
            Hardware.refreshKbd()
        }
    }

    // warmth row edits whichever of day/night is in effect
    readonly property bool warmNight: NightLight.active
    readonly property int warmK: warmNight ? NightLight.temperature : NightLight.dayTemperature

    readonly property real mem: s.memTotal ? 1 - s.memAvail / s.memTotal : 0
    readonly property real swap: s.swapTotal ? 1 - s.swapFree / s.swapTotal : 0
    readonly property bool dgpuAwake: s.dgpuState === "active"
    readonly property bool charging: s.batStatus === "Charging" || s.batStatus === "Full" || s.batStatus === "Not charging"

    // battery: health = full / design capacity; time left from the live draw
    readonly property real batHealth: s.batDesign ? s.batFull / s.batDesign : 0
    readonly property real batHours: {
        const p = s.batPower ?? 0
        if (p <= 0) return -1
        if (s.batStatus === "Discharging") return s.batNow / p
        if (s.batStatus === "Charging") return Math.max(0, (s.batFull * (s.batLimit || 100) / 100 - s.batNow) / p)
        return -1
    }
    function fmtHours(h) {
        const m = Math.round(h * 60)
        return Math.floor(m / 60) + "h " + String(m % 60).padStart(2, "0") + "m"
    }
    readonly property string batRuntime: tab.batHours < 0
        ? (tab.charging ? "held at " + (s.batLimit || 100) + "% limit" : "-")
        : s.batStatus === "Charging" ? tab.fmtHours(tab.batHours) + " to " + (s.batLimit || 100) + "%"
        : tab.fmtHours(tab.batHours) + " left"

    function bytes(b) {
        return b >= 1e12 ? (b / 1e12).toFixed(1) + "T" : b >= 1e9 ? Math.round(b / 1e9) + "G" : Math.round(b / 1e6) + "M"
    }

    SectionLabel { text: "COMPUTE" }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Gauge {
            warnAt: 0.85
            value: tab.cpu
            label: "CPU"
            sublabel: (tab.s.cpuTemp ?? 0) + "°C · " + (tab.s.cores ?? 0) + " threads"
        }
        Gauge {
            warnAt: 0.85
            value: tab.mem
            label: "MEMORY"
            sublabel: tab.gb((tab.s.memTotal ?? 0) - (tab.s.memAvail ?? 0)) + " / " + tab.gb(tab.s.memTotal ?? 0) + "G"
        }
        Gauge {
            warnAt: 0.85
            value: tab.swap
            label: "SWAP"
            sublabel: tab.gb((tab.s.swapTotal ?? 0) - (tab.s.swapFree ?? 0)) + " / " + tab.gb(tab.s.swapTotal ?? 0) + "G zram"
        }
        Gauge {
            warnAt: 0.9
            value: (tab.s.igpuBusy ?? 0) / 100
            label: "iGPU"
            sublabel: "Radeon · " + (tab.s.igpuTemp ?? 0) + "°C"
        }
        Gauge {
            warnAt: 0.9
            dimmed: !tab.dgpuAwake
            value: tab.dgpuAwake ? (tab.s.dgpuUtil ?? 0) / 100 : 0
            valueText: tab.dgpuAwake ? Math.round(clamped * 100) + "%" : "zZ"
            label: "RTX 3070"
            sublabel: tab.dgpuAwake ? (tab.s.dgpuTemp ?? 0) + "°C · " + Math.round(tab.s.dgpuPower ?? 0) + "W" : "asleep"
        }
        Gauge {
            value: (tab.s.batCap ?? 0) / 100
            // garnet at the waybar "critical" threshold (unless plugged in), accent otherwise
            accent: !tab.charging && (tab.s.batCap ?? 100) <= 15 ? Theme.critical : Theme.accent
            label: "BATTERY"
            sublabel: tab.charging ? (tab.s.batStatus === "Charging" ? "charging · " + ((tab.s.batPower ?? 0) / 1e6).toFixed(1) + "W" : "plugged in")
                                   : ((tab.s.batPower ?? 0) / 1e6).toFixed(1) + "W · " + (tab.batHours >= 0 ? tab.fmtHours(tab.batHours) : "…")
        }
    }

    SectionLabel { text: "STORAGE" }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Repeater {
            model: tab.s.disks ?? []
            Gauge {
                required property var modelData
                warnAt: 0.9
                value: modelData.size > 0 ? modelData.used / modelData.size : 0
                label: modelData.mount
                sublabel: tab.bytes(modelData.used) + " / " + tab.bytes(modelData.size) + " " + modelData.fs
            }
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18) }

    SectionLabel { text: "DETAILS" }
    // Detail readouts, two columns of label/value pairs.
    GridLayout {
        Layout.fillWidth: true
        columns: 4
        rowSpacing: 4
        columnSpacing: 10

        Repeater {
            model: [
                ["LOAD",   tab.s.load ? tab.s.load.map(x => x.toFixed(2)).join(" ") : "-"],
                ["UPTIME", tab.fmtUptime(tab.s.uptime ?? 0)],
                ["FANS",   (tab.s.fanCpu ?? 0) + " / " + (tab.s.fanGpu ?? 0) + " rpm"],
                ["NVME",   (tab.s.nvmeTemp ?? 0) + "°C"],
                ["HEALTH", tab.batHealth ? Math.round(tab.batHealth * 100) + "% · " + ((tab.s.batFull ?? 0) / 1e6).toFixed(0) + "/" + ((tab.s.batDesign ?? 0) / 1e6).toFixed(0) + " Wh" : "-"],
                ["BATTERY", tab.batRuntime],
                ["KERNEL", tab.s.kernel ?? "-"]
            ]
            delegate: RowLayout {
                required property var modelData
                // kernel (last, odd one out) gets the full row
                Layout.columnSpan: modelData[0] === "KERNEL" ? 4 : 2
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: modelData[0]
                    color: Theme.dim
                    font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 1.5 }
                    Layout.preferredWidth: 60
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData[1]
                    color: Theme.text
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: 12 }
                }
            }
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18) }

    SectionLabel { text: "LIGHTING" }
    // Display + keyboard + battery controls.
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: 10
        rowSpacing: 10

        Text {
            text: "SCREEN"
            color: Theme.goldSoft
            font { family: Theme.font; pixelSize: 11; bold: true; letterSpacing: 1.2 }
            Layout.preferredWidth: 64
        }
        GoldSlider {
            Layout.fillWidth: true
            value: Hardware.brightness
            onMoved: v => Hardware.setBrightness(v)
        }
        RowLayout {
            Layout.preferredWidth: 96
            spacing: 6
            Text {
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: Math.round(Hardware.brightness * 100) + "%"
                color: Theme.text
                font { family: Theme.font; pixelSize: 12; bold: true }
            }
            // auto: follows the sun (no light sensor), learns day/night levels
            Pill {
                implicitHeight: 24
                implicitWidth: 56
                on: Hardware.autoBrightness
                text: "auto"
                onClicked: Hardware.setAuto(!Hardware.autoBrightness)
            }
        }

        // what auto is doing (only while it's on)
        Item { visible: Hardware.autoBrightness; Layout.preferredWidth: 64; implicitHeight: 1 }
        Text {
            visible: Hardware.autoBrightness
            Layout.fillWidth: true
            Layout.columnSpan: 2
            Layout.topMargin: -6
            text: "\uf185  " + Hardware.autoStatus + "  ·  your changes set the level"
            color: Qt.lighter(Theme.accent, 1.15)
            elide: Text.ElideRight
            font { family: Theme.font; pixelSize: 10 }
        }

        Text {
            text: "KEYBOARD"
            color: Theme.goldSoft
            font { family: Theme.font; pixelSize: 11; bold: true; letterSpacing: 1.2 }
            Layout.preferredWidth: 64
        }
        SteppedSlider {
            Layout.fillWidth: true
            steps: 4
            index: Hardware.kbd
            onPicked: i => Hardware.setKbd(i)
        }
        Item { Layout.preferredWidth: 96 }

        Text {
            text: "WARMTH"
            color: Theme.goldSoft
            font { family: Theme.font; pixelSize: 11; bold: true; letterSpacing: 1.2 }
            Layout.preferredWidth: 64
        }
        // warmth of the state in effect (left = neutral 6500K, right = warm 3000K)
        GoldSlider {
            Layout.fillWidth: true
            value: (6500 - tab.warmK) / 3500
            onMoved: v => {
                const k = Math.round((6500 - v * 3500) / 100) * 100
                if (tab.warmNight) NightLight.temperature = k; else NightLight.dayTemperature = k
            }
        }
        // ☾/☀ switch: flips day/night now (until the next sunrise/sunset);
        // shows the state in effect and its kelvin
        Pill {
            Layout.preferredWidth: 96
            implicitHeight: 26
            on: tab.warmNight
            text: (tab.warmNight ? "\uf186" : "\uf185") + "  " + (tab.warmK >= 6500 ? "neutral" : tab.warmK + "K")
            onClicked: NightLight.toggle()
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18) }

    // Power profile chips (power-profiles-daemon; asusd follows it).
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text {
            text: "PROFILE"
            color: Theme.goldSoft
            font { family: Theme.font; pixelSize: 11; bold: true; letterSpacing: 1.2 }
            Layout.preferredWidth: 64
        }
        Repeater {
            model: [["power-saver", "\uf06c  saver"], ["balanced", "\uf24e  balanced"], ["performance", "\uf0e7  perf"]]
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool selected: tab.s.profile === modelData[0]
                Layout.fillWidth: true
                implicitHeight: 28
                radius: 14
                color: selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : (hov.hovered ? Theme.hover : Theme.surface)
                border.color: selected ? Theme.accent : "transparent"
                border.width: 1
                Behavior on color { ColorAnimation { duration: 120 } }
                HoverHandler { id: hov }
                Text {
                    anchors.centerIn: parent
                    text: chip.modelData[1]
                    color: chip.selected ? Qt.lighter(Theme.accent, 1.25) : Theme.dim
                    font { family: Theme.font; pixelSize: 12; bold: chip.selected }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["powerprofilesctl", "set", chip.modelData[0]])
                        tab.s = Object.assign({}, tab.s, { profile: chip.modelData[0] })
                    }
                }
            }
        }
    }
}
