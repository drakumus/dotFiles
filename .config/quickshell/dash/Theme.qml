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

    // ---- Type ------------------------------------------------------------
    // Three text sizes, plus one display size for big numerals only (clock,
    // temperature, OSD). Use the T component with a role rather than setting
    // sizes or colours on Text directly.
    readonly property int small:   14
    readonly property int body:    16
    readonly property int large:   20
    readonly property int display: 44
    // glyph sizes (icons aren't text)
    readonly property int iconS:  16
    readonly property int iconM:  20
    readonly property int iconL:  26
    readonly property int iconXL: 40
    // Scale a layout size (row height, label column...) with the type:
    // sizes were tuned for 12 px body text.
    function sp(n) { return Math.round(n * body / 12) }

    // Text colours. Overrides on a T should use these, nothing ad hoc.
    readonly property color textMain:     "#d8d8de"   // body copy and values
    readonly property color textBright:   "#ffffff"   // emphasis: selected, connected, typed input
    readonly property color textDim:      dim         // captions, metadata, empty states, muted
    readonly property color title:        goldSoft    // headings and readouts
    readonly property color accentText:   Qt.lighter(accent, 1.25)   // live / on, as text
    readonly property color criticalText: Qt.lighter(critical, 1.3)  // errors, warnings, as text

    // Roles: size, weight, colour, small caps + tracking.
    readonly property var roles: ({
        display:      { size: display, bold: true,  color: title,        caps: false, spacing: 0 },
        title1:       { size: large,   bold: true,  color: title,        caps: false, spacing: 0 },
        accentTitle1: { size: large,   bold: true,  color: accentText,   caps: false, spacing: 0 },
        title2:       { size: body,    bold: true,  color: title,        caps: false, spacing: 0 },
        title3:       { size: small,   bold: true,  color: gold,         caps: true,  spacing: 1.5 },  // section headings
        label:        { size: small,   bold: true,  color: textDim,      caps: true,  spacing: 1.5 },  // keys of key/value rows
        body:         { size: body,    bold: false, color: textMain,     caps: false, spacing: 0 },
        bodyBright:   { size: body,    bold: false, color: textBright,   caps: false, spacing: 0 },
        bodyAccent:   { size: body,    bold: false, color: accentText,   caps: false, spacing: 0 },
        caption:      { size: small,   bold: false, color: textDim,      caps: false, spacing: 0 }
    })

    // Dial look: "ticked" (gauge ticks), "ring" (thick arc + glow),
    // "segments" (LED blocks). Switchable live over IPC: dash setStyle <name>.
    property string dialStyle: "ticked"

    // Logical px per pixel of the zoci-ui pack art: 1 / monitor scale (1.25),
    // i.e. one physical pixel each. The art is too low-res to scale up.
    readonly property real pixel: 0.8
}
