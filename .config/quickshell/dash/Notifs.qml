// Notification daemon for the session (replaces dunst). Keeps every
// notification as history until dismissed, drives the themed popups, a
// do-not-disturb switch, and the unread count on the bar's bell crystal.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: ns

    property bool dnd: false
    property int unread: 0
    property var popups: []                  // notifications currently popped up
    property var arrivedAt: ({})             // id -> ms timestamp
    readonly property var history: server.trackedNotifications.values.slice().reverse()   // newest first

    function markRead() { unread = 0 }
    function clearAll() { for (const n of server.trackedNotifications.values.slice()) n.dismiss(); unread = 0 }
    onHistoryChanged: if (unread > history.length) unread = history.length      // there cannot be more unread than there are notifications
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
}
