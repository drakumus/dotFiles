// Clickable glyph that brightens on hover.
import QtQuick

Text {
    id: arrow
    signal clicked()
    color: navHov.hovered ? Theme.goldSoft : Theme.dim
    font { family: Theme.font; pixelSize: 14 }
    HoverHandler { id: navHov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: arrow.clicked() }
}
