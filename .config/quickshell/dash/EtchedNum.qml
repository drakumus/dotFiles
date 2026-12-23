// Etched numerals, one glyph per fixed cell: Metamorphous is proportional, so this keeps a
// number's width constant as its digits change.
import QtQuick

Row {
    id: en
    property string t: ""
    property string fam: ""
    property int px: 28
    property bool active: false
    Repeater { model: en.t.split("")
        Etched { width: Math.round(en.px * (modelData === ":" ? 0.34 : 0.70)); height: Math.round(en.px * 1.25); t: modelData; fam: en.fam; px: en.px; active: en.active } }
}
