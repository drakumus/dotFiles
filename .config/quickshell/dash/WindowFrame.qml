// A forged steel rail round every window in view (WindowRail), with a gem in each corner that lights on the focused
// one. Drawn on a click-through layer over the gaps round the windows. Hyprland says where the windows are; a rail
// cannot follow a moving window frame by frame, so whenever any box changes the rails are put away at once and come
// back when things have held still for a moment. A change of focus moves nothing: only the gems change. Nothing is
// drawn for a window with no gap round it, or while a window is fullscreen. While a special workspace is up, only its
// windows are framed.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: wf
    property bool on: true
    readonly property real rimW: 2.1
    readonly property real pad: 22                      // the item is this much bigger than the window all round: room for the glow
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}                                     // takes no clicks
    WlrLayershell.namespace: "quickshell:frame"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: on

    // the windows' boxes on the workspace in view, as last heard, and the ones the rails are drawn round
    property var boxes: []
    property var shown: []
    property string key: ""
    property string focused: ""          // the focused window (its address): the one whose gems are lit
    function heard(list) {
        const ws = Hyprland.focusedWorkspace?.id ?? -1
        // while a special workspace (the scratchpad) is up, its windows are the ones in view: they cover the rest
        const here = (list || []).filter(c => c.mapped && !c.hidden && c.monitor === 0
                                              && (special !== "" ? c.workspace.name === special : (c.workspace.id === ws || c.pinned)))
        let out = [], lit = ""
        if (!here.some(c => c.fullscreen)) for (const c of here) {
            if (c.focusHistoryID === 0) lit = c.address
            const x = c.at[0], y = c.at[1], w = c.size[0], h = c.size[1]
            if (x >= 6 && x + w <= wf.width - 6 && y + h <= wf.height - 6) out.push({ a: c.address, x: x, y: y, w: w, h: h })      // a gap to stand in
        }
        focused = lit                                     // the gems follow the focus at once; the rails do not move for it
        const k = JSON.stringify(out)
        if (k === key) return
        key = k; boxes = out; rails.opacity = 0; settle.restart()        // something moved: away at once, back when it has held still
    }
    Timer { id: settle; interval: 170; onTriggered: { wf.shown = wf.boxes; if (wf.shown.length) back.restart() } }
    NumberAnimation { id: back; target: rails; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutQuad }

    // Hyprland's events say when to look; for a short while after one, look often (windows may still be moving)
    JsonPoll { id: poll; command: ["hyprctl", "clients", "-j"]; interval: busy.running ? 90 : 1200; active: wf.on; onGot: j => wf.heard(j) }
    Timer { id: busy; interval: 900 }
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "activespecial") mon.now(); busy.restart(); poll.now() } }
    // which special workspace is up, if any ("special:scratch"): asked at the start and whenever one is shown or put away
    property string special: ""
    JsonPoll { id: mon; command: ["hyprctl", "monitors", "-j"]; active: false
        onGot: j => { const m = (j || []).find(m => m.id === 0); wf.special = m?.specialWorkspace?.name ?? ""; poll.now() } }
    Component.onCompleted: mon.now()

    Item {
        id: rails
        anchors.fill: parent
        opacity: 0
        visible: opacity > 0
        Repeater {
            model: wf.shown
            WindowRail {
                required property var modelData
                x: modelData.x - wf.pad; y: modelData.y - wf.pad
                width: modelData.w + 2 * wf.pad; height: modelData.h + 2 * wf.pad
                pad: wf.pad; rimW: wf.rimW
                active: modelData.a === wf.focused
                z: active ? 1 : 0                     // the active window's glow lies over the others' rails
            }
        }
    }
}
