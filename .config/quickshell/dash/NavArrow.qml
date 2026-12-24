// Clickable glyph that brightens on hover.
import QtQuick

Text {
    id: arrow
    signal clicked()
    color: navHov.hovered ? Theme.title : Theme.textDim
    Behavior on color { HoverFade { on: navHov.hovered } }
    font { family: Theme.font; pixelSize: Theme.iconS }
    HoverHandler { id: navHov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: arrow.clicked() }
}
