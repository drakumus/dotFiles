// The machine the dash runs on. Everything that reads or drives hardware goes through here: the bar, the tabs and the OSD
// never name a file in /sys, a vendor tool or a card. One small file per part. What the dash DOES with it (learning
// brightness, the keyboard light following the charger, caps lock) is Hardware.qml.
// Where things are is found by looking (machine.sh); nothing here names a model or a path.
// A part the machine lacks says so (`present` false, or it is not in the list) and is simply not drawn.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: m
    // What there is and where, from machine.sh, once at the start; null until it answers.
    property var facts: null
    Process { running: true; command: [Quickshell.shellDir + "/machine.sh"]
        stdout: StdioCollector { onStreamFinished: { try { m.facts = JSON.parse(text) } catch (e) { m.facts = {} } } } }

    readonly property MachineStats stats: MachineStats {}            // load, memory, disks; also feeds the parts below
    readonly property MachineBattery battery: MachineBattery { stats: m.stats; ac: m.facts?.ac ?? "" }
    readonly property MachineGpus gpus: MachineGpus { stats: m.stats; cards: m.facts?.gpus ?? []; names: m.host.gpuNames ?? {} }
    readonly property MachineScreen screen: MachineScreen { known: m.facts !== null; dir: m.facts?.backlight ?? "" }
    readonly property MachineKeyboard keyboard: MachineKeyboard { known: m.facts !== null; dir: m.facts?.keyboard ?? ""; max: m.facts?.keyboardMax ?? 3; how: m.host.keyboard ?? {} }
    readonly property bool powerProfiles: battery.present            // a laptop's matter (the user's call)

    // The machine's own file, ~/.config/dash/host/host.json: only for what cannot be found by looking, or is taste. All optional:
    //   mainScreen   the output with the bar, e.g. "DP-1"
    //   gpuNames     { "<PCI address>": "name to show" }
    //   keyboard     { levels: [names], set: "command, % = the level", light: "command run before it comes on with the charger" }
    readonly property var host: { try { return JSON.parse(hostFile.text()) } catch (e) { return {} } }
    FileView { id: hostFile; path: Quickshell.env("HOME") + "/.config/dash/host/host.json"; blockLoading: true; printErrors: false }

    // The one screen that has the bar, the panels and the notifications: "mainScreen" above; without it, or while that
    // screen is off, the first one there is.
    readonly property var mainScreen: Quickshell.screens.find(s => s.name === m.host.mainScreen) ?? Quickshell.screens[0] ?? null
}
