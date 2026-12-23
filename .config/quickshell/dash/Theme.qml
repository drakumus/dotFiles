// Palette lifted from hyprland.lua / waybar style.css / hyprlock.conf so the
// panel reads as the same system.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property color gold:     "#c3cad6"   // structure metal (forged steel): outlines, fills, rules
    readonly property color goldSoft: "#ebe5d6"   // bright bone ink
    readonly property color amber:    "#6a7180"   // deep metal
    readonly property color gray:     "#595959"   // inactive_border
    // Panel body AND the active waybar group (dash-active.css): opaque so the
    // tab on the bar and the panel below are exactly the same colour.
    readonly property color bg:       "#1d1f2d"
    readonly property color surface:  Qt.rgba(0, 0, 0, 0.20)   // sunk stone
    readonly property color hover:    Qt.rgba(120 / 255, 170 / 255, 255 / 255, 0.10)
    readonly property color track:    "#14151f"
    readonly property color text:     "#ebe5d6"
    readonly property color dim:      "#8f8a7e"
    // Second colour: live / on / connected states only. Gold stays the
    // structure (outline, labels, gauge fills). Live: dash setAccent <hex>
    property color accent:            "#6aa6f4"   // abyssal blue: the crystal light
    readonly property color critical: "#c0616b"   // garnet: low battery, errors
    // Demo/recording mode: masks IPs, network names, location and hostname
    // in the UI (dash setDemo true|false). Display only, nothing else changes.
    property bool demo: false
    // The crafted Quickshell bar replaces waybar when true. While false it only shows on
    // HEADLESS test outputs (dash setCraftedBar true|false).
    property bool craftedBar: true
    readonly property var demoSsids: ["home-mesh", "Hearthstone 5G", "Lantern", "Willow-2G", "Driftwood", "Corner Cafe", "Starlight", "Maple Court"]
    readonly property string font:    "JetBrainsMono Nerd Font"

    // ---- Crafted theme (design/locked-2026-12-21) -------------------------
    // Stone body, forged metal trim, printed type. The trim metal: "silver" (steel, like the bar) or "gold".
    property string metal: "silver"
    function metalStops(m) {   // keyline, deep, body, light, crest
        return m === "gold" ? ["#0b0905", "#6b4f1f", "#b8924c", "#e9cf8f", "#fff4d2"]
                            : ["#07080b", "#4c525e", "#9aa2b0", "#d9dee6", "#ffffff"]
    }
    function brassStops() { return ["#0b0805", "#5e4219", "#a9813d", "#dcbc78", "#fff0c8"] }
    // The open tab's bar crystal as a light: where it is (window px) and how far its light has spread (0..1).
    // Written by the panel; metal on the panel (the timepiece) reads it to catch that light.
    property real lightX: 0
    property real lightY: 26
    // Optimisations under test (switchable live: dash setSmokeScale / setHaze)
    property real smokeScale: 0.5       // the arrival smoke is drawn at this fraction of the screen's pixels
    property bool hazeInShader: true    // the soft haze round the crystal's light is part of the stone's shader, not a canvas redrawn in script
    property real lightSpread: 1
    property real lightFront: 1e6       // px from the crystal: on arrival the light advances as a front behind the smoke
    // Switching tabs: the previous crystal's light, fading out (0..1) while the new one spreads, so nothing blinks.
    property real prevLightX: 0
    property real prevGain: 0
    property real lightGain: 1          // the current light's share; lightGain + prevGain = 1 through a switch
    readonly property real panelH: 970          // the panel is one fixed slab
    // light level at a point of the panel (same model as the slab: one light, upper left)
    function lightAt(x, y) { const d = Math.hypot(x - 640 * 0.18, y + panelH * 0.15); return 1 / (1 + (d / (panelH * 0.9)) ** 2) }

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
    readonly property color textMain:     "#d6cfbd"   // body copy and values
    readonly property color textBright:   "#ebe5d6"   // emphasis: selected, connected, typed input
    readonly property color textDim:      dim         // captions, metadata, empty states, muted
    readonly property color title:        "#d6cfbd"   // headings and readouts: bone ink
    readonly property color accentText:   "#8eaee6"   // cobalt ink: live / on, as text
    readonly property color criticalText: "#d07a6e"   // madder ink: errors, warnings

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
