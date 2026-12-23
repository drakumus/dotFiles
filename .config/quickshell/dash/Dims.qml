// Where things are and how big (logical px). The one place these numbers live: the bar, the panel, the shaders'
// uniforms and the lights all read them from here.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // ---- bar
    readonly property int barH: 52                 // the zone the bar reserves; panels hang below it
    readonly property int barWindowH: 62           // the bar's window is taller: the stone's ragged edge overhangs
    readonly property int crystalY: 26             // centre line of the crystals and the clock
    readonly property int crystalD: 40
    readonly property int leftW: 236               // the left slate piece
    readonly property int rightW: 494              // the right slate + steel plate
    readonly property real hollowX: 186            // workspace number's hollow, on the left piece
    readonly property real clockX: 433.5           // clock centre, from the right piece's left edge
    readonly property var tabOrder: ["tray", "keys", "capture", "audio", "network", "system", "time"]     // left to right
    readonly property var leftX: ({ tray: 34, keys: 110 })                                                 // crystal centres, from the screen's left
    readonly property var rightX: ({ capture: 51, audio: 127, network: 203, system: 279, time: 355 })     // ...from the right piece's left edge
    function onLeft(tab) { return tab in leftX }
    function crystalX(tab, screenW) { return tab in leftX ? leftX[tab] : screenW - rightW + (rightX[tab] ?? 0) }

    // ---- panel: one fixed slab
    readonly property int panelW: 640
    readonly property int panelH: 970
    readonly property int panelGap: 8              // air between the bar and the slab
    readonly property int panelEdge: 14            // ...and between the slab and the screen edge
    readonly property int rimOverhang: 12          // the forged rim stands this far outside the slab
}
