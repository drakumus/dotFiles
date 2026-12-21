// Network tab: current connection (signal dial + details + live throughput),
// Wi-Fi / Tailscale toggles, and a network list with inline password entry.
// Data: netinfo.py (read-only). Actions: netaction.sh.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: tab
    spacing: 14

    property bool active: false
    property var n: ({})
    property string promptSsid: ""        // network whose password row is open
    property string confirmForget: ""     // network asking "forget?"
    property string busySsid: ""          // network currently connecting
    property string message: ""           // inline status/error
    property bool messageIsError: false

    // Throughput: sampled every 2 s in the background (tab open or not) from
    // /proc/net/dev, summing the physical links (wl*/en*/ww*; tailscale rides
    // on top of them, so it isn't counted twice). The history is mirrored to
    // $XDG_RUNTIME_DIR/dash-net.json (RAM, cleared at logout), so it survives
    // config reloads.
    readonly property int histLen: 90            // 90 x 2 s = 3 minutes
    readonly property alias rxRate: hist.rxRate
    readonly property alias txRate: hist.txRate
    readonly property alias rxHist: hist.rxHist
    readonly property alias txHist: hist.txHist
    QtObject {
        id: hist
        property real rxRate: 0
        property real txRate: 0
        property real lastRx: -1
        property real lastTx: -1
        property double lastT: 0
        property var rxHist: []
        property var txHist: []
    }
    FileView {
        id: netDev
        path: "/proc/net/dev"
        printErrors: false
        onLoaded: {
            let rx = 0, tx = 0
            for (const line of text().split("\n")) {
                const m = line.match(/^\s*((?:wl|en|ww)\S*):\s*(.*)$/)
                if (!m) continue
                const f = m[2].trim().split(/\s+/)
                rx += Number(f[0]); tx += Number(f[8])
            }
            const now = Date.now(), dt = (now - hist.lastT) / 1000
            // only diff back-to-back samples: after a suspend/long gap, or a
            // counter reset (link down), just restart the diff
            if (hist.lastRx >= 0 && dt > 0 && dt < 6 && rx >= hist.lastRx && tx >= hist.lastTx) {
                hist.rxRate = (rx - hist.lastRx) / dt
                hist.txRate = (tx - hist.lastTx) / dt
                hist.rxHist = hist.rxHist.concat([hist.rxRate]).slice(-tab.histLen)
                hist.txHist = hist.txHist.concat([hist.txRate]).slice(-tab.histLen)
            }
            hist.lastRx = rx; hist.lastTx = tx; hist.lastT = now
            histStore.setText(JSON.stringify({ rxRate: hist.rxRate, txRate: hist.txRate, lastRx: rx, lastTx: tx,
                                               lastT: now, rx: hist.rxHist, tx: hist.txHist }))
        }
    }
    FileView {
        id: histStore
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/dash-net.json"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: {
        try {
            const j = JSON.parse(histStore.text())
            if (Array.isArray(j.rx) && Array.isArray(j.tx)) {
                hist.rxHist = j.rx; hist.txHist = j.tx
                hist.rxRate = j.rxRate ?? 0; hist.txRate = j.txRate ?? 0
                hist.lastRx = j.lastRx ?? -1; hist.lastTx = j.lastTx ?? -1; hist.lastT = j.lastT ?? 0
            }
        } catch (e) {}
    }
    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: netDev.reload()
    }

    function human(bps) {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s"
        if (bps >= 1024) return (bps / 1024).toFixed(0) + " KB/s"
        return Math.round(bps) + " B/s"
    }

    readonly property var act: n.active ?? null
    readonly property var ts: n.tailscale ?? ({})

    function refresh(rescan) {
        if (info.running) return
        info.command = [Quickshell.shellDir + "/netinfo.py"].concat(rescan ? ["--rescan"] : [])
        info.running = true
    }

    onActiveChanged: if (active) { message = ""; refresh(true) }

    Process {
        id: info
        stdout: StdioCollector {
            onStreamFinished: {
                let j
                try { j = JSON.parse(text) } catch (e) { return }
                tab.n = j
            }
        }
    }
    Timer {
        interval: 2000
        repeat: true
        running: tab.active
        onTriggered: tab.refresh(false)
    }

    // ---- actions ---------------------------------------------------------
    property string pendingPassword: ""
    Process {
        id: action
        stdinEnabled: true
        onStarted: if (tab.pendingPassword !== "") { write(tab.pendingPassword + "\n"); tab.pendingPassword = "" }
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                tab.busySsid = ""
                if (out.startsWith("error:")) {
                    tab.message = out.slice(6).trim()
                    tab.messageIsError = true
                } else {
                    tab.message = ""
                    tab.promptSsid = ""
                }
                tab.refresh(false)
            }
        }
    }
    function runAction(args, password, busy) {
        if (action.running) return
        busySsid = busy ?? ""
        message = busy ? "connecting to " + busy + "…" : ""
        messageIsError = false
        pendingPassword = password ?? ""
        action.command = [Quickshell.shellDir + "/netaction.sh"].concat(args)
        action.running = true
    }
    function choose(net) {
        confirmForget = ""
        if (net.inUse) return
        if (net.saved) runAction(["connect", net.ssid, net.connName], "", net.ssid)
        else if (!net.security) runAction(["connect", net.ssid], "", net.ssid)
        else { promptSsid = promptSsid === net.ssid ? "" : net.ssid; message = "" }
    }

    // ---- current connection ---------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        spacing: 18

        Dial {
            Layout.preferredWidth: 140
            Layout.preferredHeight: 140
            Layout.alignment: Qt.AlignTop
            ticks: 25
            dimmed: !tab.act
            value: tab.act ? (tab.act.signal ?? 0) / 100 : 0
            centerText: tab.act ? (tab.act.wired ? "\uf6ff" : Math.round(clamped * 100) + "%") : "\uf127"
            sublabel: tab.act ? (tab.act.wired ? "wired" : tab.act.band ?? "") : "offline"
            label: "SIGNAL"
            accent: Theme.accent
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 3

            Text {
                text: "CONNECTED"
                visible: !!tab.act
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 2 }
            }
            Text {
                Layout.fillWidth: true
                text: tab.act ? (Theme.demo ? Theme.demoSsids[0] : tab.act.ssid) : (tab.n.wifiEnabled === false ? "Wi-Fi is off" : "Not connected")
                elide: Text.ElideRight
                color: tab.act ? Theme.goldSoft : Theme.dim
                font { family: Theme.font; pixelSize: 17; bold: true }
                Layout.bottomMargin: 4
            }
            Repeater {
                model: tab.act ? [
                    ["IP", Theme.demo ? "192.168.1.42" : (tab.act.ip ?? "").split("/")[0]],
                    ["GATEWAY", Theme.demo ? "192.168.1.1" : (tab.act.gateway ?? "")],
                    ["LINK", tab.act.wired ? (tab.act.device ?? "") : (tab.act.rate ?? "") + " · ch " + (tab.act.chan ?? "")],
                    ["SECURITY", tab.act.wired ? "—" : (tab.act.security || "open")]
                ] : []
                RowLayout {
                    required property var modelData
                    spacing: 8
                    Text {
                        text: modelData[0]
                        color: Theme.dim
                        font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 1.5 }
                        Layout.preferredWidth: 66
                    }
                    Text {
                        text: modelData[1]
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 12 }
                    }
                }
            }

            // Live throughput with a small sparkline.
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 10
                visible: !!tab.act
                ColumnLayout {
                    spacing: 0
                    Text { text: "↓ " + tab.human(tab.rxRate); color: Theme.goldSoft; font { family: Theme.font; pixelSize: 12; bold: true } }
                    Text { text: "↑ " + tab.human(tab.txRate); color: Theme.dim; font { family: Theme.font; pixelSize: 12 } }
                }
                Canvas {
                    id: spark
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    property var rx: tab.rxHist
                    property var tx: tab.txHist
                    property color accentC: Theme.accent
                    onAccentCChanged: requestPaint()
                    onRxChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        // faint baseline so an empty history doesn't look broken
                        ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.10)
                        ctx.lineWidth = 1
                        ctx.beginPath(); ctx.moveTo(0, height - 1.5); ctx.lineTo(width, height - 1.5); ctx.stroke()
                        const all = rx.concat(tx)
                        const max = Math.max(1024, ...all)
                        const draw = (arr, color, fill) => {
                            if (arr.length < 2) return
                            const stepX = width / (tab.histLen - 1)
                            const x0 = width - (arr.length - 1) * stepX
                            ctx.beginPath()
                            arr.forEach((v, i) => {
                                const x = x0 + i * stepX, y = height - 2 - (v / max) * (height - 4)
                                i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y)
                            })
                            ctx.strokeStyle = color
                            ctx.lineWidth = 1.6
                            ctx.stroke()
                            if (fill) {
                                ctx.lineTo(width, height); ctx.lineTo(x0, height); ctx.closePath()
                                ctx.fillStyle = Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                                ctx.fill()
                            }
                        }
                        draw(tx, Qt.rgba(1, 1, 1, 0.3), false)
                        draw(rx, Theme.accent, true)
                    }
                }
            }
        }
    }

    // ---- toggles ---------------------------------------------------------
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Pill {
            Layout.fillWidth: true
            on: tab.n.wifiEnabled ?? false
            text: "\uf1eb  Wi-Fi " + (on ? "on" : "off")
            onClicked: tab.runAction(["wifi", on ? "off" : "on"])
        }
        Pill {
            Layout.fillWidth: true
            on: tab.ts.state === "Running"
            text: "\uf0c1  Tailscale " + (on ? (Theme.demo ? "100.64.0.7" : (tab.ts.ip ?? "")) : (tab.ts.state === "absent" ? "n/a" : "off"))
            onClicked: tab.runAction(["tailscale", on ? "down" : "up"])
        }
        Pill {
            implicitWidth: 40
            text: "\uf021"
            spinning: info.running
            onClicked: tab.refresh(true)
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18) }

    // ---- network list ----------------------------------------------------
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            Text {
                text: "NETWORKS"
                color: Theme.dim
                font { family: Theme.font; pixelSize: 10; bold: true; letterSpacing: 2 }
            }
            Item { Layout.fillWidth: true }
            Text {
                visible: tab.message !== ""
                text: tab.message
                color: tab.messageIsError ? Theme.critical : Theme.goldSoft
                elide: Text.ElideRight
                Layout.maximumWidth: 280
                font { family: Theme.font; pixelSize: 11 }
            }
        }

        // Scrolls past ~6 rows; fades out at the bottom edge when there's more.
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(listCol.implicitHeight, 6 * 32 + 6)
            contentHeight: listCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: listCol
                width: flick.width
                spacing: 2
                Repeater {
                    model: tab.n.networks ?? []
                    ColumnLayout {
                        id: netRow
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0
                        readonly property bool prompting: tab.promptSsid === modelData.ssid

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: 6
                            color: netRow.prompting ? Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.10)
                                                    : (rowHov.hovered ? Theme.hover : "transparent")
                            Behavior on color { ColorAnimation { duration: 120 } }
                            HoverHandler { id: rowHov }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 6; rightMargin: 8 }
                                spacing: 8
                                Text {
                                    text: netRow.modelData.inUse ? "◆" : "◇"
                                    color: netRow.modelData.inUse ? Theme.accent : Theme.goldSoft
                                    font { family: Theme.font; pixelSize: 12 }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: Theme.demo ? Theme.demoSsids[netRow.index % Theme.demoSsids.length] : netRow.modelData.ssid
                                    elide: Text.ElideRight
                                    color: netRow.modelData.inUse ? Theme.text : (netRow.modelData.saved ? "#d0d0d0" : Theme.dim)
                                    font { family: Theme.font; pixelSize: 12; bold: netRow.modelData.inUse }
                                }
                                // forget confirmation
                                Row {
                                    visible: tab.confirmForget === netRow.modelData.ssid
                                    spacing: 6
                                    Text { text: "forget?"; color: "#f08a6a"; font { family: Theme.font; pixelSize: 11 } }
                                    Text {
                                        text: "yes"; color: Theme.goldSoft; font { family: Theme.font; pixelSize: 11; bold: true; underline: true }
                                        TapHandler { onTapped: { tab.confirmForget = ""; tab.runAction(["forget", netRow.modelData.connName]) } }
                                    }
                                    Text {
                                        text: "no"; color: Theme.dim; font { family: Theme.font; pixelSize: 11; underline: true }
                                        TapHandler { onTapped: tab.confirmForget = "" }
                                    }
                                }
                                Text {
                                    visible: tab.busySsid === netRow.modelData.ssid
                                    text: "connecting…"
                                    color: Theme.goldSoft
                                    font { family: Theme.font; pixelSize: 10 }
                                }
                                Text {
                                    visible: netRow.modelData.saved && !netRow.modelData.inUse && tab.confirmForget !== netRow.modelData.ssid
                                    text: "saved"
                                    color: Theme.dim
                                    font { family: Theme.font; pixelSize: 10; letterSpacing: 1 }
                                }
                                Text {
                                    text: netRow.modelData.band
                                    color: Theme.dim
                                    font { family: Theme.font; pixelSize: 10 }
                                    Layout.preferredWidth: 30
                                    horizontalAlignment: Text.AlignRight
                                }
                                Text {
                                    text: netRow.modelData.security ? "\uf023" : " "
                                    color: Theme.dim
                                    font { family: Theme.font; pixelSize: 11 }
                                    Layout.preferredWidth: 12
                                }
                                SignalBars {
                                    strength: netRow.modelData.signal
                                    lit: netRow.modelData.inUse
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: netRow.modelData.inUse ? Qt.ArrowCursor : Qt.PointingHandCursor
                                z: -1
                                onClicked: m => {
                                    if (m.button === Qt.RightButton) {
                                        if (netRow.modelData.saved) tab.confirmForget = netRow.modelData.ssid
                                    } else tab.choose(netRow.modelData)
                                }
                            }
                        }

                        // Inline password entry.
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 26
                            Layout.topMargin: 4
                            Layout.bottomMargin: 6
                            visible: netRow.prompting
                            implicitHeight: 34
                            radius: 8
                            color: Qt.rgba(0, 0, 0, 0.25)
                            border.color: pw.activeFocus ? Theme.gold : Theme.gray
                            border.width: 1

                            RowLayout {
                                anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
                                spacing: 6
                                Text { text: "\uf084"; color: Theme.gold; font { family: Theme.font; pixelSize: 12 } }
                                TextInput {
                                    id: pw
                                    Layout.fillWidth: true
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: 13 }
                                    echoMode: showPw.checked ? TextInput.Normal : TextInput.Password
                                    passwordCharacter: "◆"
                                    clip: true
                                    onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: pw.text === ""
                                        text: "password"
                                        color: Theme.dim
                                        font: pw.font
                                    }
                                    Keys.onReturnPressed: submit()
                                    Keys.onEnterPressed: submit()
                                    Keys.onEscapePressed: e => { tab.promptSsid = ""; e.accepted = true }
                                    function submit() {
                                        if (pw.text.length < 8) { tab.message = "password must be at least 8 characters"; tab.messageIsError = true; return }
                                        tab.runAction(["connect-new", netRow.modelData.ssid], pw.text, netRow.modelData.ssid)
                                        pw.text = ""
                                    }
                                }
                                Text {
                                    id: showPw
                                    property bool checked: false
                                    text: checked ? "\uf070" : "\uf06e"
                                    color: Theme.dim
                                    font { family: Theme.font; pixelSize: 13 }
                                    TapHandler { onTapped: showPw.checked = !showPw.checked }
                                }
                                Rectangle {
                                    implicitWidth: 72
                                    implicitHeight: 24
                                    radius: 12
                                    color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, goHov.hovered ? 0.35 : 0.22)
                                    border.color: Theme.gold
                                    HoverHandler { id: goHov; cursorShape: Qt.PointingHandCursor }
                                    Text { anchors.centerIn: parent; text: "connect"; color: Theme.goldSoft; font { family: Theme.font; pixelSize: 11; bold: true } }
                                    TapHandler { onTapped: pw.submit() }
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: -24
            implicitHeight: 22
            visible: flick.contentHeight > flick.height && !flick.atYEnd
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Theme.bg }
            }
        }

        Text {
            visible: (tab.n.networks ?? []).length === 0
            text: tab.n.wifiEnabled === false ? "◇ Wi-Fi is off" : "◇ scanning…"
            color: Theme.dim
            font { family: Theme.font; pixelSize: 12 }
            Layout.leftMargin: 6
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.18) }

    BluetoothSection {
        Layout.fillWidth: true
        active: tab.active
    }
}
