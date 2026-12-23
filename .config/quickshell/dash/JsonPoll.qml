// Run a command every `interval` ms while `active`, and hand its output over parsed as JSON. Output that is not
// JSON is ignored (the last good value stays). `value` is the latest result; `got(j)` fires on each one.
import QtQuick
import Quickshell.Io

Item {
    id: jp
    visible: false
    property var command: []
    property int interval: 2000
    property bool active: true
    property var value: ({})
    signal got(var j)
    function now() { if (!proc.running && command.length) proc.running = true }
    Process {
        id: proc
        command: jp.command
        stdout: StdioCollector {
            onStreamFinished: { let j; try { j = JSON.parse(text) } catch (e) { return } jp.value = j; jp.got(j) }
        }
    }
    Timer { interval: jp.interval; repeat: true; running: jp.active; triggeredOnStart: true; onTriggered: jp.now() }
}
