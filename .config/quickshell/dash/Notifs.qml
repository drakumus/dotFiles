// Notification daemon for the session (replaces dunst). Keeps every
// notification as history until dismissed, drives the themed popups, a
// do-not-disturb switch, and the unread count waybar's bell shows
// (~/.cache/dash/notif.json + SIGRTMIN+9 to waybar).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: ns

    property bool dnd: false
    property int unread: 0
    property var popups: []                  // notifications currently popped up
    property var arrivedAt: ({})             // id -> ms timestamp
    readonly property var history: server.trackedNotifications.values.slice().reverse()   // newest first

    function markRead() { unread = 0 }
    function clearAll() { for (const n of server.trackedNotifications.values.slice()) n.dismiss() }
    function dropPopup(n) { popups = popups.filter(p => p !== n) }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            ns.arrivedAt[n.id] = Date.now()
            ns.unread += 1
            if (!ns.dnd || n.urgency === NotificationUrgency.Critical)
                ns.popups = [n].concat(ns.popups).slice(0, 4)
        }
    }

    // bell for waybar
    readonly property string barJson: JSON.stringify({
        // count as a small superscript badge, so the bar slot stays narrow
        text: (dnd ? "\uf1f6" : "\uf0f3")
              + (unread > 0 ? "<span size='68%' rise='7pt' weight='bold'>" + (unread > 9 ? "9+" : unread) + "</span>" : ""),
        class: dnd ? "dnd" : (unread > 0 ? "unread" : "idle"),
        tooltip: false
    })
    onBarJsonChanged: writeBar()
    function writeBar() {
        barFile.setText(barJson + "\n")
        signalBar.running = true
    }
    FileView {
        id: barFile
        path: Quickshell.env("HOME") + "/.cache/dash/notif.json"
        blockLoading: true
        printErrors: false
    }
    Process { id: signalBar; command: ["pkill", "-RTMIN+9", "-x", "waybar"] }
    Component.onCompleted: writeBar()
}
