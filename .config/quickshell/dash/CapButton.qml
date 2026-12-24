// Big capture action button (Screenshot / Record). `live` = recording:
// garnet, with the elapsed time. Reports hover so the tab can show a hint.
import QtQuick
import QtQuick.Layouts

Plate {
    id: b
    property string glyph
    property string label
    property string sub: ""
    property bool live: false
    signal clicked()

    implicitHeight: Theme.sp(64)
    big: true; seal: false                                  // the icon's crystal kindles on hover and is the light
    srcX: row.x + glyphText.x + glyphText.width / 2; srcY: height / 2
    dark: live
    wash: live ? Qt.rgba(Theme.critical.r, Theme.critical.g, Theme.critical.b, 0.28) : "transparent"      // recording: a madder wash
    scale: tap.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    TapHandler { id: tap; onTapped: b.clicked() }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 12
        Crystal {
            id: glyphText
            Layout.preferredWidth: 36; Layout.preferredHeight: 36
            d: 36; glyph: b.glyph; seed: 4
            glow: b.live ? 0.25 : b.src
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
