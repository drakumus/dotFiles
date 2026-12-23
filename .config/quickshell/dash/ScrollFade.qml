// The fade at the bottom of a scrolling list while there is more below. Put it right after the list in a
// layout, pulled up over the list's foot with a negative Layout.topMargin.
import QtQuick
import QtQuick.Layouts

Rectangle {
    required property Flickable of
    Layout.fillWidth: true
    implicitHeight: Theme.sp(24)
    visible: of.visible && of.contentHeight > of.height && !of.atYEnd
    gradient: Gradient {
        GradientStop { position: 0; color: "transparent" }
        GradientStop { position: 1; color: Theme.bg }
    }
}
