import qs
import qs.modules.common
import qs.modules.ii.sidebarRight.control
import qs.services
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: notificationPopup

    PanelWindow {
        id: root
        visible: (Notifications.popupList.length > 0) && !GlobalStates.screenLocked
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

        WlrLayershell.namespace: "quickshell:notificationPopup"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusiveZone: 0

        anchors {
            top: true
            right: true
            bottom: true
        }

        mask: Region {
            item: listview.contentItem
        }

        color: "transparent"
        implicitWidth: Appearance.sizes.notificationPopupWidth

        // Custom: black cards, the same ones as in the sidebar
        ListView {
            id: listview
            anchors {
                fill: parent
                leftMargin: Appearance.sizes.elevationMargin
                rightMargin: Appearance.sizes.elevationMargin
                topMargin: 6
            }
            spacing: 8
            interactive: contentHeight > height
            model: ScriptModel { values: Notifications.popupAppNameList }
            delegate: NotificationCard {
                required property string modelData
                readonly property var live: Notifications.popupGroupsByAppName[modelData]
                property var held // keeps the text while it slides away
                onLiveChanged: if (live) held = live
                Component.onCompleted: if (live) held = live
                width: ListView.view.width
                popup: true
                group: held
            }
            add: Transition { NumberAnimation { property: "x"; from: 420; to: 0; duration: 320; easing.type: Easing.OutCubic } }
            remove: Transition { NumberAnimation { property: "x"; to: 420; duration: 220; easing.type: Easing.InCubic } }
            displaced: Transition { NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic } }
        }
    }
}
