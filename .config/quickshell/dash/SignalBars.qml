// Four rising bars for Wi-Fi strength (0..100), crafted theme: sockets cut in the stone,
// filled with abyssal light on the connected network (`lit`), pale steel otherwise.
import QtQuick

Canvas { readonly property bool dayTone: Theme.day; onDayToneChanged: requestPaint();
    id: bars
    property int strength: 0
    property bool lit: false
    readonly property int level: strength >= 75 ? 4 : strength >= 55 ? 3 : strength >= 35 ? 2 : strength > 0 ? 1 : 0
    width: 22; height: 17
    onLevelChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()      // as in Gauge: rows can be made while the panel is still hidden
    onLitChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset()
        for (let i = 0; i < 4; i++) {
            const h = 4 + i * 3, x = 2 + i * 5, b = height - 2, on = i < level
            c.fillStyle = Theme.lc("#05060a"); c.fillRect(x - 1, b - h - 1, 5, h + 2)
            if (on && lit) { c.fillStyle = Theme.lc("rgba(60,140,255,0.25)"); c.fillRect(x - 2, b - h - 2, 7, h + 4); c.fillStyle = Theme.lc("#8fd0ff"); c.fillRect(x, b - h, 3, h); c.fillStyle = Theme.lc("#f2faff"); c.fillRect(x + 1, b - h + 1, 1, Math.max(1, h - 2)) }
            else { c.fillStyle = Theme.lc(on ? "#a4adbe" : "#1a2030"); c.fillRect(x, b - h, 3, h) }
        }
    }
}
