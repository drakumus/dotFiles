// Bluetooth section of the Network tab, via Quickshell's native BlueZ module.
// Header: power + scan toggles. List: connected, then paired, then (while
// scanning) nearby named devices. Click: connect / disconnect / pair.
// Right-click a paired device: forget (asks first). Scanning stops when the
// tab closes. Pairing prompts (PIN/confirm) still come from blueman's agent.
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

ColumnLayout {
    id: bt
    spacing: 2

    property bool active: false
    property string confirmForget: ""      // address asking "forget?"

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter?.enabled ?? false
    readonly property var devices: {
        const all = adapter ? adapter.devices.values : []
        const shown = all.filter(d => d.paired || d.connected
                                      || (adapter.discovering && d.deviceName && d.deviceName !== d.address))
        const rank = d => d.connected ? 0 : d.paired ? 1 : 2
        return shown.sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name))
    }

    onActiveChanged: if (!active && adapter?.discovering) adapter.discovering = false

    function glyph(icon) {
        if (/headset|headphone|audio-card|speaker/.test(icon)) return "\uf025"
        if (/mouse/.test(icon)) return "\uf245"
        if (/keyboard/.test(icon)) return "\uf11c"
        if (/phone/.test(icon)) return "\uf10b"
        if (/gaming|joystick/.test(icon)) return "\uf11b"
        if (/computer|laptop/.test(icon)) return "\uf109"
        return "\uf293"
    }
    function choose(d) {
        confirmForget = ""
        if (d.connected) d.disconnect()
        else if (d.paired) d.connect()
        else { d.trusted = true; d.pair() }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: 4
        spacing: 8
        Text {
            text: "BLUETOOTH"
            color: Theme.dim
            font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 2 }
        }
        Text {
            visible: bt.adapter !== null
            text: Theme.demo ? "laptop" : (bt.adapter?.name ?? "")
            color: Theme.dim
            opacity: 0.6
            font { family: Theme.font; pixelSize: 10 }
        }
        Item { Layout.fillWidth: true }
        Pill {
            implicitHeight: 24
            visible: bt.powered
            on: bt.adapter?.discovering ?? false
            text: (on ? "\uf110  scanning" : "\uf002  scan")
            onClicked: bt.adapter.discovering = !bt.adapter.discovering
        }
        Pill {
            implicitHeight: 24
            visible: bt.adapter !== null
            on: bt.powered
            text: "\uf293  " + (on ? "on" : "off")
            onClicked: bt.adapter.enabled = !bt.adapter.enabled
        }
    }

    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(col.implicitHeight, 5 * 32)
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: bt.powered && bt.devices.length > 0

        ColumnLayout {
            id: col
            width: flick.width
            spacing: 2
            Repeater {
                model: bt.devices
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property var d: modelData
                    readonly property bool busy: d.state === BluetoothDeviceState.Connecting
                                                 || d.state === BluetoothDeviceState.Disconnecting || d.pairing
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: 6
                    color: hov.hovered ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    HoverHandler { id: hov }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 6; rightMargin: 8 }
                        spacing: 8
                        Text {
                            text: row.d.connected ? "◆" : "◇"
                            color: row.d.connected ? Theme.accent : Theme.goldSoft
                            font { family: Theme.font; pixelSize: 12 }
                        }
                        Text {
                            text: bt.glyph(row.d.icon)
                            color: row.d.connected ? Theme.accent : Theme.dim
                            font { family: Theme.font; pixelSize: 13 }
                            Layout.preferredWidth: 16
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.d.name || row.d.address
                            elide: Text.ElideRight
                            color: row.d.connected ? Theme.text : (row.d.paired ? "#d0d0d0" : Theme.dim)
                            font { family: Theme.font; pixelSize: 12; bold: row.d.connected }
                        }
                        Row {
                            visible: bt.confirmForget === row.d.address
                            spacing: 6
                            Text { text: "forget?"; color: "#f08a6a"; font { family: Theme.font; pixelSize: 11 } }
                            Text {
                                text: "yes"; color: Theme.goldSoft; font { family: Theme.font; pixelSize: 11; bold: true; underline: true }
                                TapHandler { onTapped: { bt.confirmForget = ""; row.d.forget() } }
                            }
                            Text {
                                text: "no"; color: Theme.dim; font { family: Theme.font; pixelSize: 11; underline: true }
                                TapHandler { onTapped: bt.confirmForget = "" }
                            }
                        }
                        Text {
                            visible: row.busy && bt.confirmForget !== row.d.address
                            text: row.d.pairing ? "pairing…"
                                : row.d.state === BluetoothDeviceState.Connecting ? "connecting…" : "disconnecting…"
                            color: Theme.goldSoft
                            font { family: Theme.font; pixelSize: 10 }
                        }
                        Text {
                            visible: !row.busy && bt.confirmForget !== row.d.address && !row.d.connected
                            text: row.d.paired ? "paired" : "new"
                            color: Theme.dim
                            font { family: Theme.font; pixelSize: 10; letterSpacing: 1 }
                        }
                        Text {
                            visible: row.d.batteryAvailable
                            text: "\uf240 " + Math.round(row.d.battery * 100) + "%"
                            color: row.d.battery <= 0.15 ? Theme.critical : Theme.dim
                            font { family: Theme.font; pixelSize: 10 }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        z: -1
                        onClicked: m => {
                            if (m.button === Qt.RightButton) { if (row.d.paired) bt.confirmForget = row.d.address }
                            else bt.choose(row.d)
                        }
                    }
                }
            }
        }
    }

    Text {
        visible: !bt.powered || bt.devices.length === 0
        text: bt.adapter === null ? "◇ no adapter"
            : !bt.powered ? "◇ Bluetooth is off"
            : bt.adapter.discovering ? "◇ looking for devices…" : "◇ no paired devices"
        color: Theme.dim
        font { family: Theme.font; pixelSize: 12 }
        Layout.leftMargin: 6
    }
}
