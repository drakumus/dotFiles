// The machine the dash runs on. Everything that reads or drives hardware goes through here: the bar, the tabs and the OSD
// never name a file in /sys, a vendor tool or a card. One small file per part. What the dash DOES with it (learning
// brightness, the keyboard light following the charger, caps lock) is Hardware.qml.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: m
    readonly property MachineStats stats: MachineStats {}            // load, memory, disks; also feeds the parts below
    readonly property MachineBattery battery: MachineBattery { stats: m.stats }
    readonly property MachineGpus gpus: MachineGpus { stats: m.stats }
    readonly property MachineScreen screen: MachineScreen {}
    readonly property MachineKeyboard keyboard: MachineKeyboard {}
}
