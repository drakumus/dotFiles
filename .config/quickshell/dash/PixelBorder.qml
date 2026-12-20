// Nine-slice pixel art drawn at a fixed art-pixel size (Theme.pixel logical px
// per art pixel = one physical pixel), nearest-neighbour, so pack art stays
// crisp instead of being blown up. Size this item in logical px as usual.
import QtQuick

Item {
    id: p
    property alias source: img.source
    property int sliceLeft: 0
    property int sliceRight: 0
    property int sliceTop: 0
    property int sliceBottom: 0
    property int tileMode: BorderImage.Stretch
    readonly property real k: Theme.pixel

    Item {
        width: Math.round(p.width / p.k)
        height: Math.round(p.height / p.k)
        transform: Scale { xScale: p.k; yScale: p.k }
        BorderImage {
            id: img
            anchors.fill: parent
            border { left: p.sliceLeft; right: p.sliceRight; top: p.sliceTop; bottom: p.sliceBottom }
            horizontalTileMode: p.tileMode
            verticalTileMode: p.tileMode
            smooth: false
        }
    }
}
