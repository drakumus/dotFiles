// Text with a type role from Theme.roles: display, title1, accentTitle1,
// title2, title3, label, body, bodyBright, bodyAccent, caption.
// Override color / font.bold only with Theme tokens (e.g. Theme.textDim).
import QtQuick

Text {
    property string role: "body"
    readonly property var style: Theme.roles[role] ?? Theme.roles.body
    color: style.color
    font.family: Theme.font
    font.pixelSize: style.size
    font.bold: style.bold
    font.weight: style.bold ? Font.Bold : Font.Medium     // printed: matte ink, a touch heavy
    opacity: 0.92
    font.letterSpacing: style.spacing
    font.capitalization: style.caps ? Font.AllUppercase : Font.MixedCase
}
