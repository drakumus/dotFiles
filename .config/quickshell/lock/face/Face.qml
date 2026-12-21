// The lock / login screen, shared by the Quickshell lock (../shell.qml) and
// the SDDM theme (../sddm/Main.qml) so the two are the same screen.
// Plain QtQuick only (SDDM can't load Quickshell modules). The host feeds it
// state (busy / message / caps / status) and handles submit().
//
// Layout is in units of u = height / 1152, so it looks the same at the
// lock's 2048x1152 logical size and SDDM's 2560x1440. Pack art is drawn at
// 2 physical px per art px (k), nearest neighbour.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Item {
    id: face

    // ---- inputs from the host ----
    property string mode: "lock"            // lock | login
    property url wallpaper: Qt.resolvedUrl("assets/wallpaper.png")
    property real pixel: 1                  // logical px per physical px
    property string userName: ""
    property bool busy: false
    property string message: ""
    property bool messageIsError: false
    property bool capsOn: false
    // read-only readouts for the right side (see Readouts.qml)
    property var stats: ({})
    // layout work: show only the ring (+ its centre mark); preview only
    property bool ringOnly: false
    // ring geometry override {cx, cy, r, rot} in nominal px (null = defaults)
    property var ringGeom: null
    property var spiralGeom: null
    property int replayN: 0
    property real timeOverride: -1           // minutes after midnight (preview time-lapse)
    // extra controls (SDDM: session + power), bottom-left
    default property alias tools: toolsRow.data

    signal submit(string password)
    signal cancel()                         // Esc on an empty field
    function clear() { pw.text = "" }
    function fail() { pw.text = ""; shake.restart() }
    function focusInput() { pw.forceActiveFocus() }

    // ---- palette (= quickshell dash Theme.qml) ----
    readonly property color gold: "#dec38b"
    readonly property color goldSoft: "#f1e5ac"
    readonly property color amber: "#b88d3e"
    readonly property color navy: "#1f2030"
    readonly property color accent: "#7fa6cf"
    readonly property color critical: "#c0616b"
    readonly property color dim: "#8a8a8a"
    readonly property string font: "JetBrainsMono Nerd Font"

    readonly property real u: height / 1152
    readonly property real k: 2 * pixel            // ring, swords: 2 physical px per art px
    readonly property real ck: 3 * pixel           // frame corners: 3
    readonly property real m: Math.round(22 * u)       // frame inset

    // ---- background: the wallpaper, sharp ----
    Rectangle { anchors.fill: parent; color: face.navy }
    Image {
        anchors.fill: parent
        source: face.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: false
    }
    // navy wash on the left third only, so the text reads; the art stays clear
    Rectangle {
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        width: parent.width * 0.55
        visible: !face.ringOnly
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.72) }
            GradientStop { position: 0.6; color: Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.35) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // ---- frame: gold filigree corners joined by a thin gold rule ----
    Item {
        id: frame
        anchors { fill: parent; margins: face.m }
        readonly property real cw: 25 * face.ck     // corner art 25x30
        readonly property real ch: 30 * face.ck
        readonly property color line: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.75)

        ArtImage { k: face.ck; source: "assets/corner_tl.png"; x: 0; y: 0 }
        ArtImage { k: face.ck; source: "assets/corner_tr.png"; x: frame.width - width; y: 0 }
        ArtImage { k: face.ck; source: "assets/corner_bl.png"; x: 0; y: frame.height - height }
        ArtImage { k: face.ck; source: "assets/corner_br.png"; x: frame.width - width; y: frame.height - height }

        // rules sit on the corners' outer gold line (art row/column 2 / 1)
        Rectangle { color: frame.line; height: face.ck; x: frame.cw; width: frame.width - 2 * frame.cw; y: 2 * face.ck }
        Rectangle { color: frame.line; height: face.ck; x: frame.cw; width: frame.width - 2 * frame.cw; y: frame.height - 3 * face.ck }
        Rectangle { color: frame.line; width: face.ck; y: frame.ch; height: frame.height - 2 * frame.ch; x: face.ck }
        Rectangle { color: frame.line; width: face.ck; y: frame.ch; height: frame.height - 2 * frame.ch; x: frame.width - 2 * face.ck }
    }

    // moon age from a known new moon (2000-01-06 18:14 UTC), synodic month
    readonly property real moon: {
        const days = (clock.now.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000
        return ((days / 29.530588853) % 1 + 1) % 1
    }

    // ---- top right: time, date, weather ----
    ColumnLayout {
        id: timeCol
        visible: !face.ringOnly
        anchors { right: parent.right; rightMargin: 96 * face.u; top: parent.top; topMargin: 58 * face.u }
        spacing: 0

        // clock with a warm glow
        Item {
            Layout.alignment: Qt.AlignRight
            Layout.preferredWidth: clock.implicitWidth
            Layout.preferredHeight: clock.implicitHeight * 0.86
            Text {
                id: clock
                property date now: new Date()
                anchors.centerIn: parent
                text: face.timeOverride >= 0 ? String(Math.floor(face.timeOverride / 60) % 24).padStart(2, "0") + ":" + String(Math.floor(face.timeOverride % 60)).padStart(2, "0") : Qt.formatTime(now, "HH:mm")
                color: face.gold
                font { family: face.font; pixelSize: 150 * face.u; weight: Font.ExtraBold }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: face.amber
                    shadowBlur: 1.0
                    shadowScale: 1.02
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                    shadowOpacity: 0.85
                }
                Timer {
                    interval: 1000; repeat: true; running: true
                    onTriggered: clock.now = new Date()
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: 6 * face.u
            text: Qt.formatDate(clock.now, "dddd  ·  d MMMM").toUpperCase()
            color: face.goldSoft
            font { family: face.font; pixelSize: 17 * face.u; bold: true; letterSpacing: 5 * face.u }
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: 18 * face.u
            Layout.rightMargin: 6 * face.u
            visible: (face.stats?.weatherTemp ?? "") !== ""
            spacing: 12 * face.u
            Text {
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: 6 * face.u
                text: face.stats?.weatherDesc ?? ""
                color: face.dim
                font { family: face.font; pixelSize: 18 * face.u }
            }
            Text {
                text: (face.stats?.weatherGlyph ?? "") + "  " + (face.stats?.weatherTemp ?? "")
                color: face.goldSoft
                font { family: face.font; pixelSize: 32 * face.u; bold: true }
            }
        }

    }

    // ---- top left: mirrors the clock on the right ----
    // big: where the spiral is heading (sunset by day in gold, sunrise by
    // night in silver) -- the right side is "now", the left is "next";
    // small caps line: what it is and how long until; then the other one.
    ColumnLayout {
        id: sunCol
        visible: !face.ringOnly && face.stats?.sunrise !== undefined && face.stats?.sunset !== undefined
        anchors { left: parent.left; leftMargin: 96 * face.u; top: parent.top; topMargin: 58 * face.u }
        spacing: 0
        readonly property color silver: "#c9ccd4"
        readonly property real nowMin: face.timeOverride >= 0 ? face.timeOverride
                                       : clock.now.getHours() * 60 + clock.now.getMinutes()
        readonly property real rise: face.stats?.sunrise ?? 0
        readonly property real set: face.stats?.sunset ?? 0
        readonly property bool day: nowMin >= rise && nowMin < set
        readonly property real until: ((((day ? set : rise) - nowMin) % 1440) + 1440) % 1440
        function hhmm(m) { m = Math.round(m); return String(Math.floor(m / 60) % 24).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0") }
        function dur(m) { m = Math.round(m); const h = Math.floor(m / 60); return (h ? h + "H " : "") + (m % 60) + "M" }

        Item {
            Layout.preferredWidth: nextBig.implicitWidth
            Layout.preferredHeight: nextBig.implicitHeight * 0.86
            Text {
                id: nextBig
                anchors.centerIn: parent
                text: sunCol.hhmm(sunCol.day ? sunCol.set : sunCol.rise)
                color: sunCol.day ? face.gold : sunCol.silver
                font { family: face.font; pixelSize: 150 * face.u; weight: Font.ExtraBold }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: sunCol.day ? face.amber : Qt.rgba(201 / 255, 204 / 255, 212 / 255, 0.6)
                    shadowBlur: 1.0
                    shadowScale: 1.02
                    shadowOpacity: 0.85
                }
            }
        }
        Text {
            Layout.leftMargin: 6 * face.u
            text: (sunCol.day ? "SUNSET" : "SUNRISE") + "  ·  IN " + sunCol.dur(sunCol.until)
            color: sunCol.day ? face.goldSoft : sunCol.silver
            font { family: face.font; pixelSize: 17 * face.u; bold: true; letterSpacing: 5 * face.u }
        }
        RowLayout {
            Layout.topMargin: 18 * face.u
            Layout.leftMargin: 6 * face.u
            spacing: 12 * face.u
            Text {
                text: (sunCol.day ? "\udb81\udd9c  " + sunCol.hhmm(sunCol.rise) : "\udb81\udd9b  " + sunCol.hhmm(sunCol.set))
                color: face.goldSoft
                font { family: face.font; pixelSize: 32 * face.u; bold: true }
            }
            Text {
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: 6 * face.u
                text: sunCol.day ? "sunrise" : "sunset"
                color: face.dim
                font { family: face.font; pixelSize: 18 * face.u }
            }
        }
    }

    // ---- the password: left of him, between his head and knee, inside
    // the spiral's outer arm and clear of the inner coil ----
    ColumnLayout {
        id: pwCol
        visible: !face.ringOnly
        x: 540 * face.u
        y: 505 * face.u
        spacing: 0

        Text {
            Layout.leftMargin: 8 * face.u
            visible: face.userName !== ""
            text: "\uf007   " + face.userName
            color: Qt.rgba(1, 1, 1, 0.75)
            font { family: face.font; pixelSize: 15 * face.u }
            Layout.bottomMargin: 10 * face.u
        }

        // password in the knotwork ring (same art as the dash's Keys filter)
        Item {
            id: field
            Layout.preferredWidth: 340 * face.u
            Layout.preferredHeight: 32 * face.k
            transform: Translate { id: shakeX; x: 0 }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeX; property: "x"; to: -14 * face.u; duration: 50 }
                NumberAnimation { target: shakeX; property: "x"; to: 12 * face.u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: -8 * face.u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
            }
            Rectangle {   // dark fill inside the ring
                anchors { fill: parent; margins: 6 * face.k }
                radius: 4 * face.k
                color: Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.85)
            }
            ArtBorder {
                anchors.fill: parent
                k: face.k
                source: "assets/tab_selected.png"
                sliceLeft: 20; sliceRight: 20; sliceTop: 20; sliceBottom: 19
                opacity: pw.activeFocus ? 1 : 0.7
            }
            RowLayout {
                anchors { fill: parent; leftMargin: 22 * face.k; rightMargin: 22 * face.k }
                spacing: 10 * face.u
                Text {
                    id: lockGlyph
                    text: face.busy ? "\uf110" : "\uf023"
                    color: face.busy ? face.accent : face.gold
                    font { family: face.font; pixelSize: 16 * face.u }
                    RotationAnimation on rotation {
                        running: face.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite
                        onRunningChanged: if (!running) lockGlyph.rotation = 0
                    }
                }
                TextInput {
                    id: pw
                    Layout.fillWidth: true
                    focus: true
                    enabled: !face.busy
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    passwordMaskDelay: 0
                    color: face.goldSoft
                    selectionColor: face.accent
                    clip: true
                    font { family: face.font; pixelSize: 20 * face.u; letterSpacing: 3 * face.u }
                    verticalAlignment: TextInput.AlignVCenter
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pw.text === "" && !face.busy
                        text: "password"
                        color: face.dim
                        font { family: face.font; pixelSize: 16 * face.u }
                    }
                    Keys.onReturnPressed: if (text !== "") face.submit(text)
                    Keys.onEnterPressed: if (text !== "") face.submit(text)
                    Keys.onEscapePressed: { if (text === "") face.cancel(); else text = "" }
                }
            }
        }

        // one message line: caps lock > error > checking
        Text {
            Layout.leftMargin: 8 * face.u
            Layout.topMargin: 12 * face.u
            Layout.preferredHeight: 20 * face.u
            text: face.capsOn ? "\udb82\ude9b  CAPS LOCK IS ON"
                 : face.message !== "" ? face.message
                 : face.busy ? "checking…" : ""
            color: face.capsOn || face.messageIsError ? face.critical : face.accent
            font { family: face.font; pixelSize: 13 * face.u; bold: face.capsOn; letterSpacing: face.capsOn ? 2 * face.u : 0 }
        }

    }

    // dials and gauges around the figure (display only)
    Readouts {
        anchors.fill: parent
        u: face.u
        stats: face.stats
        moonPhase: face.moon
        spiralOnly: face.ringOnly
        spiralGeom: face.spiralGeom
        replayN: face.replayN
        timeOverride: face.timeOverride
    }

    // host extras (SDDM session + power), bottom-left under the column
    Row {
        id: toolsRow
        visible: !face.ringOnly
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: parent.width * 0.085; bottomMargin: face.m + 40 * face.u }
        spacing: 12 * face.u
    }
}
