import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar
import QtQuick

// Round icon button, or a pill when it has a label
MouseArea {
    id: root
    property string icon
    property string label
    property string tip
    property real size: 36
    property real iconSize: 18
    property color color: Ui.tile
    property color colorHover: Ui.tileHover
    property color tint: Ui.text
    implicitWidth: label === "" ? size : row.implicitWidth + 26
    implicitHeight: size
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    scale: pressed ? 0.93 : 1
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.containsMouse ? root.colorHover : root.color
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        IslandIcon { anchors.verticalCenter: parent.verticalCenter; visible: root.icon !== ""; text: root.icon; iconSize: root.iconSize; color: root.tint }
        IslandText { anchors.verticalCenter: parent.verticalCenter; visible: root.label !== ""; text: root.label; font.weight: Font.Medium; color: root.tint }
    }
    StyledToolTip { text: root.tip; extraVisibleCondition: root.tip !== "" && root.containsMouse; alternativeVisibleCondition: root.tip !== "" && root.containsMouse }
}
