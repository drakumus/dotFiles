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
    // Ornstein by day, Artorias by night. If the day picture (or the gold frame) is not there, the night one stands in.
    property url wallpaperNight: Qt.resolvedUrl("assets/wallpaper.png")
    property url wallpaperDay: Qt.resolvedUrl("assets/wallpaper-day.png")
    property string dayHint: ""             // "day" | "night": the host's word on it (the dash held at one, or the sun times not in yet); "": go by the sun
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
    property bool forceGrid: false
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
    // Gold by day, silver by night: the clock, the date and the password box follow the sun (with no sun times to
    // hand, day is 07:00 to 19:00).
    readonly property color silver: "#c9ccd4"
    readonly property color silverSoft: "#e9edf4"
    readonly property real nowMin: timeOverride >= 0 ? timeOverride : clock.now.getHours() * 60 + clock.now.getMinutes()
    readonly property bool day: dayHint !== "" && timeOverride < 0 ? dayHint === "day"
                                : nowMin >= (stats?.sunrise ?? 420) && nowMin < (stats?.sunset ?? 1140)
    readonly property color metal: day ? gold : silver
    readonly property color metalSoft: day ? goldSoft : silverSoft
    readonly property color glow: day ? amber : Qt.rgba(201 / 255, 204 / 255, 212 / 255, 0.6)
    // Body type with a plain zero, and the etched serif for the clocks. Loaded from the face's own folder, so the login
    // screen (which runs as another user and cannot see this user's fonts) has them too.
    FontLoader { id: bodyFont; source: "assets/fonts/DashMono-Regular.ttf" }
    FontLoader { id: bodyBold; source: "assets/fonts/DashMono-Bold.ttf" }
    FontLoader { id: clockFace; source: "assets/fonts/EtchedMono-Regular.ttf" }
    readonly property string font: bodyFont.status === FontLoader.Ready ? bodyFont.name : "JetBrainsMono Nerd Font"
    readonly property string clockFont: clockFace.status === FontLoader.Ready ? clockFace.name : font

    readonly property real u: height / 1152
    readonly property real k: 2 * pixel            // ring, swords: 2 physical px per art px
    readonly property real ck: 3 * pixel           // frame corners: 3
    readonly property real m: Math.round(22 * u)       // frame inset

    // ---- background: the wallpaper, sharp ----
    Rectangle { anchors.fill: parent; color: face.navy }
    Image {
        anchors.fill: parent
        property bool lost: false
        source: face.day && !lost ? face.wallpaperDay : face.wallpaperNight
        onStatusChanged: if (status === Image.Error && face.day) lost = true
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: false
    }
    // a wash on the left third only, so the text reads; the art stays clear: navy by night, warm near-black by day
    Rectangle {
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        width: parent.width * 0.55
        visible: !face.ringOnly
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: face.day ? Qt.rgba(10 / 255, 7 / 255, 5 / 255, 0.60) : Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.72) }
            GradientStop { position: 0.6; color: face.day ? Qt.rgba(10 / 255, 7 / 255, 5 / 255, 0.25) : Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.35) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // ---- frame ----
    Item {
        id: frame
        anchors { fill: parent; margins: face.m }
        readonly property real cw: 25 * face.ck     // corner art 25x30
        readonly property real ch: 30 * face.ck
        readonly property color line: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.75)

        // the forged frame (dash/design/panel3d/rim.py, RIM_KIND=lock), 11 px of clear margin all round it. Night: silver,
        // the wolf, the grave and the pendants. Day: gold (dash/design/gold), the lion and the cathedral hall.
        Image {
            property bool lost: false
            anchors.fill: parent; anchors.margins: -16.5 * face.u; smooth: true; mipmap: true
            source: face.day && !lost ? "assets/frame-gold-6.png" : "assets/frame-steel-1.png"
            onStatusChanged: if (status === Image.Error && face.day) lost = true
        }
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
        anchors { right: parent.right; rightMargin: 96 * face.u; top: parent.top; topMargin: 34 * face.u }
        spacing: 0

        // clock with a warm glow
        Item {
            Layout.alignment: Qt.AlignRight
            Layout.preferredWidth: clock.implicitWidth
            Layout.preferredHeight: clock.implicitHeight * 1.04      // the etched figures are old-style: 3, 4, 5, 7 and 9 hang below the line, and need the room
            Text {
                id: clock
                property date now: new Date()
                anchors.centerIn: parent
                text: face.timeOverride >= 0 ? String(Math.floor(face.timeOverride / 60) % 24).padStart(2, "0") + ":" + String(Math.floor(face.timeOverride % 60)).padStart(2, "0") : Qt.formatTime(now, "HH:mm")
                color: face.metal
                font { family: face.clockFont; pixelSize: 150 * face.u; bold: true }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: face.glow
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
            color: face.metalSoft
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
                color: face.metalSoft
                font { family: face.font; pixelSize: 32 * face.u; bold: true }
            }
        }

    }

    // ---- top left: mirrors the clock on the right ----
    // big: where the spiral is heading (sunset by day in gold, sunrise by
    // night in silver) -- the right side is "now", the left is "next";
    // small caps line: what it is and how long until. The spiral's tip (its
    // sunset end) sits just below this block.
    ColumnLayout {
        id: sunCol
        visible: !face.ringOnly && face.stats?.sunrise !== undefined && face.stats?.sunset !== undefined
        anchors { left: parent.left; leftMargin: 96 * face.u; top: parent.top; topMargin: 34 * face.u }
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
            Layout.preferredHeight: nextBig.implicitHeight * 1.04
            Text {
                id: nextBig
                anchors.centerIn: parent
                text: sunCol.hhmm(sunCol.day ? sunCol.set : sunCol.rise)
                color: sunCol.day ? face.gold : sunCol.silver
                font { family: face.clockFont; pixelSize: 150 * face.u; bold: true }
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
    }

    // ---- the password: left of him, between his head and knee, inside
    // the spiral's outer arm and clear of the inner coil ----
    ColumnLayout {
        id: pwCol
        visible: !face.ringOnly
        x: (face.day ? 440 : 540) * face.u          // by day a little left and lower: clear of the plume and the armour
        y: (face.day ? 560 : 505) * face.u
        spacing: 0

        RowLayout {   // the user: its glyph stands over the lock glyph, its name over the password's first letter
            Layout.leftMargin: 22 * face.k
            Layout.bottomMargin: 10 * face.u
            visible: face.userName !== ""
            spacing: 10 * face.u
            Text {   // both glyphs sit centred in boxes of one width, so their middles line up whatever their own widths
                Layout.preferredWidth: 20 * face.u
                Layout.topMargin: 2 * face.u            // the figure's own box rides high in the font; this sets it level with the name
                horizontalAlignment: Text.AlignHCenter
                text: "\uf007"
                color: Qt.rgba(1, 1, 1, 0.75)
                font { family: face.font; pixelSize: 16 * face.u }
            }
            Text {
                text: face.userName
                color: Qt.rgba(1, 1, 1, 0.75)
                font { family: face.font; pixelSize: 16 * face.u }
            }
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
                anchors { fill: parent; margins: 5 * face.u }
                radius: 3 * face.u
                color: face.day ? Qt.rgba(26 / 255, 21 / 255, 15 / 255, 0.85) : Qt.rgba(31 / 255, 32 / 255, 48 / 255, 0.85)
            }
            Image {   // the frame's own rail (dash design/panel3d/rim.py, RIM_KIND=field), its outer edge on the box's
                anchors { fill: parent; margins: -7.33 * face.u }
                source: face.day ? "assets/field-gold-1.png" : "assets/field-steel-1.png"
                smooth: true; mipmap: true
                opacity: pw.activeFocus ? 1 : 0.8
            }
            RowLayout {
                anchors { fill: parent; leftMargin: 22 * face.k; rightMargin: 22 * face.k }
                spacing: 10 * face.u
                Text {
                    id: lockGlyph
                    Layout.preferredWidth: 20 * face.u
                    horizontalAlignment: Text.AlignHCenter
                    text: face.busy ? "\uf110" : "\uf023"
                    color: face.busy ? face.accent : face.metal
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
                    color: face.metalSoft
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
        streakCol: face.metal
        streakHead: face.metalSoft
        spiralOnly: face.ringOnly
        spiralGeom: face.spiralGeom
        replayN: face.replayN
        timeOverride: face.timeOverride
        forceGrid: face.forceGrid
    }

    // host extras (SDDM session + power), bottom-left under the column
    Row {
        id: toolsRow
        visible: !face.ringOnly
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: parent.width * 0.085; bottomMargin: face.m + 40 * face.u }
        spacing: 12 * face.u
    }
}
