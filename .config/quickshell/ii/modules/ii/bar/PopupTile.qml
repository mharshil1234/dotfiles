import qs.modules.common
import QtQuick
import QtQuick.Layouts

// Grey section inside a black bar popup: icon, title, a value on the right, content below
Rectangle {
    id: root
    required property string icon
    required property string title
    property string value
    property color tint: "#ffffff"
    default property alias content: body.data
    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 22
    radius: 16
    color: "#1c1c1e"
    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; topMargin: 11 }
        spacing: 0
        RowLayout {
            spacing: 8
            IslandIcon { text: root.icon; color: root.tint }
            IslandText { Layout.fillWidth: true; text: root.title; font.weight: Font.DemiBold }
            IslandText { text: root.value; color: "#98989f"; font.features: { "tnum": 1 } }
        }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            Layout.topMargin: implicitHeight > 0 ? 6 : 0 // not "visible": an invisible layout never gets a height
            spacing: 4
        }
    }
}
