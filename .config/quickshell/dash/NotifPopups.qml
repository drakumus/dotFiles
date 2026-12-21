// Notification popups: cards that slide down under the bar's tray (bell)
// group, newest on top. They time out after 5 s (or the app's timeout);
// critical ones stay until dismissed. Timing out only hides the popup, the
// notification stays in the Tray tab history. Fixed-size, click-through
// except over the cards.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

PanelWindow {
    id: win
    property var geo: null
    property bool suppressed: false          // dash open on the Tray tab

    readonly property real barBottom: geo?.barBottom ?? 42
    readonly property real screenW: geo?.screenWidth ?? 2048
    readonly property var group: geo?.groups?.tray ?? null
    readonly property real centerX: group ? group.x + group.w / 2 : screenW - 200

    visible: Notifs.popups.length > 0 && !suppressed
    color: "transparent"
    anchors { top: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    margins {
        top: 0
        right: Math.round(Math.max(6, Math.min(win.screenW - win.centerX - implicitWidth / 2, win.screenW - implicitWidth - 6)))
    }
    implicitWidth: 380
    implicitHeight: 760
    mask: Region { item: stack }
    WlrLayershell.namespace: "quickshell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Column {
        id: stack
        x: 0
        y: win.barBottom + 8
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.popups
            Item {
                id: slot
                required property var modelData
                width: stack.width
                height: card.implicitHeight
                opacity: 0
                property real dx: 30
                Component.onCompleted: enter.start()
                ParallelAnimation {
                    id: enter
                    NumberAnimation { target: slot; property: "opacity"; to: 1; duration: 200; easing.type: Easing.OutQuad }
                    NumberAnimation { target: slot; property: "dx"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                }
                SequentialAnimation {
                    id: leave
                    ParallelAnimation {
                        NumberAnimation { target: slot; property: "opacity"; to: 0; duration: 180 }
                        NumberAnimation { target: slot; property: "dx"; to: 30; duration: 180; easing.type: Easing.InCubic }
                    }
                    ScriptAction { script: Notifs.dropPopup(slot.modelData) }
                }
                Timer {
                    running: slot.modelData.urgency !== NotificationUrgency.Critical && !hold.hovered
                    interval: slot.modelData.expireTimeout > 0 ? slot.modelData.expireTimeout : 5000
                    onTriggered: leave.start()
                }
                HoverHandler { id: hold }                 // hovering pauses the timeout
                Connections {                             // dismissed elsewhere (tab, app)
                    target: slot.modelData
                    function onClosed() { leave.start() }
                }

                NotifCard {
                    id: card
                    x: slot.dx
                    width: parent.width
                    notif: slot.modelData
                    color: Theme.bg
                    onClosed: leave.start()
                    // gold frame like the dash / OSD
                    border.color: critical ? Theme.critical : Theme.gold
                    border.width: 2
                    radius: 12
                }
            }
        }
    }
}
