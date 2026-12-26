// Live status for the crafted bar's crystals (a singleton: the bar reads it directly).
// Read-only: it never connects, scans or toggles anything. The hardware comes from Machine.qml.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire

Singleton {
    id: st

    // ---- clock
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property string timeText: Qt.formatTime(clk.date, "HH:mm")

    // ---- volume: three waves fill white, then accent = 6 levels; mute icon when muted (as volume.sh)
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property string volumeIcon: {
        const dir = Theme.day ? Quickshell.shellDir + "/assets/volume-day/" : Quickshell.env("HOME") + "/.config/waybar/volume/"      // the same icons, their accent amber by day
        if (!sink || sink.muted) return dir + "vol-mute.svg"
        return dir + "vol-" + Math.max(0, Math.min(6, Math.ceil(sink.volume * 6 - 0.001))) + ".svg"
    }

    // ---- battery: a bar filled to the exact charge. Green on AC (charging or held at the charge limit), garnet at
    // 15% and under on battery, white otherwise; a blue band round it while the dGPU is awake (drawing power).
    // By day the crystal is garnet, so red is amber and the band is gilt.
    readonly property int batPct: Machine.battery.percent
    readonly property bool onAC: Machine.battery.onAC
    readonly property bool dgpuAwake: Machine.gpus.discreteAwake
    readonly property string batteryIcon: {
        const fill = onAC ? "#7fd18b" : (batPct <= 15 ? (Theme.day ? "#ffb03a" : "#c0616b") : "#ffffff"), w = (13.8 * Math.min(100, batPct) / 100).toFixed(2)
        const awake = Theme.day ? "#f4c25f" : "#7cc4ff"
        const ring = dgpuAwake ? '<rect x="1.55" y="5.85" width="19.5" height="12.3" rx="3.4" fill="none" stroke="' + awake + '" stroke-width="1.7"/><rect x="20.3" y="8.4" width="3.2" height="7.2" rx="1.3" fill="' + awake + '"/>' : ""
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0.6 4.9 23.2 14.2" width="23.2" height="14.2">' + ring
            + '<rect x="3.1" y="7.4" width="16.4" height="9.2" rx="2" fill="none" stroke="#ffffff" stroke-width="1.4"/><rect x="20.2" y="10.1" width="1.7" height="3.8" rx="0.6" fill="#ffffff"/>'
            + '<rect x="4.4" y="8.7" width="' + w + '" height="6.6" rx="1" fill="' + fill + '"/></svg>')
    }

    // ---- no battery: a chip, its die lit, with the same band round it while the dGPU is awake
    readonly property string chipIcon: {
        const awake = Theme.day ? "#f4c25f" : "#7cc4ff"; let pins = ""
        for (const p of [8.8, 12, 15.2]) pins += "M" + p + " 4.6V7M" + p + " 17V19.4M4.6 " + p + "H7M17 " + p + "H19.4"
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="1 1 22 22" width="22" height="22">'
            + (dgpuAwake ? '<rect x="2" y="2" width="20" height="20" rx="4.6" fill="none" stroke="' + awake + '" stroke-width="1.7"/>' : "")
            + '<path d="' + pins + '" stroke="#ffffff" stroke-width="1.3" stroke-linecap="round" fill="none"/>'
            + '<rect x="7" y="7" width="10" height="10" rx="1.8" fill="none" stroke="#ffffff" stroke-width="1.4"/><rect x="9.9" y="9.9" width="4.2" height="4.2" rx="0.7" fill="#ffffff"/></svg>')
    }
    readonly property string systemIcon: Machine.battery.present ? batteryIcon : chipIcon

    // ---- network: wired / wifi strength / offline (no rescan)
    property string networkGlyph: "󰤨"
    readonly property var wifiGlyphs: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"]
    Process { id: net
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE device 2>/dev/null | grep ':connected$' | head -3; echo ---; nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no 2>/dev/null | grep '^\\*' | head -1"]
        stdout: StdioCollector { onStreamFinished: {
            const parts = text.split("---"), dev = parts[0] ?? "", sig = (parts[1] ?? "").trim()
            if (/^ethernet:/m.test(dev)) st.networkGlyph = "󰈀"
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
    // The bar is covered when the workspace on show on its screen has a true fullscreen window (2; a maximised one, 1, leaves the
    // bar up). The dash's always-present overlay windows are taken off screen while that is so.
    property bool barHidden: false
    Process { id: fsq; running: true; command: ["sh", "-c", "hyprctl monitors -j; echo '<<>>'; hyprctl clients -j"]
        stdout: StdioCollector { onStreamFinished: { try {
            const [m, c] = text.split("<<>>"); const mon = JSON.parse(m).find(x => x.name === Machine.mainScreen?.name) ?? {}
            const ws = (mon.specialWorkspace?.name ?? "") !== "" ? mon.specialWorkspace.id : mon.activeWorkspace?.id
            st.barHidden = JSON.parse(c).some(w => w.workspace?.id === ws && w.fullscreen === 2)
        } catch (e) {} } } }
    Process { running: true; command: ["hyprctl", "monitors", "-j"]      // initial state
        stdout: StdioCollector { onStreamFinished: { try { st.special = JSON.parse(text).some(m => m.focused && (m.specialWorkspace?.name ?? "") !== "") } catch (e) {} } } }
}
