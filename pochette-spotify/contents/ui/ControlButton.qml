import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Bouton rond à icône blanche.
Item {
    id: button

    required property string iconName
    required property string label
    required property real size
    // Bouton à deux états : vert quand il est actif, blanc atténué sinon.
    property bool toggle: false
    property bool active: false

    signal clicked()

    Layout.preferredWidth: size
    Layout.preferredHeight: size
    Layout.alignment: Qt.AlignVCenter
    opacity: enabled ? 1 : 0.35

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.checkable: toggle
    Accessible.checked: active
    Accessible.onPressAction: button.clicked()

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "white"
        opacity: mouse.pressed ? 0.35 : hover.hovered ? 0.2 : 0

        Behavior on opacity {
            NumberAnimation { duration: Kirigami.Units.shortDuration }
        }
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: parent.width * (button.toggle ? 0.8 : 0.65)
        height: width
        source: button.iconName
        isMask: true
        color: button.active ? "#1ed760" : "white"
        opacity: button.toggle && !button.active ? 0.7 : 1
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        onClicked: button.clicked()
    }
}
