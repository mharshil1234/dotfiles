import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts

/** A page that slides over the control center: back button, title, on/off switch, scrolling content. */
Rectangle {
    id: root
    required property string title
    property bool on
    property bool busy // spinner next to the title
    property string offText
    property bool show: false // set by SidebarRightContent's ToggleDialog
    default property alias content: column.data
    signal dismiss()
    signal toggled()
    signal openSettings()

    radius: 28
    color: Ui.background
    border.width: 1
    border.color: Ui.outline
    clip: true
    opacity: show ? 1 : 0
    visible: opacity > 0
    transform: Translate { x: (1 - root.opacity) * 40 }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Keys.onEscapePressed: event => { root.dismiss(); event.accepted = true; }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: event => event.accepted = true } // nothing gets through to the panel below

    RowLayout {
        id: header
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        height: 40
        spacing: 10
        RoundButton { icon: "arrow_back"; onClicked: root.dismiss() }
        IslandText { text: root.title; font.pixelSize: Appearance.font.pixelSize.larger; font.weight: Font.Bold; font.family: Appearance.font.family.title }
        IslandIcon {
            visible: root.busy && root.on
            text: "progress_activity"
            color: Ui.dim
            RotationAnimation on rotation { running: root.busy && root.on && root.visible; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
        }
        Item { Layout.fillWidth: true }
        MouseArea { // switch
            implicitWidth: 52
            implicitHeight: 30
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled()
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: root.on ? Ui.blue : Ui.track
                Behavior on color { ColorAnimation { duration: 160 } }
                Rectangle {
                    x: root.on ? parent.width - width - 3 : 3
                    y: 3; width: 24; height: 24; radius: 12
                    color: "#ffffff"
                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
    StyledFlickable {
        anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: footer.top; margins: 16; topMargin: 14; bottomMargin: 12 }
        visible: root.on
        clip: true
        contentHeight: column.implicitHeight
        ColumnLayout { id: column; width: parent.width; spacing: 6 }
    }
    IslandText { anchors.centerIn: parent; visible: !root.on; text: root.offText; color: Ui.dim }
    RoundButton {
        id: footer
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
        size: 40
        icon: "tune"
        label: Translation.tr("More settings")
        onClicked: root.openSettings()
    }
}
