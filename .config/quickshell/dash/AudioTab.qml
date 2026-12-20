// Audio tab: big output dial on the left, devices + mic on the right,
// per-application streams underneath.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

ColumnLayout {
    id: tab
    spacing: 14

    // Bind every node so .audio and .properties are populated.
    PwObjectTracker { objects: Pipewire.nodes.values }

    function mediaClass(n) { return n?.properties?.["media.class"] ?? "" }
    readonly property var sinks:   Pipewire.nodes.values.filter(n => mediaClass(n) === "Audio/Sink")
    readonly property var sources: Pipewire.nodes.values.filter(n => mediaClass(n) === "Audio/Source")
    readonly property var streams: Pipewire.nodes.values.filter(n => mediaClass(n) === "Stream/Output/Audio")

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    function setVol(node, v) {
        if (!node?.audio) return
        node.audio.volume = v
        if (node.audio.muted && v > 0) node.audio.muted = false
    }
    function toggleMute(node) { if (node?.audio) node.audio.muted = !node.audio.muted }

    RowLayout {
        Layout.fillWidth: true
        spacing: 18

        Dial {
            Layout.preferredWidth: 168
            Layout.preferredHeight: 168
            Layout.alignment: Qt.AlignTop
            interactive: true
            ticks: 31
            value: tab.sink?.audio?.volume ?? 0
            dimmed: tab.sink?.audio?.muted ?? false
            centerText: Math.round(clamped * 100) + "%"
            // speaker button toggles mute
            centerIcon: dimmed ? "\uf026×" : (clamped < 0.34 ? "\uf027" : "\uf028")
            centerIconColor: dimmed ? "#e0784a" : Theme.goldSoft
            label: "OUTPUT"
            onMoved: v => tab.setVol(tab.sink, v)
            onCenterClicked: tab.toggleMute(tab.sink)
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 12

            DeviceList {
                Layout.fillWidth: true
                title: "OUTPUT DEVICE"
                nodes: tab.sinks
                current: tab.sink
                onPicked: n => Pipewire.preferredDefaultAudioSink = n
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Dial {
                    Layout.preferredWidth: 76
                    Layout.preferredHeight: 76
                    interactive: true
                    value: tab.source?.audio?.volume ?? 0
                    dimmed: tab.source?.audio?.muted ?? false
                    centerText: dimmed ? "\uf131" : "\uf130"
                    label: Math.round(clamped * 100) + "%"
                    onMoved: v => tab.setVol(tab.source, v)
                    onCenterClicked: tab.toggleMute(tab.source)
                }
                DeviceList {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    title: "MICROPHONE"
                    nodes: tab.sources
                    current: tab.source
                    onPicked: n => Pipewire.preferredDefaultAudioSource = n
                }
            }
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18) }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Text {
            text: "APPLICATIONS"
            color: Theme.dim
            font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 2 }
            Layout.bottomMargin: 4
        }

        Repeater {
            model: tab.streams
            VolumeRow {
                required property PwNode modelData
                Layout.fillWidth: true
                node: modelData
                label: modelData.properties["application.name"] ?? modelData.description ?? modelData.name
                sublabel: modelData.properties["media.name"] ?? ""
                iconName: modelData.properties["application.icon-name"]
                          ?? (modelData.properties["application.process.binary"] ?? "").toLowerCase()
            }
        }

        Text {
            visible: tab.streams.length === 0
            text: "◇ nothing playing"
            color: Theme.dim
            font { family: Theme.font; pixelSize: 12 }
            Layout.leftMargin: 6
        }
    }
}
