import QtQuick
import QtQuick.Layouts
import "."
Window {
    id: root
    width: 1180; height: 640; visible: true; color: "#1f2030"
    component Cap: Text { color: "#8a8a8a"; font { family: "JetBrainsMono Nerd Font"; pixelSize: 13 } }
    // row 1: dials
    Cap { x: 20; y: 12; text: "DIAL — Audio volume (interactive knob), mic, Network signal, OSD" }
    Dial { x: 20; y: 36; width: 180; height: 180; value: 0.62; ticks: 31; interactive: true; label: "Speakers" }
    Dial { x: 230; y: 78; width: 96; height: 96; value: 0.4; centerText: "\uf130"; label: "40%" }
    Dial { x: 360; y: 36; width: 180; height: 180; value: 0.78; ticks: 25; sublabel: "5 GHz"; label: "Signal" }
    Dial { x: 570; y: 78; width: 96; height: 96; value: 0.3; dimmed: true; centerText: "\uf131"; label: "muted" }
    // row 1 right: clock, moon, signal bars
    Cap { x: 720; y: 12; text: "ANALOG CLOCK · MOON PHASE · SIGNAL BARS" }
    AnalogClock { x: 720; y: 40; width: 120; height: 120; now: new Date(2026, 11, 22, 13, 42, 17) }
    MoonPhase { x: 880; y: 60; width: 70; height: 70; phase: 0.42 }
    MoonPhase { x: 970; y: 72; width: 46; height: 46; phase: 0.08 }
    Row { x: 1050; y: 70; spacing: 14
        SignalBars { strength: 85; lit: true } SignalBars { strength: 45; lit: true } SignalBars { strength: 20 } }
    // row 2: gauges
    Cap { x: 20; y: 236; text: "GAUGE — System tab: CPU, memory, swap, iGPU, dGPU, battery, disks" }
    ColumnLayout { x: 20; y: 262; width: 560; spacing: 10
        Gauge { Layout.fillWidth: true; value: 0.37; label: "CPU"; sublabel: "58°C · 16 threads" }
        Gauge { Layout.fillWidth: true; value: 0.64; label: "MEMORY"; sublabel: "9.8 / 15.4 GB" }
        Gauge { Layout.fillWidth: true; value: 0.0; label: "dGPU"; sublabel: "asleep"; valueText: "zZ"; dimmed: true }
        Gauge { Layout.fillWidth: true; value: 0.12; label: "BATTERY"; sublabel: "discharging"; warnAt: 0.0 }
    }
    // row 2 right: sun arc
    Cap { x: 640; y: 236; text: "SUN ARC — Time tab day/night" }
    SunArc { x: 640; y: 262; width: 500; height: 90; sunrise: 7 * 60 + 41; sunset: 16 * 60 + 28; nowMin: 13 * 60 + 42 }
    SunArc { x: 640; y: 372; width: 500; height: 90; sunrise: 7 * 60 + 41; sunset: 16 * 60 + 28; nowMin: 21 * 60 + 10 }
    // row 3: sliders + sparkline
    Cap { x: 20; y: 490; text: "SLIDERS — volume rows, media position, brightness; stepped: keyboard backlight" }
    GoldSlider { x: 20; y: 520; width: 400; value: 0.55 }
    GoldSlider { x: 20; y: 556; width: 400; value: 0.3; muted: true }
    SteppedSlider { x: 20; y: 592; width: 400; steps: 4; index: 2 }
    Cap { x: 640; y: 490; text: "SPARKLINE — Network tab throughput (rx filled, tx thin)" }
    Canvas { x: 640; y: 520; width: 500; height: 54
        onPaint: { const ctx = getContext("2d"); ctx.reset()
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.10); ctx.lineWidth = 1; ctx.beginPath(); ctx.moveTo(0, height - 1.5); ctx.lineTo(width, height - 1.5); ctx.stroke()
            const rx = [], tx = []; let a = 0.2, b = 0.1
            for (let i = 0; i < 90; i++) { a = Math.max(0.02, Math.min(1, a + (Math.sin(i * 0.7) * 0.12) + (i % 17 === 0 ? 0.5 : -0.03))); b = Math.max(0.01, Math.min(0.5, b + Math.cos(i * 0.9) * 0.05)); rx.push(a); tx.push(b) }
            const draw = (arr, color, fill) => { const stepX = width / 89; ctx.beginPath()
                arr.forEach((v, i) => { const x = i * stepX, y = height - 2 - v * (height - 4); i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y) })
                ctx.strokeStyle = color; ctx.lineWidth = 1.6; ctx.stroke()
                if (fill) { ctx.lineTo(width, height); ctx.lineTo(0, height); ctx.closePath(); ctx.fillStyle = Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14); ctx.fill() } }
            draw(tx, Qt.rgba(1, 1, 1, 0.3), false); draw(rx, Theme.accent, true) } }
    Timer { interval: 1500; running: true; onTriggered: root.contentItem.grabToImage(r => { r.saveToFile("/tmp/claude-1000/s/181442338160/scratchpad/lab/info/current.png"); Qt.quit() }) }
}
