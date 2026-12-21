// Now-playing card for the Audio tab (MPRIS: Spotify, Firefox, VLC, ...).
// Art, title/artist, a seek bar (accent, click to seek where supported) and
// prev / play-pause / next. With several players, the arrows switch between
// them; the playing one is picked by default.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

ColumnLayout {
    id: card
    spacing: 8

    property bool active: false
    // some apps (VLC) register twice on D-Bus; keep one per app + track
    readonly property var players: Mpris.players.values.filter((p, i, all) =>
        all.findIndex(q => q.identity === p.identity && q.trackTitle === p.trackTitle) === i)
    property int pick: -1                      // -1 = follow whichever is playing
    readonly property var player: {
        if (players.length === 0) return null
        if (pick >= 0 && pick < players.length) return players[pick]
        return players.find(p => p.isPlaying) ?? players[0]
    }
    visible: player !== null

    function fmt(sec) {
        if (!(sec >= 0) || !isFinite(sec)) return "--:--"
        const m = Math.floor(sec / 60), s = Math.floor(sec % 60)
        return m + ":" + (s < 10 ? "0" : "") + s
    }
    function cycle(d) {
        const cur = players.indexOf(player)
        pick = (cur + d + players.length) % players.length
    }

    // MPRIS position isn't pushed; poll it while visible and playing
    Timer {
        interval: 1000
        repeat: true
        running: card.active && (card.player?.isPlaying ?? false)
        onTriggered: card.player.positionChanged()
    }

    RowLayout {
        Layout.fillWidth: true
        SectionLabel { text: "NOW PLAYING" }
        T {
            role: "caption"
            text: card.player?.identity ?? ""
            opacity: 0.7
        }
        Item { Layout.fillWidth: true }
        NavArrow { visible: card.players.length > 1; text: "\uf053"; onClicked: card.cycle(-1) }
        T {
            role: "caption"
            visible: card.players.length > 1
            text: (card.players.indexOf(card.player) + 1) + "/" + card.players.length
        }
        NavArrow { visible: card.players.length > 1; text: "\uf054"; onClicked: card.cycle(1) }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14

        // album art (or a glyph)
        Rectangle {
            Layout.preferredWidth: 64; Layout.preferredHeight: 64
            radius: 8
            color: Theme.surface
            border.color: Qt.rgba(222 / 255, 195 / 255, 139 / 255, 0.35)
            border.width: 1
            clip: true
            Image {
                id: art
                anchors.fill: parent
                anchors.margins: 1
                source: card.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: "\uf001"
                color: Theme.gold
                font { family: Theme.font; pixelSize: Theme.iconL }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            T {
                role: "title2"
                Layout.fillWidth: true
                text: card.player?.trackTitle || "Unknown title"
                elide: Text.ElideRight
            }
            T {
                role: "body"
                Layout.fillWidth: true
                text: [card.player?.trackArtist, card.player?.trackAlbum].filter(x => x).join(" · ")
                visible: text !== ""
                elide: Text.ElideRight
                color: Theme.textDim
            }

            // seek bar
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8
                visible: card.player?.lengthSupported ?? false
                T {
                    role: "caption"
                    text: card.fmt(card.player?.position ?? 0)
                }
                GoldSlider {
                    Layout.fillWidth: true
                    value: (card.player?.length ?? 0) > 0 ? (card.player.position / card.player.length) : 0
                    onMoved: v => { if (card.player?.canSeek) card.player.position = v * card.player.length }
                }
                T {
                    role: "caption"
                    text: card.fmt(card.player?.length ?? 0)
                }
            }
        }

        // transport
        RowLayout {
            spacing: 6
            MediaButton { glyph: "\uf048"; enabledBtn: card.player?.canGoPrevious ?? false; onClicked: card.player.previous() }
            MediaButton { glyph: (card.player?.isPlaying ?? false) ? "\uf04c" : "\uf04b"; big: true
                  enabledBtn: card.player?.canTogglePlaying ?? false; onClicked: card.player.togglePlaying() }
            MediaButton { glyph: "\uf051"; enabledBtn: card.player?.canGoNext ?? false; onClicked: card.player.next() }
        }
    }
}
