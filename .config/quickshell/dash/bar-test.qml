// Test harness for CraftedBar: shows it on the headless output only, with fixed state.
// qs -p ~/.config/quickshell/dash/bar-test.qml
import QtQuick
import Quickshell
import Quickshell.Wayland


ShellRoot {
    Variants {
        model: Quickshell.screens.filter(s => s.name.startsWith("HEADLESS"))
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 62
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            color: "transparent"
            WlrLayershell.namespace: "quickshell:bartest"
            CraftedBar {
                id: cb
                anchors.left: parent.left; anchors.right: parent.right
                activeTab: "audio"; notifCount: 3
                volumeIcon: Quickshell.env("HOME") + "/.config/waybar/volume/vol-4.svg"
                batteryIcon: Quickshell.env("BAT_ICON") ?? ""
                timeText: Qt.formatTime(new Date(), "HH:mm")
                onTabClicked: t => { activeTab = activeTab === t ? "" : t }
            }
        }
    }
}
