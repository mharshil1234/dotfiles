import qs.modules.common
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts

// Wi-Fi / Bluetooth: the round icon switches it on and off, the rest opens the list
Rectangle {
    id: root
    required property string icon
    required property string label
    required property string status
    property bool active
    signal toggle()
    signal open()
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 64
    radius: 22
    color: area.containsMouse ? Ui.tileHover : Ui.tile
    Behavior on color { ColorAnimation { duration: 140 } }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open() }
    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
        spacing: 10
        RoundButton {
            icon: root.icon
            size: 40
            iconSize: 21
            color: root.active ? Ui.blue : Ui.track
            colorHover: root.active ? Qt.lighter(Ui.blue, 1.12) : "#48484a"
            tint: root.active ? "#000000" : Ui.text
            onClicked: root.toggle()
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            IslandText { Layout.fillWidth: true; text: root.label; font.weight: Font.DemiBold }
            IslandText { Layout.fillWidth: true; text: root.status; color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller }
        }
        IslandIcon { text: "chevron_right"; color: Ui.dim }
    }
}
