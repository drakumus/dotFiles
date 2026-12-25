// The band of runes that floats round the knob on a stone's end (bar/end-cap.png): ten runes, one per workspace,
// between two filaments of light (bar/rune-band.png, made by design/runes/runeband.py), wrapped into a ring and turned
// by shaders/runeband.frag. Centre it on the knob's shaft, on the bar's centre line. `turn` picks the rune in front.
import QtQuick

ShaderEffect {
    id: rb
    property real dir: 1               // 1: the plate is to the right, -1: to the left
    property real turn: 0.05           // turns; rune i faces front at (i + 0.5) / 10
    property real lit: 0.35
    property real spread: 1
    readonly property real knob: 9.5   // the knob's radius (design/bar3d/endcap.py)
    readonly property real radius: 26
    readonly property real bulge: 0   // seen square-on, as the knob is
    readonly property real band: 48
    property size size: Qt.size(width, height)
    property var source: ShaderEffectSource { sourceItem: Image { source: "bar/rune-band.png"; visible: false }      // repeating, so it can turn without a seam
        wrapMode: ShaderEffectSource.Repeat; mipmap: true; smooth: true; hideSource: true }
    width: 84; height: 2 * radius
    property real day: Theme.day ? 1 : 0          // warm light and gold by day
    fragmentShader: "shaders/runeband-v6.frag.qsb"
}
