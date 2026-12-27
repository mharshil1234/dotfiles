import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    id: root
    property bool barOpen: true
    property bool crosshairOpen: false
    property bool sidebarLeftOpen: false
    property bool sidebarRightOpen: false
    property bool mediaControlsOpen: false
    property bool mediaPillHovered: false // custom: hover-to-open media popup (SpotifyPill.qml)
    property bool mediaPopupHovered: false
    property double dndUntil: 0 // custom: Do-not-disturb end time (ms since epoch), 0 = until turned off (StatusIndicators.qml)
    property bool mediaPopupByHover: false // opened by hovering (closes when the pointer leaves), not by click
    property real mediaPillX: -1 // custom: screen x of the island bar's Spotify pill (media popup lines up with it)
    property bool livingIslandVisible: false // custom: the bar's living island shows volume/brightness itself (LivingIsland.qml)
    property real statsPillX: -1 // custom: where the bar leaves room for the stats pill, and its width (StatsIsland.qml)
    property real statsPillWidth: 0
    property real windowPillX: -1 // same for the window pill (WindowIsland.qml)
    property bool osdBrightnessOpen: false
    property bool osdVolumeOpen: false
    property bool oskOpen: false
    property bool overlayOpen: false
    property bool overviewOpen: false
    property bool regionSelectorOpen: false
    property bool searchOpen: false
    property bool screenLocked: false
    property bool screenLockContainsCharacters: false
    property bool screenUnlockFailed: false
    property bool screenTranslatorOpen: false
    property bool sessionOpen: false
    property bool superDown: false
    property bool superReleaseMightTrigger: true
    property bool wallpaperSelectorOpen: false
    property bool workspaceShowNumbers: false

    onSidebarRightOpenChanged: {
        if (GlobalStates.sidebarRightOpen) {
            Notifications.timeoutAll();
            Notifications.markAllRead();
        }
    }

    GlobalShortcut {
        name: "workspaceNumber"
        description: "Hold to show workspace numbers, release to show icons"

        onPressed: {
            root.superDown = true
        }
        onReleased: {
            root.superDown = false
        }
    }
}