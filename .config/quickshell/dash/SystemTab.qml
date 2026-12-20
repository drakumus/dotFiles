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
        onTriggered: if (!poll.running) poll.running = true
    }

    readonly property real mem: s.memTotal ? 1 - s.memAvail / s.memTotal : 0
    readonly property real swap: s.swapTotal ? 1 - s.swapFree / s.swapTotal : 0
    readonly property bool dgpuAwake: s.dgpuState === "active"
    readonly property bool charging: s.batStatus === "Charging" || s.batStatus === "Full" || s.batStatus === "Not charging"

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
            sublabel: tab.charging ? (tab.s.batStatus === "Charging" ? "charging" : "plugged in")
                                   : ((tab.s.batPower ?? 0) / 1e6).toFixed(1) + "W draw"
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
                ["KERNEL", tab.s.kernel ?? "-"]
            ]
            delegate: RowLayout {
                required property var modelData
                Layout.columnSpan: 2
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: modelData[0]
                    color: Theme.dim
                    font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 1.5 }
                    Layout.preferredWidth: 52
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

    // Power profile chips (power-profiles-daemon; asusd follows it).
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Text {
            text: "PROFILE"
            color: Theme.dim
            font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 1.5 }
            Layout.preferredWidth: 52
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
