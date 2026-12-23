// Keys tab: the Hyprland cheat sheet from ~/.config/waybar/keybinds.txt (still
// the one hand-edited source; reloads when the file changes). Lines are
// "KEYS<2+ spaces>description"; <b>Title</b> starts a section; indented lines
// continue the previous description. Type to filter.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: tab
    spacing: 12

    property bool active: false
    property real maxListHeight: 640
    signal closeRequested()
    signal cycle(int dir)

    onActiveChanged: if (active) { filter.text = ""; filter.forceActiveFocus() }

    FileView {
        id: sheet
        path: Quickshell.env("HOME") + "/.config/waybar/keybinds.txt"
        watchChanges: true
        onFileChanged: reload()
    }

    readonly property var sections: {
        const out = []
        let cur = null
        for (const line of sheet.text().split("\n")) {
            if (!line.trim()) continue
            const h = /^<b>(.*)<\/b>/.exec(line)
            if (h) { cur = { title: h[1], rows: [] }; out.push(cur); continue }
            if (!cur) continue
            if (/^\s/.test(line) && cur.rows.length) {
                cur.rows[cur.rows.length - 1].desc += "\n" + line.trim()
                continue
            }
            const parts = line.trim().split(/\s{2,}/)
            // last column is the description; anything before it is keys
            // (e.g. "SUPER E  then key    Launch: ...")
            cur.rows.push({ keys: parts.slice(0, Math.max(1, parts.length - 1)).join(" "),
                            desc: parts.length > 1 ? parts[parts.length - 1] : "" })
        }
        return out
    }
    readonly property string q: filter.text.trim().toLowerCase()
    onQChanged: flick.contentY = 0
    readonly property var shown: sections
        .map(s => ({ title: s.title, rows: s.rows.filter(r => !q || (r.keys + " " + r.desc + " " + s.title).toLowerCase().includes(q)) }))
        .filter(s => s.rows.length)

    // filter box, framed in the knotwork ring the active workspace wears on
    // waybar (41x40 art at native pixels = 32 px tall). Only the plain middle
    // column/row stretches; the ornate corners stay whole.
    Item {
        Layout.fillWidth: true
        implicitHeight: Theme.sp(32)
        // a trough cut in the stone inside a slim forged rim; it catches the tab crystal's light like the slab does
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 3; color: Qt.rgba(0.02, 0.025, 0.045, 0.62) }
        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; margins: 3 } height: 2; radius: 1; color: Qt.rgba(0, 0, 0, 0.45) }     // the cut's shadowed upper edge
        CaughtLight { anchors.fill: parent; anchors.margins: 2; gain: 0.30; power: 1.4 }
        MetalRim { anchors.fill: parent; metal: Theme.metal; r: 4; inset: 2; rimW: 1.1; ornate: false; opacity: filter.activeFocus ? 1 : 0.75
            Behavior on opacity { NumberAnimation { duration: 150 } } }
        RowLayout {
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
            spacing: 8
            Text { text: "\uf002"; color: Theme.gold; font { family: Theme.font; pixelSize: Theme.iconS } }
            TextInput {
                id: filter
                Layout.fillWidth: true
                color: Theme.textBright
                clip: true
                font { family: Theme.font; pixelSize: Theme.body }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: filter.text === ""
                    text: "filter binds…"
                    color: Theme.textDim
                    font: filter.font
                }
                Keys.onEscapePressed: e => { if (text) text = ""; else tab.closeRequested() }
                Keys.onTabPressed: tab.cycle(1)
                Keys.onBacktabPressed: tab.cycle(-1)
            }
            T {
                role: "caption"
                text: tab.shown.reduce((n, s) => n + s.rows.length, 0) + " binds"
            }
        }
    }

    // the bind list scrolls past maxListHeight (set by the shell from the
    // screen height) so the panel never runs off screen; the filter stays put
    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(list.implicitHeight, tab.maxListHeight)
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        onVisibleChanged: contentY = 0

        ColumnLayout {
            id: list
            width: flick.width
            spacing: 12
            Repeater {
                model: tab.shown
                ColumnLayout {
                    id: sec
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 3

                    SectionLabel {
                        text: sec.modelData.title.toUpperCase()
                        color: Theme.gold
                        Layout.bottomMargin: 2
                    }
                    Repeater {
                        model: sec.modelData.rows
                        RowLayout {
                            id: row
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 12

                            // keycaps; lowercase words, "/" and (notes) stay plain text
                            Flow {
                                Layout.preferredWidth: Theme.sp(160)
                                Layout.alignment: Qt.AlignTop
                                spacing: 4
                                Repeater {
                                    model: row.modelData.keys.split(" ").filter(t => t)
                                    Item {
                                        id: tok
                                        required property string modelData
                                        readonly property bool cap: !/^[a-z(\/]/.test(modelData)
                                        implicitWidth: cap ? capText.implicitWidth + 12 : plain.implicitWidth
                                        implicitHeight: Theme.sp(20)
                                        Rectangle {
                                            visible: tok.cap
                                            anchors.fill: parent
                                            radius: 4
                                            color: Theme.surface
                                            border.color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.45)
                                            border.width: 1
                                            // keycap lip
                                            Rectangle {
                                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                                                height: 2
                                                radius: 1
                                                color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18)
                                            }
                                        }
                                        T {
                                            role: "caption"
                                            id: capText
                                            visible: tok.cap
                                            anchors.centerIn: parent
                                            anchors.verticalCenterOffset: -1
                                            text: tok.modelData
                                            color: Theme.title
                                            font.bold: true
                                        }
                                        T {
                                            role: "caption"
                                            id: plain
                                            visible: !tok.cap
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: tok.modelData
                                        }
                                    }
                                }
                            }
                            T {
                                role: "body"
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                Layout.topMargin: 2
                                text: row.modelData.desc
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
        }
    }
    Rectangle {                     // fade when there's more below
        Layout.fillWidth: true
        Layout.topMargin: -36
        implicitHeight: Theme.sp(24)
        visible: flick.contentHeight > flick.height && !flick.atYEnd
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Theme.bg }
        }
    }

    T {
        role: "body"
        visible: tab.shown.length === 0
        text: tab.sections.length ? "◇ nothing matches" : "◇ keybinds.txt not found"
        color: Theme.textDim
    }
}
