pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

/**
 * One app's notifications. Identical ones are shown once with a count.
 * Used in the sidebar and, with popup: true, for the pop-ups.
 * Click: open/close. Swipe sideways, middle-click or the x: dismiss.
 */
Item {
    id: root
    required property var group
    property bool expanded: false
    property bool popup: false
    readonly property bool urgent: list.some(n => n.urgency === NotificationUrgency.Critical.toString())
    readonly property int maxShown: 20
    readonly property var list: group?.notifications ?? []
    readonly property var latest: list[list.length - 1]
    readonly property var entries: { // newest first, identical ones merged
        const seen = new Map();
        for (let i = list.length - 1; i >= 0; i--) {
            const n = list[i], key = `${n.summary}\n${n.body}`;
            if (seen.has(key)) seen.get(key).ids.push(n.notificationId);
            else seen.set(key, { newest: n, ids: [n.notificationId] });
        }
        return [...seen.values()];
    }
    readonly property bool canExpand: entries.length > 1 || (latest?.body ?? "") !== "" || (latest?.actions?.length ?? 0) > 0 || expanded
    function clean(n) { return NotificationUtils.processNotificationBody(n?.body ?? "", n?.appName || n?.summary || "").replace(/<img[^>]*>/gi, "").trim().replace(/\n+/g, "<br/>"); }
    function dismiss(direction) { slide.to = direction * (width + 30); slide.start(); }

    implicitHeight: box.implicitHeight
    clip: !popup
    opacity: 1 - Math.min(0.8, Math.abs(box.x) / width)

    component Actions: Flow {
        id: actions
        required property var notif
        readonly property int buttonCount: notif?.actions?.length ?? 0
        Layout.fillWidth: true
        Layout.topMargin: 4
        visible: buttonCount > 0
        spacing: 6
        Repeater {
            model: actions.notif?.actions ?? []
            delegate: RoundButton {
                required property var modelData
                size: 28
                label: modelData.text || Translation.tr("Open")
                color: Ui.track
                colorHover: "#48484a"
                onClicked: Notifications.attemptInvokeAction(actions.notif.notificationId, modelData.identifier)
            }
        }
    }

    NumberAnimation { id: slide; target: box; property: "x"; duration: 200; easing.type: Easing.OutCubic; onFinished: if (to !== 0) Notifications.discardNotifications(root.list.map(n => n.notificationId)) }
    DragHandler {
        target: box
        yAxis.enabled: false
        onActiveChanged: {
            if (active) return;
            if (Math.abs(box.x) > 90) root.dismiss(Math.sign(box.x));
            else { slide.to = 0; slide.start(); }
        }
    }

    StyledRectangularShadow { target: box; visible: root.popup }
    Rectangle {
        id: box
        width: parent.width
        implicitHeight: content.implicitHeight + 24
        radius: 22
        color: root.popup ? Ui.background : hover.hovered && root.canExpand && !root.expanded ? "#232326" : Ui.tile
        border.width: root.popup ? 1 : 0
        border.color: root.urgent ? Ui.red : Ui.outline
        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on implicitHeight { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        clip: true
        HoverHandler {
            id: hover
            onHoveredChanged: { // a pop-up stays while the mouse is on it
                if (!root.popup) return;
                root.list.forEach(n => hovered ? Notifications.cancelTimeout(n.notificationId) : Notifications.timeoutNotification(n.notificationId));
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: root.canExpand ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: event => {
                if (event.button === Qt.MiddleButton) root.dismiss(1);
                else if (root.canExpand) root.expanded = !root.expanded;
            }
        }

        RowLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; leftMargin: 14; rightMargin: 14 }
            spacing: 12
            NotificationAppIcon {
                Layout.alignment: Qt.AlignTop
                implicitSize: 36
                appIcon: root.group?.appIcon ?? ""
                image: root.entries.length > 1 ? "" : root.latest?.image ?? ""
                summary: root.latest?.summary ?? ""
                color: Ui.track
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout { // app, time, count or close
                    spacing: 6
                    Layout.preferredHeight: 20
                    IslandText { Layout.fillWidth: true; text: root.group?.appName ?? ""; color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller; font.weight: Font.Medium }
                    IslandText { text: DateTime.time ? NotificationUtils.getFriendlyNotifTimeString(root.group?.time) : ""; color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller }
                    Rectangle {
                        visible: root.list.length > 1 && !hover.hovered
                        implicitWidth: Math.max(20, count.implicitWidth + 12)
                        implicitHeight: 20
                        radius: 10
                        color: Ui.track
                        IslandText { id: count; anchors.centerIn: parent; text: root.list.length; font.pixelSize: Appearance.font.pixelSize.smallest; font.weight: Font.DemiBold }
                    }
                    RoundButton { visible: hover.hovered; size: 20; iconSize: 14; icon: "close"; color: Ui.track; colorHover: "#58585c"; onClicked: root.dismiss(1) }
                }
                IslandText { visible: !root.expanded; Layout.fillWidth: true; text: root.latest?.summary ?? ""; font.weight: Font.DemiBold }
                IslandText {
                    id: latestBody
                    visible: !root.expanded && text !== ""
                    Layout.fillWidth: true
                    text: root.clean(root.latest)
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    color: Ui.dim
                }
                IslandText {
                    visible: !root.expanded && root.entries.length > 1
                    text: Translation.tr("%1 more").arg(root.entries.length - 1)
                    color: Ui.blue
                    font.pixelSize: Appearance.font.pixelSize.smaller
                }

                Actions { visible: root.popup && !root.expanded && buttonCount > 0; notif: root.latest }

                Repeater { // opened: every different notification
                    model: root.expanded ? root.entries.slice(0, root.maxShown) : []
                    delegate: ColumnLayout {
                        id: entry
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        HoverHandler { id: entryHover }
                        spacing: 2
                        Rectangle { visible: entry.index > 0; Layout.fillWidth: true; Layout.topMargin: 6; Layout.bottomMargin: 4; implicitHeight: 1; color: Ui.track }
                        RowLayout {
                            spacing: 6
                            IslandText { Layout.fillWidth: true; text: entry.modelData.newest?.summary ?? ""; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2 }
                            IslandText { visible: entry.modelData.ids.length > 1; text: `×${entry.modelData.ids.length}`; color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller }
                            IslandText { visible: root.entries.length > 1; text: NotificationUtils.getFriendlyNotifTimeString(entry.modelData.newest?.time); color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller }
                            RoundButton {
                                id: copy
                                property bool done
                                visible: entryHover.hovered && (entry.modelData.newest?.body ?? "") !== ""
                                size: 20; iconSize: 13
                                icon: done ? "check" : "content_copy"
                                color: "transparent"; colorHover: Ui.track; tint: Ui.dim
                                onClicked: { Quickshell.clipboardText = entry.modelData.newest.body; done = true; copied.restart(); }
                                Timer { id: copied; interval: 1500; onTriggered: copy.done = false }
                            }
                            RoundButton { visible: root.entries.length > 1; size: 20; iconSize: 13; icon: "close"; color: "transparent"; colorHover: Ui.track; tint: Ui.dim; onClicked: Notifications.discardNotifications(entry.modelData.ids) }
                        }
                        IslandText {
                            visible: text !== ""
                            Layout.fillWidth: true
                            text: root.clean(entry.modelData.newest)
                            textFormat: Text.StyledText
                            linkColor: Ui.blue
                            wrapMode: Text.Wrap
                            maximumLineCount: 12
                            color: Ui.dim
                            onLinkActivated: link => { Qt.openUrlExternally(link); GlobalStates.sidebarRightOpen = false; }
                            PointingHandLinkHover {}
                        }
                        Actions { notif: entry.modelData.newest }
                    }
                }
                IslandText { visible: root.expanded && root.entries.length > root.maxShown; Layout.topMargin: 6; text: Translation.tr("and %1 older").arg(root.entries.length - root.maxShown); color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller }
            }
        }
    }
}
