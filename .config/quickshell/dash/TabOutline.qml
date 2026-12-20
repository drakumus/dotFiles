// One continuous gold outline for "bar group + panel": it runs along the bar's
// bottom edge, rises around the active waybar group (the tab), and wraps the
// panel body below, with concave fillets where the tab meets the top rail.
// When the tab touches either edge of the panel it merges into that side.
import QtQuick
import QtQuick.Shapes

Shape {
    id: o
    property real railY: 41          // y of the top rail (the bar's bottom edge)
    property real tabTop: 1
    property real tabL: 100
    property real tabR: 200
    property color color: Theme.gold
    property real lineWidth: 2

    preferredRendererType: Shape.CurveRenderer

    readonly property string d: {
        const L = 1, R = width - 1, T = railY, B = height - 1, top = tabTop
        const r = 14, r0 = 8, j = 8, rt = 9
        let s = `M ${L} ${B - r}`
        if (tabL <= L + r0 + j) {
            // tab at the panel's left edge: its side runs straight down
            s += ` L ${L} ${top + rt} A ${rt} ${rt} 0 0 1 ${L + rt} ${top}`
        } else {
            s += ` L ${L} ${T + r0} A ${r0} ${r0} 0 0 1 ${L + r0} ${T}`
            s += ` L ${tabL - j} ${T} A ${j} ${j} 0 0 0 ${tabL} ${T - j}`
            s += ` L ${tabL} ${top + rt} A ${rt} ${rt} 0 0 1 ${tabL + rt} ${top}`
        }
        if (tabR >= R - r0 - j) {
            s += ` L ${R - rt} ${top} A ${rt} ${rt} 0 0 1 ${R} ${top + rt}`
        } else {
            s += ` L ${tabR - rt} ${top} A ${rt} ${rt} 0 0 1 ${tabR} ${top + rt}`
            s += ` L ${tabR} ${T - j} A ${j} ${j} 0 0 0 ${tabR + j} ${T}`
            s += ` L ${R - r0} ${T} A ${r0} ${r0} 0 0 1 ${R} ${T + r0}`
        }
        s += ` L ${R} ${B - r} A ${r} ${r} 0 0 1 ${R - r} ${B} L ${L + r} ${B} A ${r} ${r} 0 0 1 ${L} ${B - r} Z`
        return s
    }

    ShapePath {
        strokeColor: o.color
        strokeWidth: o.lineWidth
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: o.d }
    }
}
