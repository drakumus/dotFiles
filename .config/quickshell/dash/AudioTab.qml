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
    property bool active: false
    PwObjectTracker { objects: Pipewire.nodes.values }

    function mediaClass(n) { return n?.properties?.["media.class"] ?? "" }
    // sorted by name so the lists don't reshuffle as devices come and go
    function byName(a, b) { return (a.description || a.name).localeCompare(b.description || b.name) }
    readonly property var sinks:   Pipewire.nodes.values.filter(n => mediaClass(n) === "Audio/Sink").sort(byName)
    readonly property var sources: Pipewire.nodes.values.filter(n => mediaClass(n) === "Audio/Source").sort(byName)
    readonly property var streams: Pipewire.nodes.values.filter(n => mediaClass(n) === "Stream/Output/Audio")

    // Privacy: apps recording the mic or capturing the screen. Level-meter
    // streams (pavucontrol's peak detect etc.) are monitors, not recording.
    function appName(n) { return n.properties["application.name"] ?? n.properties["node.name"] ?? n.name }
    readonly property var micUsers: [...new Set(Pipewire.nodes.values
        .filter(n => mediaClass(n) === "Stream/Input/Audio" && n.properties["stream.monitor"] !== "true"
                     && !/peak detect/i.test(n.properties["media.name"] ?? ""))
        .map(appName))]
    readonly property var screenUsers: [...new Set(Pipewire.nodes.values
        .filter(n => mediaClass(n) === "Stream/Input/Video").map(appName))]

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    function setVol(node, v) {
        if (!node?.audio) return
        node.audio.volume = v
        if (node.audio.muted && v > 0) node.audio.muted = false
    }
    function toggleMute(node) { if (node?.audio) node.audio.muted = !node.audio.muted }

    // Two matching rows, output then microphone: dial in a fixed left
    // column, device list on the right. Each list grows on its own (e.g.
    // Bluetooth headphones add an entry to both) without shifting the other.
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
        DeviceList {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            title: "OUTPUT DEVICE"
            nodes: tab.sinks
            current: tab.sink
            onPicked: n => Pipewire.preferredDefaultAudioSink = n
        }
    }

    Divider {}

    RowLayout {
        Layout.fillWidth: true
        spacing: 18

        Item {
            Layout.preferredWidth: 168
            Layout.preferredHeight: 96
            Layout.alignment: Qt.AlignTop
            Dial {
                anchors.centerIn: parent
                width: 96; height: 96
                interactive: true
                value: tab.source?.audio?.volume ?? 0
                dimmed: tab.source?.audio?.muted ?? false
                centerText: dimmed ? "\uf131" : "\uf130"
                label: Math.round(clamped * 100) + "%"
                onMoved: v => tab.setVol(tab.source, v)
                onCenterClicked: tab.toggleMute(tab.source)
            }
        }
        DeviceList {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            title: "MICROPHONE"
            nodes: tab.sources
            current: tab.source
            onPicked: n => Pipewire.preferredDefaultAudioSource = n
        }
    }

    // privacy pills (only while something is listening / capturing)
    Flow {
        Layout.fillWidth: true
        spacing: 8
        visible: tab.micUsers.length + tab.screenUsers.length > 0
        Repeater {
            model: tab.micUsers.map(a => ["\uf130", a]).concat(tab.screenUsers.map(a => ["\uf108", a]))
            Rectangle {
                required property var modelData
                implicitHeight: 24
                implicitWidth: pr.implicitWidth + 20
                radius: 12
                color: Qt.rgba(Theme.critical.r, Theme.critical.g, Theme.critical.b, 0.16)
                border.color: Theme.critical
                border.width: 1
                Row {
                    id: pr
                    anchors.centerIn: parent
                    spacing: 6
                    Rectangle {   // live dot
                        anchors.verticalCenter: parent.verticalCenter
                        width: 6; height: 6; radius: 3
                        color: Theme.critical
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 700 }
                            NumberAnimation { to: 1; duration: 700 }
                        }
                    }
                    Text {
                        text: parent.parent.modelData[0] + "  " + parent.parent.modelData[1]
                        color: Qt.lighter(Theme.critical, 1.3)
                        font { family: Theme.font; pixelSize: 11 }
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18)
        visible: media.visible
    }
    MediaCard {
        id: media
        Layout.fillWidth: true
        active: tab.active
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
