// The dash's tokens: colours and type. (Layout is in Dims.qml, the arrival's timing
// in Arrival.qml, the crystal light in Light.qml.)
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property color gold:     "#c3cad6"   // the structure metal: outlines, fills, rules. Steel now; the token keeps its old name
    readonly property color gray:     "#595959"   // inactive_border
    // the stone's base tone, for fades and fills that must sit on it unnoticed
    readonly property color bg:       "#1d1f2d"
    readonly property color surface:  Qt.rgba(0, 0, 0, 0.20)   // sunk stone
    // hover transitions: the source lights almost at once, its light spreads; going off is slower
    readonly property int kindle: 70       // a light source coming on
    readonly property int hoverIn: 420     // ...and its light spreading
    readonly property int hoverOut: 480
    readonly property color hover:    Qt.rgba(120 / 255, 170 / 255, 255 / 255, 0.10)
    readonly property color text:     "#ebe5d6"
    readonly property color dim:      "#8f8a7e"
    // Second colour: live / on / connected states only; the structure metal stays the structure.
    // Live: dash setAccent <hex>
    property color accent:            "#6aa6f4"   // abyssal blue: the crystal light
    readonly property color critical: "#c0616b"   // garnet: low battery, errors
    // Demo/recording mode: masks IPs, network names, location and hostname
    // in the UI (dash setDemo true|false). Display only, nothing else changes.
    property bool demo: false
    readonly property var demoSsids: ["home-mesh", "Hearthstone 5G", "Lantern", "Willow-2G", "Driftwood", "Corner Cafe", "Starlight", "Maple Court"]
    readonly property string font:    "JetBrainsMono Nerd Font"

    // ---- Crafted theme (design/locked-2026-12-21) -------------------------
    // Stone body, forged steel trim, printed type.
    readonly property color plateInk:   "#b3ad9e"   // lettering on a wood button
    readonly property color plateInkOn: "#ddd6c4"   // ...when it is selected
    // hairlines and frames: the structure metal at a given strength
    function line(a) { return Qt.rgba(gold.r, gold.g, gold.b, a) }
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
}
