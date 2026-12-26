// The rim's images laid out as one picture: the rail and corners, the clasp on the left rail, the rune strap on the
// right; by day also the setting in the bottom rail, whose garnet is laid over it lit (Slab.qml), that the arriving bolt strikes (Spear.qml). RimSteel stacks two of these, the steel's tone and (suffix "-n") its surface data.
import QtQuick

Item {
    id: st
    property string dir: ""
    property string suffix: ""
    property string base: "rim"          // "rim": the panel's, with its clasp and rune strap; "rim-search": the search slab's
    // the tone has a gold twin (in day/); the surface data is the same metal shape either way
    function art(n) { return st.dir + (suffix === "" && Theme.day ? "day/" : "") + n + st.suffix + ".png" }
    readonly property bool extras: base === "rim"
    Image { anchors.fill: parent; source: art(st.base); smooth: true; mipmap: true }
    Image { visible: st.extras; x: 9.5; y: Math.round(st.height / 2) - 34; width: 28; height: 68; source: art("rim-clasp"); smooth: true; mipmap: true }
    Image { visible: st.extras && Theme.day; x: st.width / 2 - 36; y: st.height - 44.5; width: 72; height: 56; source: visible ? st.dir + "day/seat-v5" + st.suffix + ".png" : ""; smooth: true; mipmap: true }
    Image { visible: st.extras; x: st.width - 25.5; y: Math.round(st.height * 0.42) - 14; width: 18; height: 28; source: art("rim-rune"); smooth: true; mipmap: true }
}
