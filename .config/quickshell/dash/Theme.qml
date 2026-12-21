// Palette lifted from hyprland.lua / waybar style.css / hyprlock.conf so the
// panel reads as the same system.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property color gold:     "#dec38b"   // active_border stop
    readonly property color goldSoft: "#f1e5ac"   // waybar workspace glyphs
    readonly property color amber:    "#b88d3e"   // shadow colour
    readonly property color gray:     "#595959"   // inactive_border
    // Panel body AND the active waybar group (dash-active.css): opaque so the
    // tab on the bar and the panel below are exactly the same colour.
    readonly property color bg:       "#1f2030"
    readonly property color surface:  Qt.rgba(1, 1, 1, 0.04)
    readonly property color hover:    Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.10)
    readonly property color track:    "#34353f"
    readonly property color text:     "#ffffff"
    readonly property color dim:      "#8a8a8a"
    // Second colour: live / on / connected states only. Gold stays the
    // structure (outline, labels, gauge fills). Live: dash setAccent <hex>
    property color accent:            "#7fa6cf"   // steel blue (picked over verdigris / violet / red)
    readonly property color critical: "#c0616b"   // garnet: low battery, errors
    // Demo/recording mode: masks IPs, network names, location and hostname
    // in the UI (dash setDemo true|false). Display only, nothing else changes.
    property bool demo: false
    readonly property var demoSsids: ["home-mesh", "Hearthstone 5G", "Lantern", "Willow-2G", "Driftwood", "Corner Cafe", "Starlight", "Maple Court"]
    readonly property string font:    "JetBrainsMono Nerd Font"

    // Dial look: "ticked" (gauge ticks), "ring" (thick arc + glow),
    // "segments" (LED blocks). Switchable live over IPC: dash setStyle <name>.
    property string dialStyle: "ticked"

    // Logical px per pixel of the zoci-ui pack art: 1 / monitor scale (1.25),
    // i.e. one physical pixel each. The art is too low-res to scale up.
    readonly property real pixel: 0.8
}
