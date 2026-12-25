// Face wired to the lock's shared state (one per screen).
import QtQuick
import Quickshell
import "face"

Face {
    id: f
    property var screenRef: null
    property var lockRoot: null
    mode: "lock"
    pixel: 1 / (screenRef?.devicePixelRatio ?? 1.25)
    userName: Quickshell.env("USER") ?? ""
    busy: f.lockRoot?.busy ?? false
    message: f.lockRoot?.message ?? ""
    messageIsError: f.lockRoot?.messageIsError ?? false
    capsOn: f.lockRoot?.caps ?? false
    stats: f.lockRoot?.stats ?? ({})
    // layout work in preview: LOCK_RING_ONLY=1, `ipc call lock ring cx cy r rot`
    ringOnly: (f.lockRoot?.preview ?? false) && Quickshell.env("LOCK_RING_ONLY") === "1"
    ringGeom: f.lockRoot?.ringGeom ?? null
    spiralGeom: f.lockRoot?.spiralGeom ?? null
    replayN: f.lockRoot?.replayN ?? 0
    timeOverride: f.lockRoot?.fakeMin ?? -1
    dayHint: f.lockRoot?.dayHint ?? ""
    forceGrid: f.lockRoot?.forceGrid ?? false
    onSubmit: pw => f.lockRoot.auth(pw)
    // preview only: Esc on an empty field closes it (does nothing when really locked)
    onCancel: if (f.lockRoot?.preview) Qt.quit()
    Component.onCompleted: focusInput()
    Connections { target: f.lockRoot; function onFailed() { f.fail(); f.focusInput() } }
}
