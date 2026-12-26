// System tab: usage gauges (compute + every mounted disk) + detail readouts +
// power profile picker.
// The figures come from Machine.qml, which polls only while this tab is visible.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower

ColumnLayout {
    id: tab
    spacing: 14

    property bool active: false
    readonly property var s: Machine.stats.raw
    readonly property MachineBattery bat: Machine.battery
    Binding { target: Machine.stats; property: "watching"; value: tab.active }

    function gb(kb) { return (kb / 1048576).toFixed(1) }
    function fmtUptime(sec) {
        const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60)
        return (d > 0 ? d + "d " : "") + h + "h " + m + "m"
    }

    Timer { interval: 1500; repeat: true; triggeredOnStart: true; running: tab.active
        onTriggered: { Machine.screen.refresh(); Machine.keyboard.refresh() } }

    // warmth row edits whichever of day/night is in effect
    readonly property bool warmNight: NightLight.active
    readonly property int warmK: warmNight ? NightLight.temperature : NightLight.dayTemperature

    readonly property real mem: s.memTotal ? 1 - s.memAvail / s.memTotal : 0
    readonly property real swap: s.swapTotal ? 1 - s.swapFree / s.swapTotal : 0

    function fmtHours(h) {
        const m = Math.round(h * 60)
        return Math.floor(m / 60) + "h " + String(m % 60).padStart(2, "0") + "m"
    }
    readonly property string batRuntime: bat.hoursLeft < 0
        ? (bat.charging ? "held at " + bat.limit + "% limit" : "-")
        : bat.state === "Charging" ? fmtHours(bat.hoursLeft) + " to " + bat.limit + "%"
        : fmtHours(bat.hoursLeft) + " left"

    function bytes(b) {
        return b >= 1e12 ? (b / 1e12).toFixed(1) + "T" : b >= 1e9 ? Math.round(b / 1e9) + "G" : Math.round(b / 1e6) + "M"
    }

    SectionLabel { text: "COMPUTE" }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Gauge {
            warnAt: 0.85
            value: Machine.stats.cpu
            label: "CPU"
            sublabel: (Machine.stats.cpuTemp >= 0 ? Machine.stats.cpuTemp + "°C · " : "") + (tab.s.cores ?? 0) + " threads"
        }
        Gauge {
            warnAt: 0.85
            value: tab.mem
            label: "MEMORY"
            sublabel: tab.gb((tab.s.memTotal ?? 0) - (tab.s.memAvail ?? 0)) + " / " + tab.gb(tab.s.memTotal ?? 0) + "G"
        }
        Gauge {
            visible: tab.s.swapTotal !== 0
            warnAt: 0.85
            value: tab.swap
            label: "SWAP"
            sublabel: tab.gb((tab.s.swapTotal ?? 0) - (tab.s.swapFree ?? 0)) + " / " + tab.gb(tab.s.swapTotal ?? 0) + "G" + (Machine.stats.swapKind ? " " + Machine.stats.swapKind : "")
        }
        Repeater {
            model: Machine.gpus.count
            Gauge {
                required property int index
                readonly property var gpu: Machine.gpus.list[index] ?? ({ label: "", detail: "", awake: false, busy: 0, temp: 0, watts: -1 })      // (gone for a moment while the dash reloads)
                warnAt: 0.9
                dimmed: !gpu.awake
                value: gpu.awake ? gpu.busy : 0
                valueText: gpu.awake ? Math.round(clamped * 100) + "%" : "zZ"
                label: gpu.label
                sublabel: !gpu.awake ? "asleep" : (gpu.detail ? gpu.detail + " · " : "") + gpu.temp + "°C" + (gpu.watts >= 0 ? " · " + Math.round(gpu.watts) + "W" : "")
            }
        }
        Gauge {
            visible: tab.bat.present
            value: tab.bat.charge
            // the warning colour at 15% and under, unless plugged in
            critical: !tab.bat.charging && tab.bat.state !== "" && tab.bat.charge <= 0.15
            label: "BATTERY"
            sublabel: tab.bat.charging ? (tab.bat.state === "Charging" ? "charging · " + tab.bat.watts.toFixed(1) + "W" : "plugged in")
                                       : tab.bat.watts.toFixed(1) + "W · " + (tab.bat.hoursLeft >= 0 ? tab.fmtHours(tab.bat.hoursLeft) : "…")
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

    Divider {}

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
                ...Machine.stats.sensors.map(x => [x.label, x.value]),
                ...(tab.bat.present ? [["HEALTH", tab.bat.health ? Math.round(tab.bat.health * 100) + "% · " + tab.bat.fullWh.toFixed(0) + "/" + tab.bat.designWh.toFixed(0) + " Wh" : "-"],
                                       ["BATTERY", tab.batRuntime]] : []),
                ["KERNEL", tab.s.kernel ?? "-"]
            ]
            delegate: RowLayout {
                required property var modelData
                // kernel (last, odd one out) gets the full row
                Layout.columnSpan: modelData[0] === "KERNEL" ? 4 : 2
                Layout.fillWidth: true
                spacing: 8
                T {
                    role: "label"
                    text: modelData[0]
                    Layout.preferredWidth: Theme.sp(60)
                }
                T {
                    role: "body"
                    Layout.fillWidth: true
                    text: modelData[1]
                    elide: Text.ElideRight
                }
            }
        }
    }

    Divider {}

    SectionLabel { text: "LIGHTING" }
    // Display + keyboard + battery controls.
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: 10
        rowSpacing: 10

        T {
            role: "title3"
            visible: Machine.screen.present
            text: "SCREEN"
            Layout.preferredWidth: Theme.sp(64)
        }
        GoldSlider {
            Layout.fillWidth: true
            visible: Machine.screen.present
            value: Machine.screen.level
            onMoved: v => Hardware.setBrightness(v)
        }
        RowLayout {
            visible: Machine.screen.present
            Layout.preferredWidth: Theme.sp(96)
            spacing: 6
            T {
                role: "title2"
                Layout.preferredWidth: Theme.sp(34)
                horizontalAlignment: Text.AlignRight
                text: Math.round(Machine.screen.level * 100) + "%"
            }
            // auto: follows the sun (no light sensor), learns day/night levels
            Pill {
                implicitHeight: Theme.sp(24)
                implicitWidth: Theme.sp(56)
                on: Hardware.autoBrightness
                text: "auto"
                onClicked: Hardware.setAuto(!Hardware.autoBrightness)
            }
        }

        // what auto is doing (only while it's on)
        Item { visible: Machine.screen.present && Hardware.autoBrightness; Layout.preferredWidth: Theme.sp(64); implicitHeight: Theme.sp(1) }
        T {
            role: "caption"
            visible: Machine.screen.present && Hardware.autoBrightness
            Layout.fillWidth: true
            Layout.columnSpan: 2
            Layout.topMargin: -6
            text: "\uf185  " + Hardware.autoStatus + "  ·  your changes set the level"
            color: Theme.accentText
            elide: Text.ElideRight
        }

        T {
            role: "title3"
            visible: Machine.keyboard.present
            text: "KEYBOARD"
            Layout.preferredWidth: Theme.sp(64)
        }
        SteppedSlider {
            Layout.fillWidth: true
            visible: Machine.keyboard.present
            steps: Machine.keyboard.steps
            index: Machine.keyboard.level
            onPicked: i => Machine.keyboard.set(i)
        }
        Item { visible: Machine.keyboard.present; Layout.preferredWidth: Theme.sp(96) }

        T {
            role: "title3"
            text: "WARMTH"
            Layout.preferredWidth: Theme.sp(64)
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
            Layout.preferredWidth: Theme.sp(96)
            implicitHeight: Theme.sp(26)
            on: tab.warmNight
            text: (tab.warmNight ? "\uf186" : "\uf185") + "  " + (tab.warmK >= 6500 ? "neutral" : tab.warmK + "K")
            onClicked: NightLight.toggle()
        }
    }

    Divider { visible: Machine.powerProfiles }

    // Power profile chips (asusd follows the daemon).
    RowLayout {
        visible: Machine.powerProfiles
        Layout.fillWidth: true
        spacing: 10
        T {
            role: "title3"
            text: "PROFILE"
            Layout.preferredWidth: Theme.sp(64)
        }
        ChoiceChips {
            Layout.fillWidth: true
            spacing: 10
            // straight from power-profiles-daemon (Quickshell's PowerProfiles): no polling, and it follows changes
            // made elsewhere (asusd, the command line)
            model: [[PowerProfile.PowerSaver, "\uf06c  saver"], [PowerProfile.Balanced, "\uf24e  balanced"], [PowerProfile.Performance, "\uf0e7  perf"]]
            current: PowerProfiles.profile
            onPicked: v => PowerProfiles.profile = v
        }
    }
}
