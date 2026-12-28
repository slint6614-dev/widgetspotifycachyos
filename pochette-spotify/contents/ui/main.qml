import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
// API privée de Plasma, la même que celle du widget « Lecteur multimédia » officiel.
import org.kde.plasma.private.mpris as Mpris

PlasmoidItem {
    id: root

    // Lecteur Spotify, ou null quand Spotify est fermé.
    property QtObject player: null
    readonly property bool editMode: Plasmoid.containment?.corona?.editMode ?? false

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    function isSpotify(candidate): bool {
        return [candidate?.identity, candidate?.desktopEntry]
            .some(name => (name ?? "").toLowerCase().includes("spotify"));
    }

    function findPlayer(): void {
        const containerRole = Qt.UserRole + 1;
        // La ligne 0 est le lecteur « automatique », qui suit n'importe quelle application.
        for (let i = 1; i < mprisModel.rowCount(); ++i) {
            const candidate = mprisModel.data(mprisModel.index(i, 0), containerRole);
            if (isSpotify(candidate)) {
                player = candidate;
                return;
            }
        }
        player = null;
    }

    Component.onCompleted: findPlayer()

    Mpris.Mpris2Model {
        id: mprisModel
    }

    Connections {
        target: mprisModel

        function onRowsInserted() { root.findPlayer(); }
        function onRowsRemoved() { root.findPlayer(); }
        function onModelReset() { root.findPlayer(); }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 5
        Layout.minimumHeight: Kirigami.Units.gridUnit * 5
        Layout.preferredWidth: Kirigami.Units.gridUnit * 14
        Layout.preferredHeight: Kirigami.Units.gridUnit * 14

        Cover {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height)
            height: width
            visible: root.player !== null || root.editMode
            player: root.player
        }
    }
}
