// Text etched in metal: glows white; abyssal blue when active. Used for the glyph face (Metamorphous).
import QtQuick

Item {
    id: et
    property string t: ""
    property string fam: ""
    property int px: 28
    property bool active: false
    readonly property color core: active ? "#a9daff" : "#f6f9ff"
    readonly property color halo: active ? "#3f8cff" : "#dfe9ff"
    Repeater { model: 12
        Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: Math.cos(index * Math.PI / 6) * 2.6; anchors.verticalCenterOffset: Math.sin(index * Math.PI / 6) * 2.6
            text: et.t; color: et.halo; opacity: et.active ? 0.12 : 0.07; font { family: et.fam; pixelSize: et.px } } }
    Repeater { model: 8
        Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: Math.cos(index * Math.PI / 4) * 1.3; anchors.verticalCenterOffset: Math.sin(index * Math.PI / 4) * 1.3
            text: et.t; color: et.halo; opacity: et.active ? 0.20 : 0.13; font { family: et.fam; pixelSize: et.px } } }
    Text { anchors.centerIn: parent; text: et.t; color: et.core; style: Text.Outline; styleColor: Qt.rgba(0.02, 0.03, 0.05, 0.55); font { family: et.fam; pixelSize: et.px } }
}
