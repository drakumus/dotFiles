// The rim's images laid out as one picture: the rail and corners, the clasp on the left rail, the rune strap on the
// right. RimSteel stacks two of these, the steel's tone and (suffix "-n") its surface data.
import QtQuick

Item {
    id: st
    property string dir: ""
    property string suffix: ""
    property string base: "rim"          // "rim": the panel's, with its clasp and rune strap; "rim-search": the search slab's
    readonly property bool extras: base === "rim"
    Image { anchors.fill: parent; source: st.dir + st.base + st.suffix + ".png"; smooth: true; mipmap: true }
    Image { visible: st.extras; x: 9.5; y: Math.round(st.height / 2) - 34; width: 28; height: 68; source: st.dir + "rim-clasp" + st.suffix + ".png"; smooth: true; mipmap: true }
    Image { visible: st.extras; x: st.width - 25.5; y: Math.round(st.height * 0.42) - 14; width: 18; height: 28; source: st.dir + "rim-rune" + st.suffix + ".png"; smooth: true; mipmap: true }
}
