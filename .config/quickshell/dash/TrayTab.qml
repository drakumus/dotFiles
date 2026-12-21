// Tray tab: notification history (with do-not-disturb and clear) and the
// system tray icons (left click: activate, right click: the app's menu).
// Opening the tab marks notifications read (clears the bar's count).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

ColumnLayout {
    id: tab
    spacing: 12

    property bool active: false
    property string hoverTitle: ""
    onActiveChanged: if (active) Notifs.markRead()

    // ---- notifications --------------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        SectionLabel { text: "NOTIFICATIONS" }
        Text {
            text: Notifs.history.length
            visible: Notifs.history.length > 0
            color: Theme.dim
            font { family: Theme.font; pixelSize: 10 }
        }
        Item { Layout.fillWidth: true }
        // clear all: a pill like do-not-disturb, greyed out when empty
        Rectangle {
            id: clearBtn
            readonly property bool enabled: Notifs.history.length > 0
            implicitHeight: 24
            implicitWidth: clearTxt.implicitWidth + 24
            radius: 12
            color: enabled && clrHov.hovered ? Theme.hover : Theme.surface
            opacity: enabled ? 1 : 0.4
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Behavior on color { ColorAnimation { duration: 120 } }
            HoverHandler { id: clrHov; cursorShape: clearBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
            Text {
                id: clearTxt
                anchors.centerIn: parent
                text: "\uf1f8  clear all"
                color: clearBtn.enabled && clrHov.hovered ? Theme.goldSoft : Theme.dim
                font { family: Theme.font; pixelSize: 12 }
            }
            TapHandler { onTapped: if (clearBtn.enabled) Notifs.clearAll() }
        }
        Pill {
            implicitHeight: 24
            on: Notifs.dnd
            text: (on ? "\uf1f6" : "\uf0f3") + "  " + (on ? "do not disturb" : "alerts on")
            onClicked: Notifs.dnd = !Notifs.dnd
        }
    }

    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(list.implicitHeight, 420)
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: Notifs.history.length > 0
        ColumnLayout {
            id: list
            width: flick.width
            spacing: 6
            Repeater {
                model: Notifs.history
                NotifCard {
                    required property var modelData
                    Layout.fillWidth: true
                    notif: modelData
                    compact: true
                }
            }
        }
    }
    Text {
        visible: Notifs.history.length === 0
        text: Notifs.dnd ? "◇ nothing new · alerts are paused" : "◇ nothing new"
        color: Theme.dim
        font { family: Theme.font; pixelSize: 12 }
        Layout.leftMargin: 6
    }

    Divider {}

    // ---- system tray ----------------------------------------------------
    SectionLabel { text: "SYSTEM TRAY" }
    Flow {
        id: trayFlow
        Layout.fillWidth: true
        spacing: 10
        Repeater {
            model: SystemTray.items.values
            Rectangle {
                id: ti
                required property var modelData
                width: 40; height: 40
                radius: 10
                color: tiHov.hovered ? Theme.hover : Theme.surface
                border.color: tiHov.hovered ? Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.45) : "transparent"
                border.width: 1
                Behavior on color { ColorAnimation { duration: 120 } }
                HoverHandler {
                    id: tiHov
                    cursorShape: Qt.PointingHandCursor
                    onHoveredChanged: tab.hoverTitle = hovered ? (ti.modelData.tooltipTitle || ti.modelData.title || ti.modelData.id) : ""
                }
                Image {
                    anchors.centerIn: parent
                    width: 22; height: 22
                    source: ti.modelData.icon
                    sourceSize: Qt.size(44, 44)
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: m => {
                        if (m.button === Qt.RightButton || ti.modelData.onlyMenu) {
                            if (ti.modelData.hasMenu) {
                                const p = ti.mapToItem(null, 0, ti.height + 4)
                                ti.modelData.display(QsWindow.window, p.x, p.y)
                            }
                        } else if (m.button === Qt.MiddleButton) ti.modelData.secondaryActivate()
                        else ti.modelData.activate()
                    }
                }
            }
        }
    }
    // name of the hovered tray app
    Text {
        Layout.fillWidth: true
        text: tab.hoverTitle
        visible: text !== ""
        color: Theme.goldSoft
        font { family: Theme.font; pixelSize: 11 }
    }
    Text {
        visible: SystemTray.items.values.length === 0
        text: "◇ no tray apps running"
        color: Theme.dim
        font { family: Theme.font; pixelSize: 12 }
        Layout.leftMargin: 6
    }
}
