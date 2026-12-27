import qs.modules.common
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts

// One network or device: icon, name, detail, something on the right, extra content below
Rectangle {
    id: root
    required property string icon
    required property string title
    property string detail
    property bool highlighted
    property color highlightColor: Ui.blue
    property bool clickable: true
    property alias side: sideRow.data
    default property alias extra: extraColumn.data
    signal clicked()
    Layout.fillWidth: true
    implicitHeight: rows.implicitHeight + 20
    radius: 20
    color: area.containsMouse && clickable ? Ui.tileHover : Ui.tile
    Behavior on color { ColorAnimation { duration: 140 } }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (root.clickable) root.clicked() }
    ColumnLayout {
        id: rows
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10; leftMargin: 12; rightMargin: 12 }
        spacing: 0
        RowLayout {
            spacing: 12
            Rectangle {
                implicitWidth: 36; implicitHeight: 36; radius: 18
                color: root.highlighted ? root.highlightColor : Ui.track
                IslandIcon { anchors.centerIn: parent; text: root.icon; color: root.highlighted ? "#000000" : Ui.text }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                IslandText { Layout.fillWidth: true; text: root.title; textFormat: Text.PlainText; font.weight: Font.Medium }
                IslandText { Layout.fillWidth: true; visible: text !== ""; text: root.detail; textFormat: Text.PlainText; color: root.highlighted ? root.highlightColor : Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller }
            }
            RowLayout { id: sideRow; spacing: 6 }
        }
        ColumnLayout { id: extraColumn; Layout.fillWidth: true; Layout.topMargin: implicitHeight > 0 ? 10 : 0; spacing: 8 }
    }
}
