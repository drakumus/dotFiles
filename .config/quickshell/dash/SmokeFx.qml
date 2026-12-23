// The arrival smoke, in a window of its own that is always on screen, so it can start the instant a tab is
// opened: putting the panel's own window on screen stalls the dash for ~0.3 s, and nothing in that window can
// draw until then. This window is transparent and takes no input at all (empty mask). Its smoke is the same
// shader on the same clock and in the same screen coordinates as the smoke the panel draws over itself once it
// is up, so the two are one cloud. The animation is an Animator: it runs on the render thread through the stall.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    property bool left: false
    property real screenW: 2048
    property real barBottom: 52
    property real gap: 8
    property real edge: 14
    property real panelW: 640
    property real lightX: 0            // screen px: the tab's crystal
    property int duration: 1550
    function play() { anim.restart() }

    anchors { top: true; left: win.left; right: !win.left }
    implicitWidth: panelW + edge + 20
    implicitHeight: barBottom + gap + Theme.panelH + 20
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}                    // click-through, always
    WlrLayershell.namespace: "quickshell:smokefx"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    ShaderEffect {
        id: fx
        anchors.fill: parent
        visible: anim.running
        property real progress: 0
        property point origin: Qt.point(win.left ? 0 : win.screenW - win.width, 0)
        property point lightPos: Qt.point(win.lightX, 26)
        property size size: Qt.size(width, height)
        property vector4d rect: Qt.vector4d(win.left ? win.edge : win.screenW - win.panelW - win.edge, win.barBottom + win.gap, win.panelW, Theme.panelH)
        fragmentShader: "shaders/smokefx-v10.frag.qsb"
        UniformAnimator { id: anim; target: fx; uniform: "progress"; from: 0; to: 1; duration: win.duration }
    }
}
