import QtQuick

// On/off switch; the owner changes `on` when it's clicked
MouseArea {
    id: root
    property bool on
    property color tint: Ui.blue
    implicitWidth: 52
    implicitHeight: 30
    cursorShape: Qt.PointingHandCursor
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.on ? root.tint : Ui.track
        Behavior on color { ColorAnimation { duration: 160 } }
        Rectangle {
            x: root.on ? parent.width - width - 3 : 3
            y: 3; width: 24; height: 24; radius: 12
            color: "#ffffff"
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
    }
}
