pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

/**
 * Custom: the current window, in the living island's black style.
 * Hover opens a card with window actions and every open window (click: go there, x: close it).
 */
Item {
    id: root
    property HyprlandMonitor monitor
    readonly property real pillHeight: 34
    readonly property real maxPillWidth: 340 // stays clear of the living island at its widest
    readonly property real cardWidth: 380
    readonly property real maxListHeight: 8 * 46
    readonly property color colDim: "#98989f"
    readonly property color colTile: "#1c1c1e"
    readonly property color colTrack: "#3a3a3c"

    // ── Data ────────────────────────────────────────────────────────────
    property var windows: HyprlandData.windowList.filter(w => w.mapped !== false && w.class !== "")
        .sort((a, b) => order(a) - order(b) || a.at[0] - b.at[0] || a.at[1] - b.at[1])
    function order(w) { return w.workspace.id > 0 ? w.workspace.id : 1000; } // scratchpad last
    readonly property int workspace: monitor?.activeWorkspace?.id ?? 1
    readonly property var here: windows.filter(w => w.workspace.id === workspace)
    readonly property var current: windows.find(w => w.focusHistoryID === 0 && (w.workspace.id === workspace || w.workspace.id < 0))
        ?? here.reduce((best, w) => !best || w.focusHistoryID < best.focusHistoryID ? w : best, null)
    readonly property string liveTitle: current?.focusHistoryID === 0 && ToplevelManager.activeToplevel?.appId === current.class ? ToplevelManager.activeToplevel.title : current?.title ?? ""

    function appName(w) { DesktopEntries.applications.values; return DesktopEntries.heuristicLookup(w?.class ?? "")?.name ?? w?.class ?? ""; }
    function icon(w) { return Quickshell.iconPath(AppSearch.guessIcon(w?.class ?? ""), "application-x-executable"); }
    function tidy(title, w) { // the icon already says which app it is
        const app = appName(w);
        for (const end of [` - ${app}`, ` — ${app}`, ` – ${app}`]) if (title.endsWith(end)) return title.slice(0, -end.length);
        return title || app;
    }
    function act(what, w, args = "") { if (w) Hyprland.dispatch(`hl.dsp.${what}({${args}window = "address:${w.address}"})`); }

    // ── Open / closed ───────────────────────────────────────────────────
    property bool hoverOpen: false
    readonly property bool expanded: hoverOpen
    HoverHandler { id: hover }
    Timer { interval: 100; running: hover.hovered && !root.expanded; onTriggered: root.hoverOpen = true }
    Timer { interval: 130; running: !hover.hovered && root.hoverOpen; onTriggered: root.hoverOpen = false }
    property real open: expanded ? 1 : 0
    Behavior on open {
        NumberAnimation {
            duration: root.expanded ? 340 : 170
            easing.type: root.expanded ? Easing.OutBack : Easing.OutCubic
            easing.overshoot: 1.15
        }
    }
    property real pillWidth: Math.min(maxPillWidth, pill.implicitWidth + 24)
    Behavior on pillWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    width: pillWidth + (cardWidth - pillWidth) * open
    height: pillHeight + (card.implicitHeight - pillHeight) * open

    RectangularShadow {
        anchors.fill: bg
        radius: bg.radius
        blur: 22
        offset: Qt.vector2d(0, 3)
        color: "#80000000"
        opacity: Math.min(1, 0.4 + root.open)
    }
    Rectangle {
        id: bg
        anchors.fill: parent
        color: "#000000"
        radius: root.pillHeight / 2 + 9 * Math.min(1, root.open)
        border.width: 1
        border.color: "#232326"
    }

    // ── Pill ────────────────────────────────────────────────────────────
    MouseArea { // scrolling still changes the brightness, as on the rest of this side
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: root.pillHeight
        onWheel: event => event.angleDelta.y > 0 ? Brightness.increaseBrightness() : Brightness.decreaseBrightness()
    }
    RowLayout {
        id: pill
        x: 10
        height: root.pillHeight
        spacing: 8
        opacity: Math.max(0, 1 - root.open * 2.5)
        visible: opacity > 0
        IconImage { visible: !!root.current; implicitSize: 20; source: root.current ? root.icon(root.current) : "" }
        IslandIcon { visible: !root.current; text: "desktop_windows" }
        IslandText {
            Layout.maximumWidth: root.maxPillWidth - 24 - 28 - (more.visible ? more.implicitWidth + 8 : 0)
            text: root.current ? root.tidy(root.liveTitle, root.current) : Translation.tr("Desktop")
            textFormat: Text.PlainText
            font.weight: Font.Medium
        }
        IslandText { id: more; visible: root.here.length > 1; text: `+${root.here.length - 1}`; color: root.colDim; font.weight: Font.Medium } // others on this workspace
    }

    // ── Card ────────────────────────────────────────────────────────────
    component Action: MouseArea {
        id: action
        required property string icon
        required property string label
        property color tint: "#ffffff"
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 54
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        scale: pressed ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
        Rectangle { anchors.fill: parent; radius: 16; color: action.containsMouse ? "#2c2c2e" : root.colTile; Behavior on color { ColorAnimation { duration: 140 } } }
        Column {
            anchors.centerIn: parent
            spacing: 1
            IslandIcon { anchors.horizontalCenter: parent.horizontalCenter; text: action.icon; iconSize: 19; color: action.tint }
            IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: action.label; font.pixelSize: Appearance.font.pixelSize.smallest; font.weight: Font.Medium; color: root.colDim }
        }
    }
    Item {
        anchors.fill: parent
        clip: true
        opacity: Math.max(0, Math.min(1, root.open * 1.6 - 0.6))
        visible: opacity > 0
        ColumnLayout {
            id: card
            x: 14
            width: root.cardWidth - 28
            spacing: 10
            Item { implicitHeight: 4 }
            RowLayout { // current window
                spacing: 12
                Layout.leftMargin: 4
                IconImage { visible: !!root.current; implicitSize: 38; source: root.current ? root.icon(root.current) : "" }
                IslandIcon { visible: !root.current; text: "desktop_windows"; iconSize: 30 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IslandText { Layout.fillWidth: true; text: root.current ? root.tidy(root.liveTitle, root.current) : Translation.tr("Desktop"); textFormat: Text.PlainText; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2 }
                    IslandText { Layout.fillWidth: true; text: root.current ? root.appName(root.current) : Translation.tr("Workspace %1 is empty").arg(root.workspace); color: root.colDim; font.pixelSize: Appearance.font.pixelSize.smaller }
                }
            }
            RowLayout {
                visible: !!root.current
                spacing: 8
                Action { icon: root.current?.floating ? "dashboard" : "picture_in_picture"; label: root.current?.floating ? Translation.tr("Tile") : Translation.tr("Float"); onClicked: root.act("window.float", root.current, `action = "toggle", `) }
                Action { readonly property bool on: root.current?.fullscreen === 1; icon: on ? "collapse_content" : "expand_content"; label: on ? Translation.tr("Restore") : Translation.tr("Maximize"); onClicked: root.act("window.fullscreen", root.current, `mode = "maximized", action = "toggle", `) }
                Action { icon: "fullscreen"; label: Translation.tr("Fullscreen"); onClicked: root.act("window.fullscreen", root.current, `mode = "fullscreen", action = "toggle", `) }
                Action { icon: "close"; label: Translation.tr("Close"); tint: "#ff5d55"; onClicked: root.act("window.close", root.current) }
            }
            IslandText { visible: root.windows.length > 0; Layout.leftMargin: 4; text: Translation.tr("Open windows"); color: root.colDim; font.pixelSize: Appearance.font.pixelSize.smaller; font.weight: Font.DemiBold }
            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(root.maxListHeight, root.windows.length * 46 - 4)
                visible: root.windows.length > 0
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: root.windows; objectProp: "address" }
                delegate: MouseArea {
                    id: row
                    required property var modelData
                    readonly property bool isCurrent: modelData.address === root.current?.address
                    width: ListView.view.width
                    height: 42
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: event => {
                        if (event.button === Qt.MiddleButton) return root.act("window.close", modelData);
                        root.act("focus", modelData);
                        root.hoverOpen = false;
                    }
                    Rectangle { anchors.fill: parent; radius: 14; color: rowHover.hovered ? "#2c2c2e" : row.isCurrent ? root.colTile : "transparent"; Behavior on color { ColorAnimation { duration: 120 } } }
                    HoverHandler { id: rowHover }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        spacing: 10
                        IconImage { implicitSize: 22; source: root.icon(row.modelData) }
                        IslandText { Layout.fillWidth: true; text: root.tidy(row.modelData.title, row.modelData); textFormat: Text.PlainText; font.weight: row.isCurrent ? Font.DemiBold : Font.Normal }
                        Rectangle { // workspace number, or close while hovered
                            implicitWidth: 22; implicitHeight: 22; radius: 11
                            color: closer.containsMouse ? "#ff5d55" : root.colTrack
                            IslandText { anchors.centerIn: parent; visible: !rowHover.hovered && row.modelData.workspace.id > 0; text: row.modelData.workspace.id; font.pixelSize: Appearance.font.pixelSize.smallest; font.weight: Font.DemiBold }
                            IslandIcon { anchors.centerIn: parent; visible: rowHover.hovered || row.modelData.workspace.id < 0; text: rowHover.hovered ? "close" : "inventory_2"; iconSize: 14; color: closer.containsMouse ? "#000000" : "#ffffff" }
                            MouseArea { id: closer; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.act("window.close", row.modelData) }
                        }
                    }
                }
            }
            Item { implicitHeight: 2 }
        }
    }
}
