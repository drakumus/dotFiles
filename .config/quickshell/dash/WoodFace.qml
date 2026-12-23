// Button face of the crafted theme: ebonised oak inside the rim; `painted` = worn cobalt paint (selected / hover).
import QtQuick

Item {
    id: wd
    property bool painted: false
    property string size: "big"        // big | chip (which texture)
    property real lit: 1
    Image { anchors.fill: parent; anchors.margins: 2; source: "panel/wood-" + wd.size + ".png"; fillMode: Image.Stretch; smooth: true }
    Image { anchors.fill: parent; anchors.margins: 2; source: "panel/wood-" + wd.size + "-painted.png"; fillMode: Image.Stretch; smooth: true
            opacity: wd.painted ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 } height: 1.5; color: Qt.rgba(1, 0.92, 0.8, 0.16) }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 } height: 2; color: Qt.rgba(0, 0, 0, 0.45) }
    Rectangle { anchors.fill: parent; anchors.margins: 2; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 0.95, 0.85, 0.05) } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.25) } } }
    Rectangle { anchors.fill: parent; anchors.margins: 2; color: Qt.rgba(0, 0, 0, 0.25 * (1 - wd.lit)) }
    // The wood catches the open tab crystal's light, continuous with the stone round it: the same falloff as the
    // slab's shader, measured from the crystal across this face, arriving as the light spreads.
    Canvas {
        id: caught
        anchors.fill: parent; anchors.margins: 2
        readonly property real spread: Theme.lightSpread
        readonly property real srcX: Theme.lightX
        onSpreadChanged: requestPaint(); onSrcXChanged: requestPaint(); onWidthChanged: requestPaint(); onVisibleChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset()
            const p = mapFromItem(null, Theme.lightX, Theme.lightY), reach = 70 + 560 * spread
            const far = Math.hypot(Math.max(Math.abs(p.x), Math.abs(p.x - width)), Math.max(Math.abs(p.y), Math.abs(p.y - height))) + 1
            const g = c.createRadialGradient(p.x, p.y, 0, p.x, p.y, far)
            for (let k = 0; k <= 10; k++) { const d = far * k / 10, fall = 1 / (1 + (d / reach) ** 2)
                g.addColorStop(k / 10, "rgba(120,180,255," + (0.36 * fall * fall).toFixed(3) + ")") }      // squared: the wood is duller than the stone, so it drops off sooner
            c.fillStyle = g; c.fillRect(0, 0, width, height)
        }
    }
}
