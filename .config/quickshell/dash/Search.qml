// Search: the launcher, as a small stone slab in the panel's steel. Its own crystal, set in a collar on the top rail,
// is the light: opening kindles it and the light spreads over the slab (Light.qml, borrowed while this is open).
// Type to filter the installed applications; the chosen row is a lit plate. Enter launches, Esc closes.
// Fill the window with it; `shown` opens it. `closed()` asks the owner to put it away.
import QtQuick
import Quickshell
import Quickshell.Widgets
import QtQuick.Effects

Item {
    id: se
    property bool shown: false
    signal closed()
    property real restoreX: 0          // where the light goes back to (the open tab's crystal on the bar)
    function release() { if (Light.y !== Dims.crystalY) { Light.y = Dims.crystalY; Light.moveTo(restoreX, false) } }
    onVisibleChanged: if (!visible && !shown) release()         // once it has faded out
    property alias query: input.text
    property alias index: list.currentIndex
    readonly property int rowH: 39
    readonly property int rows: 8
    readonly property real slabW: 600
    readonly property real slabH: 440
    readonly property real sx: Math.round((width - slabW) / 2)
    readonly property real sy: Math.round(height * 0.22)
    readonly property real crystalX: sx + slabW / 2
    readonly property real crystalY: sy + 4.5                 // the collar's centre, on the top rail
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: se.shown ? 90 : 160 } }

    // the applications, best match first: a name that starts with the query, then a word that does, then any hit
    // in the name, then in what the entry says about itself
    readonly property var all: DesktopEntries.applications.values.filter(e => !e.noDisplay)
    readonly property var hits: {
        const q = input.text.trim().toLowerCase()
        const out = []
        for (const e of all) {
            const n = (e.name || "").toLowerCase()
            let s = -1
            if (!q) s = 0
            else if (n.startsWith(q)) s = 4
            else if (n.split(/[\s\-_]+/).some(w => w.startsWith(q))) s = 3
            else if (n.includes(q)) s = 2
            else if (((e.genericName || "") + " " + (e.comment || "") + " " + (e.keywords || []).join(" ")).toLowerCase().includes(q)) s = 1
            if (s >= 0) out.push({ e: e, s: s, n: n })
        }
        out.sort((a, b) => b.s - a.s || a.n.localeCompare(b.n))
        return out.map(o => o.e)
    }
    property bool glide: false          // the selector glides between rows (not when the list itself changes)
    onHitsChanged: { glide = false; list.currentIndex = 0 }
    function nudge(d) { const n = list.currentIndex + d; if (n >= 0 && n < hits.length) { glide = true; list.currentIndex = n } }      // a step that stops at the ends
    function launch() { const e = hits[list.currentIndex]; if (e) { e.execute(); se.closed() } }
    function move(d) { if (!hits.length) return; const n = list.currentIndex + d; glide = n >= 0 && n < hits.length; list.currentIndex = (n + hits.length) % hits.length }

    onShownChanged: {
        if (shown) { input.text = ""; list.currentIndex = 0; input.forceActiveFocus()
            Light.y = crystalY; Light.moveTo(crystalX, false); Light.kindle() }
    }

    Rectangle { anchors.fill: parent; color: Qt.rgba(0.01, 0.015, 0.03, 0.38) }           // the rest of the screen steps back
    MouseArea { anchors.fill: parent; onClicked: se.closed() }

    Slab {
        id: slab
        x: se.sx; y: se.sy; width: se.slabW; height: se.slabH
        slabX: se.sx; slabY: se.sy
        rim: "rim-search"; crop: Qt.rect(0, 0, se.slabW, se.slabH)
        MouseArea { anchors.fill: parent }                                                // clicks on the slab stay on it

        Crystal { d: 22; glyph: ""; seed: 7; glow: se.shown ? 1 : 0; castR: 26; x: se.slabW / 2 - 11; y: 4.5 - 11 }

        Item {      // the query's bed
            id: bed
            x: 30; y: 32; width: se.slabW - 60; height: Theme.sp(38)
            Trough { anchors.fill: parent; focused: true }
            Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: "\uf002"; color: Theme.gold; font { family: Theme.font; pixelSize: Theme.iconS } }
            TextInput {
                id: input
                anchors { fill: parent; leftMargin: 44; rightMargin: 70 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.textBright; clip: true
                selectionColor: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                font { family: Theme.font; pixelSize: Theme.body + 1 }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: "search…"; color: Theme.textDim; font: input.font }
                Keys.onEscapePressed: se.closed()
                Keys.onReturnPressed: se.launch()
                Keys.onEnterPressed: se.launch()
                Keys.onDownPressed: se.move(1)
                Keys.onUpPressed: se.move(-1)
                Keys.onTabPressed: se.move(1)
                Keys.onBacktabPressed: se.move(-1)
                Keys.onPressed: e => {
                    if (!(e.modifiers & Qt.ControlModifier)) return
                    if (e.key === Qt.Key_N || e.key === Qt.Key_J) { se.move(1); e.accepted = true }
                    else if (e.key === Qt.Key_P || e.key === Qt.Key_K) { se.move(-1); e.accepted = true }
                    else if (e.key === Qt.Key_U) { input.text = ""; e.accepted = true }
                }
            }
            T { role: "caption"; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                text: se.hits.length; color: Theme.textBright; opacity: 0.8 }
        }

        // more rows above or below: a chevron in the gap, which also steps the list while the pointer rests on it
        ScrollArrow { up: true; more: !list.atYBeginning; x: (se.slabW - width) / 2; y: list.y - 16; onStep: se.nudge(-1) }
        ScrollArrow { more: !list.atYEnd; x: (se.slabW - width) / 2; y: list.y + list.height; onStep: se.nudge(1) }
        Item {      // the list's edge mask: clear, but fading out toward an edge that has more rows beyond it
            id: edgeMask
            x: list.x; y: list.y; width: list.width; height: list.height
            visible: false; layer.enabled: true
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: list.atYBeginning ? "white" : "transparent" }
                    GradientStop { position: 0.07; color: "white" }
                    GradientStop { position: 0.93; color: "white" }
                    GradientStop { position: 1; color: list.atYEnd ? "white" : "transparent" }
                }
            }
        }
        ListView {
            id: list
            x: 12; y: bed.y + bed.height + 18; width: se.slabW - 24; height: se.rows * se.rowH       // wider than the rows' content: the selector's crystals sit at its ends
            clip: true; interactive: false
            WheelHandler { onWheel: e => se.nudge(e.angleDelta.y > 0 ? -1 : 1) }
            model: se.hits
            // The list moves the selector itself, and scrolls with it in the same motion. Its motion keeps its speed when
            // the target changes mid-way, so a held key gives one steady run and not a start and stop at every row.
            // A new query, or wrapping round the ends, goes straight there.
            highlightMoveDuration: se.glide ? 110 : 1; highlightMoveVelocity: -1
            cacheBuffer: se.rowH * 10                    // rows just off the edge are ready before they are scrolled to
            // The view follows the selector itself (not the row it is heading for), and keeps it a row in from the top
            // and bottom while there is more that way, so it is never run half out of sight.
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: se.rowH; preferredHighlightEnd: height - se.rowH
            // Rows passing the top and bottom fade out over the stone; they are not cut off square.
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: edgeMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
            // the chosen row: one of the clock's white crystals at each end, and their light meeting across it
            highlight: Item {
                RowLight { anchors.fill: parent }
                // the timepiece's white minute stone (design/search3d/crystal.py), lying along the row
                Image { source: Theme.day ? "panel/day/row-garnet.png" : "panel/row-stone.png"; width: 24; height: 24; x: 8; y: parent.height / 2 - 12; smooth: true; mipmap: true }
                Image { source: Theme.day ? "panel/day/row-garnet.png" : "panel/row-stone.png"; width: 24; height: 24; x: parent.width - 32; y: parent.height / 2 - 12; smooth: true; mipmap: true; mirror: true }
            }
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool chosen: ListView.isCurrentItem
                width: list.width; height: se.rowH
                IconImage { id: ic; x: 46; anchors.verticalCenter: parent.verticalCenter; implicitSize: 24
                    asynchronous: true
                    source: Quickshell.iconPath(row.modelData.icon, "application-x-executable"); opacity: row.chosen ? 1 : 0.72 }
                T { x: 84; anchors.verticalCenter: parent.verticalCenter; role: row.chosen ? "bodyBright" : "body"
                    text: row.modelData.name; width: 204; elide: Text.ElideRight }
                T { x: 298; anchors.verticalCenter: parent.verticalCenter; role: "caption"; color: Theme.textBright      // the dim grey of captions is lost on lit stone
                    text: row.modelData.genericName || row.modelData.comment || ""; width: list.width - 298 - 46; elide: Text.ElideRight
                    opacity: row.chosen ? 0.95 : 0.74 }
                MouseArea { anchors.fill: parent; hoverEnabled: true
                    onPositionChanged: { se.glide = true; list.currentIndex = row.index }
                    onClicked: { list.currentIndex = row.index; se.launch() } }
            }
        }
    }
}
