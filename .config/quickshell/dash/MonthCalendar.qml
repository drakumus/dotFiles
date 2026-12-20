// Month grid, weeks starting Sunday, today boxed in gold. Arrows or the wheel
// change month; clicking the title jumps back to this month.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: cal
    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()
    implicitWidth: 7 * 36
    spacing: 4

    function shift(d) {
        const m = month + d
        year += Math.floor(m / 12)
        month = ((m % 12) + 12) % 12
    }
    function reset() { year = today.getFullYear(); month = today.getMonth() }

    readonly property var cells: {
        const first = new Date(year, month, 1).getDay()
        const out = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(year, month, 1 - first + i)
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === month,
                isToday: d.toDateString() === today.toDateString(),
                weekend: d.getDay() === 0 || d.getDay() === 6
            })
        }
        // drop a trailing week that is entirely next month
        return out[35].inMonth ? out : out.slice(0, 35)
    }

    WheelHandler { onWheel: e => cal.shift(e.angleDelta.y > 0 ? -1 : 1) }

    RowLayout {
        Layout.fillWidth: true
        NavArrow { text: "\uf053"; onClicked: cal.shift(-1) }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: new Date(cal.year, cal.month, 1).toLocaleDateString(Qt.locale(), "MMMM yyyy")
            color: Theme.goldSoft
            font { family: Theme.font; pixelSize: 12; bold: true; letterSpacing: 1 }
            TapHandler { onTapped: cal.reset() }
        }
        NavArrow { text: "\uf054"; onClicked: cal.shift(1) }
    }

    // cells share the calendar's full width (it fills its half of the row)
    readonly property real cellW: Math.floor(width / 7)

    Grid {
        Layout.alignment: Qt.AlignHCenter
        columns: 7
        columnSpacing: 0
        rowSpacing: 2

        Repeater {
            model: ["S", "M", "T", "W", "T", "F", "S"]
            Text {
                required property string modelData
                width: cal.cellW; height: 18
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10; bold: true }
            }
        }
        Repeater {
            model: cal.cells
            Item {
                required property var modelData
                width: cal.cellW; height: 26
                Rectangle {
                    visible: parent.modelData.isToday
                    anchors.centerIn: parent
                    width: 32; height: 24
                    radius: 5
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                    border.color: Theme.accent
                    border.width: 1
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.day
                    color: parent.modelData.isToday ? Qt.lighter(Theme.accent, 1.3)
                         : !parent.modelData.inMonth ? Qt.rgba(1, 1, 1, 0.18)
                         : parent.modelData.weekend ? Theme.gold : Theme.text
                    font { family: Theme.font; pixelSize: 12; bold: parent.modelData.isToday }
                }
            }
        }
    }
}
