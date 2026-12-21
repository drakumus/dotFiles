// Clickable glyph that brightens on hover.
import QtQuick

Text {
    id: arrow
    signal clicked()
    color: navHov.hovered ? Theme.title : Theme.textDim
    font { family: Theme.font; pixelSize: Theme.iconS }
    HoverHandler { id: navHov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: arrow.clicked() }
}
