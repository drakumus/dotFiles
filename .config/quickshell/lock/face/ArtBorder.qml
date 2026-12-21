// Nine-slice pack art drawn at k logical px per art px (nearest neighbour).
// Only the middle row/column stretches; ornate corners stay whole.
import QtQuick

Item {
    id: p
    property alias source: img.source
    property int sliceLeft: 0
    property int sliceRight: 0
    property int sliceTop: 0
    property int sliceBottom: 0
    property real k: 1

    Item {
        width: Math.round(p.width / p.k)
        height: Math.round(p.height / p.k)
        transform: Scale { xScale: p.k; yScale: p.k }
        BorderImage {
            id: img
            anchors.fill: parent
            border { left: p.sliceLeft; right: p.sliceRight; top: p.sliceTop; bottom: p.sliceBottom }
            horizontalTileMode: BorderImage.Stretch
            verticalTileMode: BorderImage.Stretch
            smooth: false
        }
    }
}
