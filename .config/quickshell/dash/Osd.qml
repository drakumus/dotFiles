// On-screen display for volume, mic, brightness and caps lock: a borderless
// card centred on the screen (so it never competes with the dash's tabs),
// with a dial; fades and scales in. Click-through, auto-hides.
// Volume/mic changes are picked up from PipeWire directly; brightness and
// caps lock are announced by the Hyprland binds over IPC (dash osd <kind>).
// Stays quiet when the open dash tab already shows that control.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

PanelWindow {
    id: osd

    property var geo: null
    property bool dashOpen: false
    property string dashTab: ""
    property string kind: "volume"          // volume | mic | brightness | caps
    property bool shown: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [osd.sink, osd.source] }


    readonly property real value: kind === "volume" ? (sink?.audio?.volume ?? 0)
                                : kind === "mic" ? (source?.audio?.volume ?? 0)
                                : kind === "brightness" ? Hardware.brightness
                                : (Hardware.caps ? 1 : 0)
    readonly property bool muted: kind === "volume" ? (sink?.audio?.muted ?? false)
                                : kind === "mic" ? (source?.audio?.muted ?? false) : false

    function show(k) {
        // the open dash tab already shows this control
        if (dashOpen && dashTab === ({ volume: "audio", mic: "audio", brightness: "system" })[k]) return
        kind = k
        if (k === "brightness") Hardware.refreshBrightness()
        shown = true
        visible = true
        hideTimer.restart()
    }

    // PipeWire: show on real changes only (not the startup burst)
    property bool armed: false
    Timer { interval: 2500; running: true; onTriggered: osd.armed = true }
    Connections {
        target: osd.sink?.audio ?? null
        function onVolumeChanged() { if (osd.armed) osd.show("volume"); osd.pokeBar() }
        function onMutedChanged() { if (osd.armed) osd.show("volume"); osd.pokeBar() }
    }
    onSinkChanged: pokeBar()
    // waybar's volume icon (waybar/volume.sh) re-reads on SIGRTMIN+11;
    // coalesced so a dial drag doesn't spawn a process per step
    function pokeBar() { barPoke.restart() }
    Timer { id: barPoke; interval: 60; onTriggered: barSignal.running = true }
    Process { id: barSignal; command: ["pkill", "-RTMIN+11", "-x", "waybar"] }
    Connections {
        target: osd.source?.audio ?? null
        function onMutedChanged() { if (osd.armed) osd.show("mic") }
    }

    Timer { id: hideTimer; interval: 1600; onTriggered: osd.shown = false }

    // centred on screen (no anchors = layer-shell centres the surface)
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 340
    implicitHeight: 372
    color: "transparent"
    visible: false
    mask: Region {}                         // never takes clicks
    WlrLayershell.namespace: "quickshell:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: card
        anchors.centerIn: parent
        width: 320
        height: 352
        opacity: osd.shown ? 1 : 0
        scale: osd.shown ? 1 : 0.92
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutQuad }
        }
        onOpacityChanged: if (opacity === 0 && !osd.shown) osd.visible = false

        // no plate: a barely-tinted pane whose only job is to carry the
        // compositor blur (hyprland.lua dash-osd-blur, ignore_alpha 0.05)
        Rectangle {
            anchors.fill: parent
            radius: 32
            color: Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.42)
        }

        ColumnLayout {
            anchors { fill: parent; topMargin: 16; bottomMargin: 14; leftMargin: 18; rightMargin: 18 }
            spacing: 6

            // big title
            T {
                role: "title1"
                Layout.alignment: Qt.AlignHCenter
                text: ({ volume: "VOLUME", mic: "MICROPHONE", brightness: "BRIGHTNESS", caps: "CAPS LOCK" })[osd.kind]
                color: Theme.gold
                font.letterSpacing: 4
            }

            // dial with the percentage in the middle; the kind's glyph sits in the gap
            Dial {
                visible: osd.kind !== "caps"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 220; Layout.preferredHeight: 220
                ticks: 31
                value: osd.value
                dimmed: osd.muted
                centerText: osd.muted ? "muted" : Math.round(clamped * 100) + "%"
                label: osd.muted ? (osd.kind === "mic" ? "\uf131" : "\uf026") : ({ volume: "\uf028", mic: "\uf130", brightness: "\uf185" })[osd.kind] ?? ""
            }
            // caps lock: a ring with the state in the middle
            Item {
                visible: osd.kind === "caps"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 220; Layout.preferredHeight: 220
                Rectangle {
                    anchors.centerIn: parent
                    width: 180; height: 180; radius: 90
                    color: Hardware.caps ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14) : "transparent"
                    border.color: Hardware.caps ? Theme.accent : Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.35)
                    border.width: 3
                    Behavior on color { ColorAnimation { duration: 180 } }
                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "\uf062"
                            color: Hardware.caps ? Theme.accentText : Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.iconXL; bold: true }
                        }
                        T {
                            role: "display"
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Hardware.caps ? "on" : "off"
                            color: Hardware.caps ? Theme.title : Theme.textDim
                        }
                    }
                }
            }

            T {
                role: "body"
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 290
                text: osd.kind === "volume" ? (osd.sink?.description ?? "")
                    : osd.kind === "mic" ? (osd.source?.description ?? "")
                    : osd.kind === "brightness" ? "display" : ""
                visible: text !== ""
                color: Theme.textDim
                elide: Text.ElideRight
            }
        }
    }
}
