// Screen capture + clipboard state for the Capture tab.
// Recording state comes from ~/.cache/dash/capture.json, written by
// capture.sh (which also drives waybar's camera icon), so a recording started
// from a Hyprland bind or the dash looks the same everywhere.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: cap

    readonly property string script: Quickshell.shellDir + "/capture.sh"
    readonly property string clipScript: Quickshell.shellDir + "/clip.sh"

    // choices (remembered while the shell runs)
    property string area: "region"      // region | window | screen
    property string audio: "none"       // none | desktop | mic
    property bool annotate: false

    // ---- recording ------------------------------------------------------
    property bool recording: false
    property real startedAt: 0
    property string file: ""
    property int elapsed: 0
    readonly property string elapsedText: Math.floor(elapsed / 60) + ":" + String(elapsed % 60).padStart(2, "0")

    FileView {
        id: stateFile
        path: Quickshell.env("HOME") + "/.cache/dash/capture.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let j = {}
            try { j = JSON.parse(text()) } catch (e) {}
            cap.recording = j.class === "recording"
            cap.startedAt = j.start ?? 0
            cap.file = j.file ?? ""
            cap.tick()
        }
    }
    function tick() { elapsed = recording ? Math.max(0, Math.floor(Date.now() / 1000 - startedAt)) : 0 }
    Timer { interval: 1000; repeat: true; running: cap.recording; onTriggered: cap.tick() }

    // From the dash: `delay` lets the panel close before the picker/grab.
    function run(args, delay) {
        Quickshell.execDetached(["sh", "-c", "sleep " + (delay ?? 0) + "; exec \"$0\" \"$@\"", script].concat(args))
    }
    function shot(delay) { run(["shot", area, annotate ? "annotate" : ""], delay) }
    function record(delay) { run(["record", area, audio], delay) }
    function stop() { run(["stop"], 0) }
    function toggleRecording(delay) { if (recording) stop(); else record(delay) }

    // ---- clipboard (cliphist) ------------------------------------------
    property var clips: []
    property bool clipsLoading: false
    Process {
        id: clipList
        command: [cap.clipScript, "list", "60"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { cap.clips = JSON.parse(text) } catch (e) { cap.clips = [] }
                cap.clipsLoading = false
            }
        }
    }
    function refreshClips() {
        if (clipList.running) return
        clipsLoading = true
        clipList.running = true
    }
    Process { id: clipAct; onExited: cap.refreshClips() }
    function clipDo(args) {
        clipAct.command = [clipScript].concat(args)
        clipAct.running = true
    }
    function copyClip(id) { Quickshell.execDetached([clipScript, "copy", id]) }
    function deleteClip(id) {
        clips = clips.filter(c => c.id !== id)      // instant; the list reloads after
        clipDo(["delete", id])
    }
    function wipeClips() { clips = []; clipDo(["wipe"]) }
}
