// The rim's images laid out as one picture: the rail and corners, the clasp on the left rail, the rune strap on the
// right. RimSteel stacks two of these, the steel's tone and (suffix "-n") its surface data.
import QtQuick

Item {
    id: st
    property string dir: ""
    property string suffix: ""
    Image { anchors.fill: parent; source: st.dir + "rim" + st.suffix + ".png"; smooth: true; mipmap: true }
    Image { x: 9.5; y: Math.round(st.height / 2) - 34; width: 28; height: 68; source: st.dir + "rim-clasp" + st.suffix + ".png"; smooth: true; mipmap: true }
    Image { x: st.width - 25.5; y: Math.round(st.height * 0.42) - 14; width: 18; height: 28; source: st.dir + "rim-rune" + st.suffix + ".png"; smooth: true; mipmap: true }
}
