import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts

// Small on/off tile; right-click opens its options when it has any
MouseArea {
    id: root
    required property string icon
    required property string label
    property string tip
    property bool active
    property color tint: Ui.text
    signal options()
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 62
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    signal activated()
    onClicked: event => event.button === Qt.RightButton ? root.options() : root.activated()
    scale: pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: root.active ? root.tint : root.containsMouse ? Ui.tileHover : Ui.tile
        Behavior on color { ColorAnimation { duration: 160 } }
    }
    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 8
        spacing: 2
        IslandIcon { Layout.alignment: Qt.AlignHCenter; text: root.icon; iconSize: 21; color: root.active ? "#000000" : Ui.text }
        IslandText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.label
            font.pixelSize: Appearance.font.pixelSize.smallest
            font.weight: Font.Medium
            color: root.active ? "#000000" : Ui.dim
        }
    }
    StyledToolTip { text: root.tip; extraVisibleCondition: root.tip !== "" && root.containsMouse; alternativeVisibleCondition: root.tip !== "" && root.containsMouse }
}
