// The machine the dash runs on. Everything that reads or drives hardware goes through here: the bar, the tabs and the OSD
// never name a file in /sys, a vendor tool or a card. One small file per part. What the dash DOES with it (learning
// brightness, the keyboard light following the charger, caps lock) is Hardware.qml.
// A part the machine lacks says so (`present` false, or it is not in the list) and is simply not drawn.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: m
    readonly property MachineStats stats: MachineStats {}            // load, memory, disks; also feeds the parts below
    readonly property MachineBattery battery: MachineBattery { stats: m.stats }
    readonly property MachineGpus gpus: MachineGpus { stats: m.stats }
    readonly property MachineScreen screen: MachineScreen {}
    readonly property MachineKeyboard keyboard: MachineKeyboard {}
    readonly property bool powerProfiles: battery.present            // a laptop's matter (the user's call)

    // The one screen that has the bar, the panels and the notifications: the output named "mainScreen" in the machine's own
    // file, ~/.config/dash/host/host.json; without a file, or while that screen is off, the first one there is.
    readonly property var mainScreen: Quickshell.screens.find(s => s.name === m.host.mainScreen) ?? Quickshell.screens[0] ?? null
    readonly property var host: { try { return JSON.parse(hostFile.text()) } catch (e) { return {} } }
    FileView { id: hostFile; path: Quickshell.env("HOME") + "/.config/dash/host/host.json"; blockLoading: true; printErrors: false }
}
