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

    implicitHeight: 64
    radius: 14
    color: Qt.rgba(tint.r, tint.g, tint.b, live ? 0.22 : (hov.hovered ? 0.2 : 0.1))
    border.color: hov.hovered || live ? tint : Qt.rgba(tint.r, tint.g, tint.b, 0.4)
    border.width: 1
    Behavior on color { ColorAnimation { duration: 120 } }
    scale: tap.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: b.clicked() }

    RowLayout {
        anchors.centerIn: parent
        spacing: 12
        Text {
            id: glyphText
            text: b.glyph
            color: Qt.lighter(b.tint, 1.3)
            font { family: Theme.font; pixelSize: 22 }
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
            Text {
                text: b.label
                color: Theme.text
                font { family: Theme.font; pixelSize: 14; bold: true }
            }
            Text {
                visible: b.sub !== ""
                text: b.sub
                color: b.live ? Qt.lighter(Theme.critical, 1.3) : Theme.dim
                font { family: Theme.font; pixelSize: 10 }
            }
        }
    }
}
