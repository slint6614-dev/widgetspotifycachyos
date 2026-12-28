import QtQuick
import QtQml.Models
import org.kde.plasma.private.volume as Audio

// Flux audio de l'application Spotify dans PipeWire/PulseAudio (API privée de Plasma).
Item {
    id: root

    // Valeur PulseAudio correspondant à 100 % (PA_VOLUME_NORM).
    readonly property int normalVolume: 65536
    property list<QtObject> streams: []
    readonly property bool available: streams.length > 0
    readonly property real volume: available ? streams[0].volume / normalVolume : 0

    function setVolume(value: real): void {
        for (const stream of streams) {
            stream.volume = Math.round(value * normalVolume);
        }
    }

    function isSpotify(stream): bool {
        return [stream?.client?.name, stream?.properties?.["application.name"], stream?.properties?.["application.process.binary"]]
            .some(name => (name ?? "").toLowerCase().includes("spotify"));
    }

    function refresh(): void {
        const found = [];
        for (let i = 0; i < instantiator.count; ++i) {
            const stream = instantiator.objectAt(i)?.stream ?? null;
            if (isSpotify(stream)) {
                found.push(stream);
            }
        }
        streams = found;
    }

    Instantiator {
        id: instantiator

        model: Audio.SinkInputModel {}
        delegate: QtObject {
            required property var model
            readonly property QtObject stream: model.PulseObject
            // Le client peut arriver après le flux.
            readonly property string clientName: stream?.client?.name ?? ""
            onClientNameChanged: Qt.callLater(root.refresh)
        }
        onObjectAdded: Qt.callLater(root.refresh)
        onObjectRemoved: Qt.callLater(root.refresh)
    }
}
