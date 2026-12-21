// Round transport button for MediaCard; `big` = the accent play/pause.
import QtQuick

Rectangle {
    id: b
    property string glyph
    property bool big: false
    property bool enabledBtn: true
    signal clicked()
    implicitWidth: big ? 40 : 30
    implicitHeight: implicitWidth
    radius: width / 2
    opacity: enabledBtn ? 1 : 0.35
    color: big ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, bh.hovered ? 0.28 : 0.18)
               : (bh.hovered ? Theme.hover : "transparent")
    border.color: big ? Theme.accent : "transparent"
    border.width: 1
    Behavior on color { ColorAnimation { duration: 120 } }
    HoverHandler { id: bh; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: if (b.enabledBtn) b.clicked() }
    scale: tapScale.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    TapHandler { id: tapScale }
    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: b.glyph === "\uf04b" ? 1 : 0
        text: b.glyph
        color: b.big ? Theme.accentText : Theme.title
        font { family: Theme.font; pixelSize: b.big ? Theme.iconM : Theme.iconS }
    }
}
