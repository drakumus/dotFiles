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
        Text {
            visible: Capture.recording
            text: "\uf111  recording " + Capture.elapsedText
            color: Theme.critical
            font { family: Theme.font; pixelSize: 11; bold: true }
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
            implicitHeight: 26
            on: Capture.annotate
            text: "\uf040  annotate"
            onClicked: Capture.annotate = !Capture.annotate
            HoverHandler { onHoveredChanged: tab.hint = hovered ? tab.annoHint : null }
        }
        Item { Layout.fillWidth: true }
        Text {
            text: "AUDIO"
            color: Theme.dim
            font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 1.5 }
        }
        ChoiceChips {
            Layout.fillWidth: false
            Layout.preferredWidth: 270
            Layout.maximumWidth: 270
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
        implicitHeight: 22
        RowLayout {
            visible: tab.hint !== null
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Text {
                text: tab.hint ? tab.hint[0] : ""
                color: Theme.goldSoft
                font { family: Theme.font; pixelSize: 12; bold: true }
                Layout.rightMargin: 6
            }
            Repeater {
                model: tab.hint ? tab.hint[1] : []
                RowLayout {
                    id: combo
                    required property var modelData
                    required property int index
                    spacing: 3
                    Text {
                        visible: combo.index > 0
                        text: "·"
                        color: Theme.dim
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                    }
                    Repeater {
                        model: combo.modelData[0]
                        Keycap { required property string modelData; text: modelData }
                    }
                    Text {
                        text: combo.modelData[1]
                        color: Theme.dim
                        font { family: Theme.font; pixelSize: 11 }
                        Layout.leftMargin: 3
                    }
                }
            }
        }
        Text {
            visible: tab.hint === null
            anchors.verticalCenter: parent.verticalCenter
            text: "screenshots → ~/Pictures/Screenshots · recordings → ~/Videos/Recordings"
            color: Theme.dim
            elide: Text.ElideRight
            width: parent.width
            font { family: Theme.font; pixelSize: 10 }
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
        Text {
            text: Capture.clips.length
            visible: Capture.clips.length > 0
            color: Theme.dim
            font { family: Theme.font; pixelSize: 10 }
        }
        Item { Layout.fillWidth: true }
        Rectangle {
            id: wipeBtn
            readonly property bool enabled: Capture.clips.length > 0
            implicitHeight: 24
            implicitWidth: wipeTxt.implicitWidth + 24
            radius: 12
            color: enabled && wipeHov.hovered ? Theme.hover : Theme.surface
            opacity: enabled ? 1 : 0.4
            Behavior on opacity { NumberAnimation { duration: 150 } }
            HoverHandler { id: wipeHov; cursorShape: wipeBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
            Text {
                id: wipeTxt
                anchors.centerIn: parent
                text: "\uf1f8  clear all"
                color: wipeBtn.enabled && wipeHov.hovered ? Theme.goldSoft : Theme.dim
                font { family: Theme.font; pixelSize: 12 }
            }
            TapHandler { onTapped: if (wipeBtn.enabled) Capture.wipeClips() }
        }
    }

    // search box in the same knotwork ring as the Keys filter
    Item {
        Layout.fillWidth: true
        implicitHeight: 32
        PixelBorder {
            anchors.fill: parent
            source: "assets/tab_selected.png"
            sliceLeft: 20; sliceRight: 20; sliceTop: 20; sliceBottom: 19
            opacity: search.activeFocus ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }
        RowLayout {
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
            spacing: 8
            Text { text: "\uf002"; color: Theme.gold; font { family: Theme.font; pixelSize: 12 } }
            TextInput {
                id: search
                Layout.fillWidth: true
                color: Theme.text
                clip: true
                font { family: Theme.font; pixelSize: 13 }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text === ""
                    text: "search clipboard…"
                    color: Theme.dim
                    font: search.font
                }
                Keys.onEscapePressed: e => { if (text) text = ""; else tab.closeRequested() }
                Keys.onTabPressed: tab.cycle(1)
                Keys.onBacktabPressed: tab.cycle(-1)
                // Enter copies the top match
                Keys.onReturnPressed: if (tab.shownClips.length) { Capture.copyClip(tab.shownClips[0].id); tab.closeRequested() }
            }
            Text {
                text: tab.shownClips.length + (tab.q ? " found" : " items")
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10 }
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
                            Layout.preferredWidth: 96
                            Layout.fillHeight: true
                            source: row.isImage ? "file://" + row.modelData.image : ""
                            fillMode: Image.PreserveAspectFit
                            horizontalAlignment: Image.AlignLeft
                            asynchronous: true
                            sourceSize.height: 120
                        }
                        Text {
                            id: body
                            Layout.fillWidth: true
                            text: row.isImage ? "\uf03e  image · " + row.modelData.info : row.modelData.text
                            color: row.isImage ? Theme.dim : Theme.text
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            font { family: Theme.font; pixelSize: 12 }
                        }
                        // delete (only while hovered)
                        Rectangle {
                            implicitWidth: 24; implicitHeight: 24
                            radius: 12
                            opacity: rowHov.hovered ? 1 : 0
                            color: delHov.hovered ? Qt.rgba(Theme.critical.r, Theme.critical.g, Theme.critical.b, 0.25) : "transparent"
                            HoverHandler { id: delHov }
                            Text {
                                anchors.centerIn: parent
                                text: "\uf00d"
                                color: delHov.hovered ? Theme.critical : Theme.dim
                                font { family: Theme.font; pixelSize: 11 }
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
        implicitHeight: 24
        visible: flick.visible && flick.contentHeight > flick.height && !flick.atYEnd
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Theme.bg }
        }
    }
    Text {
        visible: tab.shownClips.length === 0
        text: Capture.clipsLoading ? "◇ loading…" : tab.q ? "◇ no matches" : "◇ clipboard history is empty"
        color: Theme.dim
        font { family: Theme.font; pixelSize: 12 }
        Layout.leftMargin: 6
    }
}
