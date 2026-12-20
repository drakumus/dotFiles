// Day arc: the sun's progress from sunrise to sunset over a dashed horizon.
// Times are minutes after midnight.
import QtQuick
import QtQuick.Shapes

Item {
    id: a
    property real sunrise: 480
    property real sunset: 1000
    property real nowMin: 720

    readonly property bool day: nowMin >= sunrise && nowMin <= sunset
    readonly property real frac: Math.max(0, Math.min(1, (nowMin - sunrise) / Math.max(1, sunset - sunrise)))
    readonly property real cx: width / 2
    readonly property real baseY: height - 4
    readonly property real rx: width / 2 - 10
    readonly property real ry: height - 14
    readonly property real ang: Math.PI * (1 + frac)       // 180deg (east) -> 360deg (west)

    implicitHeight: 70

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {                                  // horizon
            strokeColor: Qt.rgba(138 / 255, 138 / 255, 138 / 255, 0.45)
            strokeWidth: 1
            strokeStyle: ShapePath.DashLine
            dashPattern: [3, 4]
            fillColor: "transparent"
            startX: 0; startY: a.baseY
            PathLine { x: a.width; y: a.baseY }
        }
        ShapePath {                                  // full day track
            strokeColor: Theme.track
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: a.cx; centerY: a.baseY
                radiusX: a.rx; radiusY: a.ry
                startAngle: 180; sweepAngle: 180
            }
        }
        ShapePath {                                  // elapsed daylight
            strokeColor: a.day ? Theme.gold : Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.35)
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: a.cx; centerY: a.baseY
                radiusX: a.rx; radiusY: a.ry
                startAngle: 180; sweepAngle: 180 * a.frac
            }
        }
    }

    // the sun (or, at night, a dim marker resting on the horizon)
    Rectangle {
        readonly property real sx: a.cx + a.rx * Math.cos(a.ang)
        readonly property real sy: a.baseY + a.ry * Math.sin(a.ang)
        x: sx - width / 2; y: sy - height / 2
        width: 18; height: 18; radius: 9
        color: a.day ? Qt.rgba(241 / 255, 229 / 255, 172 / 255, 0.18) : "transparent"
        Rectangle {
            anchors.centerIn: parent
            width: 9; height: 9; radius: 4.5
            color: a.day ? Theme.goldSoft : Theme.dim
            border.color: a.day ? Theme.gold : "transparent"
        }
    }
}
