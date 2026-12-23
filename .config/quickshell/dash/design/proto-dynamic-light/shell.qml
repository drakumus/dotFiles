// Lighting prototype: renders ONLY on the off-screen HEADLESS-PROTO output.
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    PanelWindow {
        readonly property var target: Quickshell.screens.find(s => s.name === "HEADLESS-PROTO") ?? null
        screen: target
        visible: target !== null                 // never fall back to the real screen
        anchors { top: true; left: true }
        implicitWidth: 1560; implicitHeight: 1200
        color: "#101118"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        Column {
            x: 20; y: 20; spacing: 20
            Row { spacing: 20
                LitPanel { metal: "silver"; lightX: 235 }
                LitPanel { metal: "silver"; lightX: 235; hoverIndex: 0; hoverColor: "#ffd9a0" }
                LitPanel { metal: "silver"; lightX: 235; hoverIndex: 0; hoverColor: "#7fb0ff" } }
            Row { spacing: 20
                LitPanel { metal: "gold"; lightX: 235 }
                LitPanel { metal: "gold"; lightX: 235; hoverIndex: 0; hoverColor: "#ffd9a0" }
                LitPanel { metal: "gold"; lightX: 235; hoverIndex: 0; hoverColor: "#7fb0ff" } }
        }
    }
}
