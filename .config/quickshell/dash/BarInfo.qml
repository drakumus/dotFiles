// Live status for the crafted bar's crystals (a singleton: the bar reads it directly).
// Read-only: it never connects, scans or toggles anything, and never touches the dGPU
// (battery.sh only reads runtime_status).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Singleton {
    id: st

    // ---- clock
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property string timeText: Qt.formatTime(clk.date, "HH:mm")

    // ---- volume: three waves fill white, then accent = 6 levels; mute icon when muted (as volume.sh)
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property string volumeIcon: {
        const dir = Quickshell.env("HOME") + "/.config/waybar/volume/"
        if (!sink || sink.muted) return dir + "vol-mute.svg"
        return dir + "vol-" + Math.max(0, Math.min(6, Math.ceil(sink.volume * 6 - 0.001))) + ".svg"
    }

    // ---- battery: the existing script draws the icon (charge, AC, low, dGPU awake)
    property string batteryIcon: ""
    Process { id: bat; command: [Quickshell.env("HOME") + "/.config/waybar/battery.sh"]
        stdout: StdioCollector { onStreamFinished: st.batteryIcon = text.trim() } }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: bat.running = true }
    // plugging in or out redraws it at once (UPower says so); the timer is for the charge creeping and the dGPU ring
    Connections { target: UPower; function onOnBatteryChanged() { bat.running = true } }

    // ---- network: wired / wifi strength / offline (no rescan)
    property string networkGlyph: "󰤨"
    readonly property var wifiGlyphs: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"]
    Process { id: net
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE device 2>/dev/null | grep ':connected$' | head -3; echo ---; nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no 2>/dev/null | grep '^\\*' | head -1"]
        stdout: StdioCollector { onStreamFinished: {
            const parts = text.split("---"), dev = parts[0] ?? "", sig = (parts[1] ?? "").trim()
            if (/^ethernet:/m.test(dev)) st.networkGlyph = "\uf796"
            else if (/^wifi:/m.test(dev)) { const s = parseInt(sig.split(":")[1] ?? "60"); st.networkGlyph = st.wifiGlyphs[Math.max(0, Math.min(4, Math.floor((isNaN(s) ? 60 : s) / 20.01)))] }
            else st.networkGlyph = "󰚪"
        } } }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: net.running = true }

    // ---- workspaces and submap
    readonly property var workspaces: Hyprland.workspaces.values.filter(w => w.id > 0).sort((a, b) => a.id - b.id)
    readonly property int activeWorkspace: Hyprland.focusedWorkspace?.id ?? 0
    readonly property string workspaceName: Hyprland.focusedWorkspace?.name ?? ""
    property string submap: ""
    property bool special: false           // a special (scratchpad) workspace is showing
    Connections { target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "submap") st.submap = ev.data
            else if (ev.name === "activespecialv2") st.special = (ev.data.split(",")[1] ?? "") !== ""
            if (["fullscreen", "workspace", "workspacev2", "focusedmon", "closewindow", "movewindow", "movewindowv2", "activespecialv2"].includes(ev.name)) fsq.running = true
        } }
    // The bar is covered when the workspace on show has a true fullscreen window (2; a maximised one, 1, leaves the
    // bar up). The dash's always-present overlay windows are taken off screen while that is so.
    property bool barHidden: false
    Process { id: fsq; running: true; command: ["sh", "-c", "hyprctl monitors -j; echo '<<>>'; hyprctl clients -j"]
        stdout: StdioCollector { onStreamFinished: { try {
            const [m, c] = text.split("<<>>"); const mon = JSON.parse(m).find(x => x.focused) ?? {}
            const ws = (mon.specialWorkspace?.name ?? "") !== "" ? mon.specialWorkspace.id : mon.activeWorkspace?.id
            st.barHidden = JSON.parse(c).some(w => w.workspace?.id === ws && w.fullscreen === 2)
        } catch (e) {} } } }
    Process { running: true; command: ["hyprctl", "monitors", "-j"]      // initial state
        stdout: StdioCollector { onStreamFinished: { try { st.special = JSON.parse(text).some(m => m.focused && (m.specialWorkspace?.name ?? "") !== "") } catch (e) {} } } }
}
