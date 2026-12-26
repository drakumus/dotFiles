// The fade at the bottom of a scrolling list while there is more below. Put it right after the list in a
// layout, pulled up over the list's foot with a negative Layout.topMargin. By night it is paint in the stone's colour over the list;
// by day, when light from the bottom rail falls on the stone there, the list itself fades instead (shaders/scrollfade.frag).
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: sf
    readonly property bool more: of.visible && of.contentHeight > of.height && !of.atYEnd
    Component { id: thin; ShaderEffect { property real foot: Math.min(0.5, 30 / Math.max(1, sf.of.height)); fragmentShader: "shaders/scrollfade-v1.frag.qsb" } }
    Component.onCompleted: of.layer.effect = thin
    Binding { target: sf.of.layer; property: "enabled"; value: Theme.day && sf.more }
    required property Flickable of
    Layout.fillWidth: true
    implicitHeight: Theme.sp(24)
    visible: !Theme.day && more
    gradient: Gradient {
        GradientStop { position: 0; color: "transparent" }
        GradientStop { position: 1; color: Theme.bg }
    }
}
