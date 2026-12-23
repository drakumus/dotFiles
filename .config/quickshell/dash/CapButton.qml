// Big capture action button (Screenshot / Record). `live` = recording:
// garnet, with the elapsed time. Reports hover so the tab can show a hint.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: b
    property string glyph
    property string label
    property string sub: ""
    property bool live: false
    readonly property bool hovered: hov.hovered
    readonly property color tint: live ? Theme.critical : Theme.accent
    signal clicked()

    implicitHeight: Theme.sp(64)
    color: "transparent"
    property real t: hov.hovered ? 1 : 0          // hover: the icon's crystal kindles and lights the face
    Behavior on t { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    WoodFace { anchors.fill: parent; size: "big" }
    RimLight { anchors.fill: parent; inset: 4.5; r: 4; glow: b.live ? 0 : b.t; srcX: row.x + glyphText.x + glyphText.width / 2; srcY: height / 2 }
    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 3; visible: b.live; color: Qt.rgba(Theme.critical.r, Theme.critical.g, Theme.critical.b, 0.28) }   // recording: madder wash
    MetalRim { anchors.fill: parent; metal: Theme.metal; r: 5; inset: 2.5; rimW: 1.5; ornate: false }
    scale: tap.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: b.clicked() }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 12
        Crystal {
            id: glyphText
            Layout.preferredWidth: 36; Layout.preferredHeight: 36
            d: 36; glyph: b.glyph; seed: 4
            glow: b.live ? 0.25 : b.t
            SequentialAnimation on opacity {      // pulsing while recording
                running: b.live
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutSine }
                onRunningChanged: if (!running) glyphText.opacity = 1
            }
        }
        ColumnLayout {
            spacing: 0
            T {
                role: "title2"
                text: b.label
            }
            T {
                role: "caption"
                visible: b.sub !== ""
                text: b.sub
                color: b.live ? Theme.criticalText : Theme.textDim
            }
        }
    }
}
