import qs.services
import qs.modules.common
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts

// Thick slider: drag or scroll anywhere on it; the icon is a button when iconClickable
Item {
    id: root
    required property string icon
    required property real value // 0-1
    property bool muted
    property bool iconClickable
    property color trackColor: Ui.tile
    property color fillColor: "#e8e8ed"
    signal moved(real value)
    signal iconClicked()
    Layout.fillWidth: true
    implicitHeight: 46
    readonly property real shown: area.pressed ? area.dragValue : Math.max(0, Math.min(1, value || 0))

    Rectangle {
        id: track
        anchors.fill: parent
        radius: Math.min(18, height / 2)
        color: root.trackColor
        clip: true
        Item { // the fill keeps the track's rounded corners at low values
            width: parent.width * root.shown
            height: parent.height
            clip: true
            Rectangle {
                width: track.width
                height: parent.height
                radius: track.radius
                color: root.muted ? Ui.faint : root.fillColor
            }
            Behavior on width { enabled: !area.pressed; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }
    }
    MouseArea {
        id: area
        property real dragValue
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function update(x) { dragValue = Math.max(0, Math.min(1, x / width)); root.moved(dragValue); }
        onPressed: event => update(event.x)
        onPositionChanged: event => update(event.x)
        onWheel: event => root.moved(Math.max(0, Math.min(1, root.shown + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
    IslandIcon {
        anchors { left: parent.left; leftMargin: 15; verticalCenter: parent.verticalCenter }
        text: root.icon
        iconSize: 21
        color: root.shown * root.width > 30 ? "#000000" : Ui.text
        MouseArea { anchors { fill: parent; margins: -12 } enabled: root.iconClickable; visible: enabled; cursorShape: Qt.PointingHandCursor; onClicked: root.iconClicked() }
    }
    IslandText {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        text: root.muted ? Translation.tr("Muted") : `${Math.round(root.shown * 100)}%`
        font.weight: Font.Medium
        font.features: { "tnum": 1 }
        color: root.shown * root.width > root.width - 34 ? "#000000" : Ui.dim
    }
}
