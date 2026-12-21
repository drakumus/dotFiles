// Small analog clock: gold ring + hour ticks, light-gold hour/minute hands,
// a thin accent second hand. Driven by `now` (a Date), so it ticks with
// whatever updates that.
import QtQuick

Item {
    id: c
    property date now: new Date()
    implicitWidth: 96; implicitHeight: 96
    readonly property real r: Math.min(width, height) / 2
    readonly property real sec: now.getSeconds()
    readonly property real min: now.getMinutes() + sec / 60
    readonly property real hr: (now.getHours() % 12) + min / 60

    // face + ring
    Rectangle {
        anchors.centerIn: parent
        width: c.r * 2; height: width; radius: width / 2
        color: Qt.rgba(1, 1, 1, 0.03)
        border.color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.45)
        border.width: 1.5
    }
    // hour ticks (quarters longer and brighter)
    Repeater {
        model: 12
        Item {
            required property int index
            anchors.fill: parent
            rotation: index * 30
            Rectangle {
                readonly property bool quarter: parent.index % 3 === 0
                x: c.width / 2 - width / 2
                y: c.height / 2 - c.r + 5
                width: quarter ? 2.5 : 1.5
                height: quarter ? c.r * 0.2 : c.r * 0.1
                radius: width / 2
                color: quarter ? Theme.gold : Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.55)
            }
        }
    }

    component Hand: Item {
        property real angle: 0
        property real length: 0.5
        property real thick: 3
        property color tint: Theme.title
        anchors.fill: parent
        rotation: angle
        Rectangle {
            x: c.width / 2 - width / 2
            y: c.height / 2 - height + parent.thick       // small tail past the centre
            width: parent.thick
            height: c.r * parent.length + parent.thick
            radius: width / 2
            color: parent.tint
            antialiasing: true
        }
    }
    Hand { angle: c.hr * 30;  length: 0.5;  thick: 4 }
    Hand { angle: c.min * 6;  length: 0.74; thick: 3 }
    Hand { angle: c.sec * 6;  length: 0.82; thick: 1.5; tint: Theme.accent }

    // hub
    Rectangle {
        anchors.centerIn: parent
        width: 7; height: 7; radius: 3.5
        color: Theme.gold
        border.color: Theme.bg; border.width: 1.5
    }
}
