// One notification, used for popups and in the Tray tab history.
// Click the card = default action (if the app offers one) and dismiss;
// x = dismiss; action buttons in the accent; critical urgency in garnet.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: c
    required property var notif
    property bool compact: false             // history rows: tighter, no actions
    signal closed()

    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property var defaultAction: (notif?.actions ?? []).find(a => a.identifier === "default") ?? null
    readonly property var buttons: (notif?.actions ?? []).filter(a => a.identifier !== "default")
    readonly property string iconSrc: {
        const img = notif?.image ?? ""
        if (img) return img
        const ic = notif?.appIcon ?? ""
        if (ic.startsWith("/") || ic.startsWith("file:")) return ic
        return Quickshell.iconPath(ic || (notif?.desktopEntry ?? ""), true)
    }
    function ago(t) {
        const s = Math.floor((Date.now() - t) / 1000)
        return s < 60 ? "now" : s < 3600 ? Math.floor(s / 60) + "m" : Math.floor(s / 3600) + "h"
    }
    readonly property double arrived: Notifs.arrivedAt[notif?.id] ?? Date.now()

    implicitHeight: col.implicitHeight + (compact ? 16 : 22)
    radius: 10
    color: hov.hovered ? Qt.rgba(1, 1, 1, 0.06) : Theme.surface
    border.color: critical ? Theme.critical : Qt.rgba(222 / 255, 195 / 255, 139 / 255, compact ? 0.18 : 0.45)
    border.width: 1
    Behavior on color { ColorAnimation { duration: 120 } }
    HoverHandler { id: hov; cursorShape: c.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler {
        onTapped: {
            if (c.defaultAction) c.defaultAction.invoke()
            c.notif.dismiss()
            c.closed()
        }
    }

    RowLayout {
        id: row
        anchors { fill: parent; margins: c.compact ? 8 : 11 }
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: c.compact ? 28 : 36
            Layout.preferredHeight: Layout.preferredWidth
            Image {
                id: ic
                anchors.fill: parent
                source: c.iconSrc
                sourceSize: Qt.size(64, 64)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: ic.status !== Image.Ready
                text: "\uf0f3"
                color: c.critical ? Theme.critical : Theme.gold
                font { family: Theme.font; pixelSize: c.compact ? 15 : 18 }
            }
        }

        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: (c.notif?.appName || "notification").toUpperCase()
                    color: c.critical ? Theme.critical : Theme.gold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font { family: Theme.font; pixelSize: 9; bold: true; letterSpacing: 1.4 }
                }
                Text {
                    text: c.ago(c.arrived)
                    color: Theme.dim
                    font { family: Theme.font; pixelSize: 9 }
                }
                Text {
                    text: "\uf00d"
                    color: xh.hovered ? Theme.goldSoft : Theme.dim
                    font { family: Theme.font; pixelSize: 11 }
                    HoverHandler { id: xh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: { c.notif.dismiss(); c.closed() } }
                }
            }
            Text {
                Layout.fillWidth: true
                text: c.notif?.summary ?? ""
                color: Theme.goldSoft
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: 12; bold: true }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: c.notif?.body ?? ""
                textFormat: Text.StyledText
                color: "#c8c8c8"
                wrapMode: Text.Wrap
                maximumLineCount: c.compact ? 2 : 4
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: 11 }
            }
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 6
                visible: !c.compact && c.buttons.length > 0
                Repeater {
                    model: c.buttons
                    Rectangle {
                        required property var modelData
                        implicitHeight: 24
                        implicitWidth: at.implicitWidth + 20
                        radius: 12
                        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, ah.hovered ? 0.28 : 0.16)
                        border.color: Theme.accent
                        border.width: 1
                        HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
                        Text {
                            id: at
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            color: Qt.lighter(Theme.accent, 1.3)
                            font { family: Theme.font; pixelSize: 11 }
                        }
                        TapHandler { onTapped: { parent.modelData.invoke(); c.notif.dismiss(); c.closed() } }
                    }
                }
            }
        }
    }
}
