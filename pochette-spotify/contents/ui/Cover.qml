import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.mpris as Mpris

// Carré : pochette seule au repos, voile + titre + commandes au survol.
Item {
    id: cover

    property QtObject player: null

    readonly property url artUrl: player?.artUrl ?? ""
    readonly property bool playing: player?.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool canPlay: player?.canPlay ?? false
    readonly property bool canPause: player?.canPause ?? false

    // Versions de la pochette à essayer, de la plus grande à l'URL d'origine.
    // ab67616d000082c1 n'est pas documenté : il peut manquer pour certains albums.
    readonly property list<string> artCandidates: {
        const original = artUrl.toString();
        const prefix = /ab67616d0000(1e02|4851|b273)/;
        if (!original.includes("i.scdn.co") || !prefix.test(original)) {
            return [original];
        }
        return [original.replace(prefix, "ab67616d000082c1"),
                original.replace(prefix, "ab67616d0000b273"),
                original];
    }

    // Volume : d'abord celui de Spotify (MPRIS). S'il ignore la demande, on passe
    // à son flux audio PipeWire/PulseAudio, jamais au volume général.
    property bool useStream: false
    property real requestedVolume: -1
    readonly property bool canSetVolume: useStream ? (stream.item?.available ?? false) : (player?.canControl ?? false)
    readonly property real volume: requestedVolume >= 0 ? requestedVolume
        : Math.min(1, useStream ? (stream.item?.volume ?? 0) : (player?.volume ?? 0))

    function setVolume(value: real): void {
        if (!canSetVolume) {
            return;
        }
        requestedVolume = Math.max(0, Math.min(1, value));
        if (useStream) {
            stream.item.setVolume(requestedVolume);
        } else {
            player.volume = requestedVolume;
        }
        volumeCheck.restart();
    }

    onPlayerChanged: {
        useStream = false;
        requestedVolume = -1;
        volumeCheck.stop();
    }

    Timer {
        id: volumeCheck

        interval: 700
        onTriggered: {
            const ignored = Math.abs((cover.player?.volume ?? 0) - cover.requestedVolume) > 0.02;
            if (!cover.useStream && ignored && stream.item?.available) {
                cover.useStream = true;
                stream.item.setVolume(cover.requestedVolume);
                restart();
                return;
            }
            cover.requestedVolume = -1;
        }
    }

    // Chargé à part : si le module audio de Plasma manque, le reste du widget fonctionne.
    Loader {
        id: stream
        active: cover.player !== null
        source: "SpotifyStream.qml"
    }

    HoverHandler {
        id: hover
    }

    WheelHandler {
        property real pending: 0

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            pending += event.angleDelta.y;
            const steps = Math.trunc(pending / 120);
            if (steps !== 0) {
                pending -= steps * 120;
                cover.setVolume((Math.round(cover.volume * 20) + steps) / 20);
            }
        }
    }

    // La pochette, découpée avec des coins arrondis.
    Item {
        anchors.fill: parent

        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: roundedMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            anchors.fill: parent
            color: "#282828"
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: parent.width * 0.4
            height: width
            source: "media-album-cover"
            fallback: "audio-x-generic"
            isMask: true
            color: "#b3b3b3"
            visible: image.status !== Image.Ready
        }

        // Charge la nouvelle pochette en coulisse : l'ancienne reste affichée
        // en attendant, ce qui évite un clignotement à chaque changement de titre.
        Image {
            id: loader

            readonly property list<string> candidates: cover.artCandidates
            property int attempt: 0

            visible: false
            asynchronous: true
            source: candidates[attempt] ?? ""
            onCandidatesChanged: attempt = 0
            // Différé : une pochette déjà en cache reste « Ready » sans émettre
            // statusChanged, il faut donc aussi réagir au changement de source.
            onSourceChanged: Qt.callLater(show)
            onStatusChanged: Qt.callLater(show)

            function show(): void {
                if (status === Image.Error && attempt < candidates.length - 1) {
                    ++attempt;
                } else if (status !== Image.Loading) {
                    image.source = status === Image.Ready ? source : "";
                }
            }
        }

        // Toutes les URL ont échoué (réseau coupé ?) : on recommence plus tard.
        // shortcut: sans effet avec une seule URL, à revoir si Spotify quitte i.scdn.co.
        Timer {
            interval: 30000
            running: loader.status === Image.Error && loader.attempt === loader.candidates.length - 1
            onTriggered: loader.attempt = 0
        }

        Image {
            id: image

            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
        }
    }

    Item {
        id: roundedMask

        readonly property real radius: cover.width * 0.05

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            radius: roundedMask.radius
        }
    }

    // Voile, texte et commandes : seule l'opacité de ce conteneur est animée.
    Item {
        id: overlay

        anchors.fill: parent
        opacity: 0
        visible: opacity > 0

        states: State {
            name: "shown"
            when: cover.player !== null && (hover.hovered || volumeSlider.pressed)
            PropertyChanges { overlay.opacity: 1 }
        }
        // Durées fixes : le fondu ne dépend pas de la vitesse d'animation de Plasma.
        transitions: [
            Transition {
                to: "shown"
                NumberAnimation { property: "opacity"; duration: 250; easing.type: Easing.InOutQuad }
            },
            Transition {
                from: "shown"
                NumberAnimation { property: "opacity"; duration: 350; easing.type: Easing.InOutQuad }
            }
        ]

        Rectangle {
            anchors.fill: parent
            radius: roundedMask.radius
            color: Qt.rgba(0, 0, 0, 0.65)
        }

        ColumnLayout {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: cover.width * 0.07
            }
            spacing: cover.width * 0.015

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: cover.player?.track ?? ""
                textFormat: Text.PlainText
                color: "white"
                font.bold: true
                font.pixelSize: Math.max(10, cover.width * 0.08)
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: cover.player?.artist ?? ""
                textFormat: Text.PlainText
                color: "#d9d9d9"
                font.pixelSize: Math.max(9, cover.width * 0.06)
                maximumLineCount: 1
                elide: Text.ElideRight
            }
        }

        ColumnLayout {
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                margins: cover.width * 0.07
            }
            spacing: cover.width * 0.02

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: cover.width * 0.022

                ControlButton {
                    readonly property int status: cover.player?.shuffle ?? Mpris.ShuffleStatus.Unknown

                    iconName: "media-playlist-shuffle"
                    label: "Aléatoire"
                    size: cover.width * 0.13
                    toggle: true
                    active: status === Mpris.ShuffleStatus.On
                    enabled: status !== Mpris.ShuffleStatus.Unknown
                    onClicked: cover.player.shuffle = active ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On
                }

                ControlButton {
                    iconName: "media-skip-backward"
                    label: "Précédent"
                    size: cover.width * 0.15
                    enabled: cover.player?.canGoPrevious ?? false
                    onClicked: cover.player.Previous()
                }

                ControlButton {
                    iconName: cover.playing ? "media-playback-pause" : "media-playback-start"
                    label: cover.playing ? "Pause" : "Lecture"
                    size: cover.width * 0.21
                    // PlayPause() est sans effet si l'un des deux manque.
                    enabled: cover.canPlay && cover.canPause
                    onClicked: cover.player.PlayPause()
                }

                ControlButton {
                    iconName: "media-skip-forward"
                    label: "Suivant"
                    size: cover.width * 0.15
                    enabled: cover.player?.canGoNext ?? false
                    onClicked: cover.player.Next()
                }

                ControlButton {
                    readonly property int status: cover.player?.loopStatus ?? Mpris.LoopStatus.Unknown

                    iconName: status === Mpris.LoopStatus.Track ? "media-playlist-repeat-song" : "media-playlist-repeat"
                    label: status === Mpris.LoopStatus.Track ? "Répéter le titre" : "Répéter"
                    size: cover.width * 0.13
                    toggle: true
                    active: status === Mpris.LoopStatus.Playlist || status === Mpris.LoopStatus.Track
                    enabled: status !== Mpris.LoopStatus.Unknown
                    onClicked: {
                        switch (status) {
                        case Mpris.LoopStatus.Playlist:
                            cover.player.loopStatus = Mpris.LoopStatus.Track;
                            break;
                        case Mpris.LoopStatus.Track:
                            cover.player.loopStatus = Mpris.LoopStatus.None;
                            break;
                        default:
                            cover.player.loopStatus = Mpris.LoopStatus.Playlist;
                        }
                    }
                }
            }

            VolumeSlider {
                id: volumeSlider

                Layout.fillWidth: true
                Layout.preferredHeight: cover.width * 0.09
                enabled: cover.canSetVolume
                value: cover.volume
                onMoved: value => cover.setVolume(value)
            }
        }
    }
}
