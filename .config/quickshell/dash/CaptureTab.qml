// Capture tab: screenshot / record (area + options, hover shows the hotkey)
// and the clipboard history (cliphist), searchable, with image previews.
// The capture work itself is capture.sh; recording state is shared with the
// waybar camera icon through Capture.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: tab
    spacing: 12

    property bool active: false
    signal closeRequested()
    signal cycle(int dir)

    onActiveChanged: if (active) { search.text = ""; Capture.refreshClips() }
    function focusSearch() { search.forceActiveFocus() }

    // what the hint line shows: [name, [[keys...], note], ...]
    property var hint: null
    readonly property var shotHint: ["screenshot", [[["SUPER", "CTRL", "4"], "region"], [["SUPER", "CTRL", "3"], "screen"]]]
    readonly property var recHint: [Capture.recording ? "stop recording" : "record", [[["SUPER", "CTRL", "R"], "start / stop"]]]
    readonly property var annoHint: ["annotate in satty", [[["SUPER", "CTRL", "SHIFT", "4"], "region"]]]

    // panel closes, then the picker/grab runs so the dash isn't in the shot
    function doShot() { tab.closeRequested(); Capture.shot(0.35) }
    function doRec() {
        if (Capture.recording) { Capture.stop(); return }
        tab.closeRequested(); Capture.record(0.35)
    }

    // ---- capture --------------------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        SectionLabel { text: "CAPTURE" }
        Item { Layout.fillWidth: true }
        T {
            role: "body"
            visible: Capture.recording
            text: "\uf111  recording " + Capture.elapsedText
            color: Theme.critical
            font.bold: true
        }
    }

    ChoiceChips {
        Layout.fillWidth: true
        model: [["region", "\uf125  region"], ["window", "\uf2d0  window"], ["screen", "\uf108  screen"]]
        current: Capture.area
        onPicked: v => Capture.area = v
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        CapButton {
            Layout.fillWidth: true
            glyph: "\uf030"
            label: "Screenshot"
            sub: Capture.annotate ? "→ satty" : "→ clipboard + file"
            onHoveredChanged: tab.hint = hovered ? (Capture.annotate ? tab.annoHint : tab.shotHint) : null
            onClicked: tab.doShot()
        }
        CapButton {
            Layout.fillWidth: true
            live: Capture.recording
            glyph: Capture.recording ? "\uf04d" : "\uf03d"
            label: Capture.recording ? "Stop" : "Record"
            sub: Capture.recording ? Capture.elapsedText
                 : ({ none: "no audio", desktop: "+ desktop audio", mic: "+ microphone" })[Capture.audio]
            onHoveredChanged: tab.hint = hovered ? tab.recHint : null
            onClicked: tab.doRec()
        }
    }

    // options: annotate (screenshots) · audio (recordings)
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Pill {
            implicitHeight: Theme.sp(26)
            on: Capture.annotate
            text: "\uf040  annotate"
            onClicked: Capture.annotate = !Capture.annotate
            HoverHandler { onHoveredChanged: tab.hint = hovered ? tab.annoHint : null }
        }
        Item { Layout.fillWidth: true }
        T {
            role: "title3"
            text: "AUDIO"
        }
        ChoiceChips {
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.sp(250)
            Layout.maximumWidth: Theme.sp(250)
            enabled: !Capture.recording
            opacity: enabled ? 1 : 0.5
            model: [["none", "off"], ["desktop", "\uf028  desktop"], ["mic", "\uf130  mic"]]
            current: Capture.audio
            onPicked: v => Capture.audio = v
        }
    }

    // hint line: hovered action + its hotkeys, else where things go
    Item {
        Layout.fillWidth: true
        implicitHeight: Theme.sp(22)
        RowLayout {
            visible: tab.hint !== null
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            T {
                role: "title2"
                text: tab.hint ? tab.hint[0] : ""
                Layout.rightMargin: 6
            }
            Repeater {
                model: tab.hint ? tab.hint[1] : []
                RowLayout {
                    id: combo
                    required property var modelData
                    required property int index
                    spacing: 3
                    T {
                        role: "body"
                        visible: combo.index > 0
                        text: "·"
                        color: Theme.textDim
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                    }
                    Repeater {
                        model: combo.modelData[0]
                        Keycap { required property string modelData; text: modelData }
                    }
                    T {
                        role: "body"
                        text: combo.modelData[1]
                        color: Theme.textDim
                        Layout.leftMargin: 3
                    }
                }
            }
        }
        T {
            role: "caption"
            visible: tab.hint === null
            anchors.verticalCenter: parent.verticalCenter
            text: "screenshots → ~/Pictures/Screenshots · recordings → ~/Videos/Recordings"
            elide: Text.ElideRight
            width: parent.width
        }
    }

    Divider {}

    // ---- clipboard ------------------------------------------------------
    readonly property string q: search.text.trim().toLowerCase()
    readonly property var shownClips: Capture.clips.filter(c => !q || (c.text ?? ("image " + c.info)).toLowerCase().includes(q))

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        SectionLabel { text: "CLIPBOARD" }
        T {
            role: "caption"
            text: Capture.clips.length
            visible: Capture.clips.length > 0
        }
        Item { Layout.fillWidth: true }
        Rectangle {
            id: wipeBtn
            readonly property bool enabled: Capture.clips.length > 0
            implicitHeight: Theme.sp(24)
            implicitWidth: wipeTxt.implicitWidth + 24
            radius: 12
            color: enabled && wipeHov.hovered ? Theme.hover : Theme.surface
            opacity: enabled ? 1 : 0.4
            Behavior on opacity { NumberAnimation { duration: 150 } }
            HoverHandler { id: wipeHov; cursorShape: wipeBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
            T {
                role: "body"
                id: wipeTxt
                anchors.centerIn: parent
                text: "\uf1f8  clear all"
                color: wipeBtn.enabled && wipeHov.hovered ? Theme.title : Theme.textDim
            }
            TapHandler { onTapped: if (wipeBtn.enabled) Capture.wipeClips() }
        }
    }

    // search box in the same knotwork ring as the Keys filter
    Item {
        Layout.fillWidth: true
        implicitHeight: Theme.sp(32)
        // a trough cut in the stone inside a slim forged rim; it catches the tab crystal's light like the slab does
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 3; color: Qt.rgba(0.02, 0.025, 0.045, 0.62) }
        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; margins: 3 } height: 2; radius: 1; color: Qt.rgba(0, 0, 0, 0.45) }     // the cut's shadowed upper edge
        CaughtLight { anchors.fill: parent; anchors.margins: 2; gain: 0.30; power: 1.4 }
        MetalRim { anchors.fill: parent; metal: Theme.metal; r: 4; inset: 2; rimW: 1.1; ornate: false; opacity: search.activeFocus ? 1 : 0.75
            Behavior on opacity { NumberAnimation { duration: 150 } } }
        RowLayout {
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
            spacing: 8
            Text { text: "\uf002"; color: Theme.gold; font { family: Theme.font; pixelSize: Theme.iconS } }
            TextInput {
                id: search
                Layout.fillWidth: true
                color: Theme.textBright
                clip: true
                font { family: Theme.font; pixelSize: Theme.body }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text === ""
                    text: "search clipboard…"
                    color: Theme.textDim
                    font: search.font
                }
                Keys.onEscapePressed: e => { if (text) text = ""; else tab.closeRequested() }
                Keys.onTabPressed: tab.cycle(1)
                Keys.onBacktabPressed: tab.cycle(-1)
                // Enter copies the top match
                Keys.onReturnPressed: if (tab.shownClips.length) { Capture.copyClip(tab.shownClips[0].id); tab.closeRequested() }
            }
            T {
                role: "caption"
                text: tab.shownClips.length + (tab.q ? " found" : " items")
            }
        }
    }

    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(list.implicitHeight, 380)
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: tab.shownClips.length > 0
        Connections { target: tab; function onQChanged() { flick.contentY = 0 } }

        ColumnLayout {
            id: list
            width: flick.width
            spacing: 4
            Repeater {
                model: tab.shownClips
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool isImage: modelData.image !== undefined
                    Layout.fillWidth: true
                    implicitHeight: isImage ? 72 : Math.max(34, body.implicitHeight + 14)
                    radius: 8
                    color: rowHov.hovered ? Theme.hover : Theme.surface
                    border.color: rowHov.hovered ? Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.45) : "transparent"
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 100 } }
                    HoverHandler { id: rowHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { Capture.copyClip(row.modelData.id); tab.closeRequested() }
                    }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 6; topMargin: 6; bottomMargin: 6 }
                        spacing: 10
                        Image {
                            visible: row.isImage
                            Layout.preferredWidth: Theme.sp(96)
                            Layout.fillHeight: true
                            source: row.isImage ? "file://" + row.modelData.image : ""
                            fillMode: Image.PreserveAspectFit
                            horizontalAlignment: Image.AlignLeft
                            asynchronous: true
                            sourceSize.height: 120
                        }
                        T {
                            role: "body"
                            id: body
                            Layout.fillWidth: true
                            text: row.isImage ? "\uf03e  image · " + row.modelData.info : row.modelData.text
                            color: row.isImage ? Theme.textDim : Theme.textMain
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        // delete (only while hovered)
                        Rectangle {
                            implicitWidth: Theme.sp(24); implicitHeight: Theme.sp(24)
                            radius: 12
                            opacity: rowHov.hovered ? 1 : 0
                            color: delHov.hovered ? Qt.rgba(Theme.critical.r, Theme.critical.g, Theme.critical.b, 0.25) : "transparent"
                            HoverHandler { id: delHov }
                            Text {
                                anchors.centerIn: parent
                                text: "\uf00d"
                                color: delHov.hovered ? Theme.critical : Theme.textDim
                                font { family: Theme.font; pixelSize: Theme.iconS }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: Capture.deleteClip(row.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
    Rectangle {                     // fade when there's more below
        Layout.fillWidth: true
        Layout.topMargin: -28
        implicitHeight: Theme.sp(24)
        visible: flick.visible && flick.contentHeight > flick.height && !flick.atYEnd
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Theme.bg }
        }
    }
    T {
        role: "body"
        visible: tab.shownClips.length === 0
        text: Capture.clipsLoading ? "◇ loading…" : tab.q ? "◇ no matches" : "◇ clipboard history is empty"
        color: Theme.textDim
        Layout.leftMargin: 6
    }
}
