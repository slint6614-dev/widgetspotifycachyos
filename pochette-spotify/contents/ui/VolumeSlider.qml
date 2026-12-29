import QtQuick
import org.kde.kirigami as Kirigami

// Icône haut-parleur + barre de volume. Émet moved(), ne modifie pas value elle-même.
Item {
    id: slider

    required property real value
    // Lues par les lecteurs d'écran.
    readonly property real minimumValue: 0
    readonly property real maximumValue: 1
    readonly property real stepSize: 0.05
    readonly property alias pressed: mouse.pressed

    signal moved(real value)

    opacity: enabled ? 1 : 0.35

    Accessible.role: Accessible.Slider
    Accessible.name: "Volume"
    Accessible.onIncreaseAction: slider.moved(value + 0.05)
    Accessible.onDecreaseAction: slider.moved(value - 0.05)

    Kirigami.Icon {
        id: icon

        anchors.verticalCenter: parent.verticalCenter
        width: parent.height
        height: width
        source: slider.value <= 0.005 ? "audio-volume-muted"
            : slider.value < 0.34 ? "audio-volume-low"
            : slider.value < 0.67 ? "audio-volume-medium" : "audio-volume-high"
        isMask: true
        color: "white"
    }

    Item {
        id: track

        readonly property real handleSize: slider.height * 0.6
        readonly property real position: Math.max(0, Math.min(1, slider.value)) * (width - handleSize)

        anchors {
            left: icon.right
            leftMargin: slider.height * 0.5
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Math.max(2, slider.height * 0.18)
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.3)
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: track.position + track.handleSize / 2
            height: Math.max(2, slider.height * 0.18)
            radius: height / 2
            color: "white"
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: track.position
            width: track.handleSize
            height: width
            radius: width / 2
            color: "white"
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onPressed: event => move(event.x)
            onPositionChanged: event => move(event.x)

            function move(x: real): void {
                const ratio = (x - track.handleSize / 2) / (track.width - track.handleSize);
                slider.moved(Math.max(0, Math.min(1, ratio)));
            }
        }
    }
}
