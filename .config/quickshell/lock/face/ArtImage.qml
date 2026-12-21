// Pack art at a whole number of physical pixels per art pixel, nearest
// neighbour, so it stays crisp. k = logical px per art px.
import QtQuick

Image {
    property real k: 1
    smooth: false
    mipmap: false
    width: sourceSize.width * k
    height: sourceSize.height * k
}
