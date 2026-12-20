// Four rising bars for Wi-Fi strength (0..100).
import QtQuick

Row {
    id: bars
    property int strength: 0
    property bool lit: false
    readonly property int level: strength >= 75 ? 4 : strength >= 55 ? 3 : strength >= 35 ? 2 : strength > 0 ? 1 : 0
    spacing: 2
    Repeater {
        model: 4
        Rectangle {
            required property int index
            anchors.bottom: parent.bottom
            width: 3
            height: 4 + index * 3
            radius: 1
            color: index < bars.level ? (bars.lit ? Theme.gold : Theme.goldSoft) : Qt.rgba(1, 1, 1, 0.15)
            opacity: index < bars.level && !bars.lit ? 0.7 : 1
        }
    }
    height: 13
}
