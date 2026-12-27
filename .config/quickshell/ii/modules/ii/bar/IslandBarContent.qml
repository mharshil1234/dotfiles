pragma ComponentBehavior: Bound
import qs.modules.ii.bar.weather
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Custom "Islands" bar: floating translucent islands instead of a full-width strip.
 * Left half: scroll = brightness, click empty space = left sidebar.
 * Right half: scroll = volume, click empty space = right sidebar.
 * To go back to the stock bar, change `IslandBarContent {` back to `BarContent {` in Bar.qml.
 */
Item {
    id: root

    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    readonly property real islandHeight: 34
    readonly property real gap: 8
    readonly property real edge: 10
    // Solid black in light and dark mode, like the living island
    readonly property color colIsland: "#000000"
    readonly property color colIslandBorder: "#232326"
    readonly property color colDivider: "#3a3a3c"
    readonly property color colText: "#ffffff"
    readonly property color colAccent: Appearance.m3colors.darkmode ? Appearance.colors.colPrimary : Appearance.colors.colPrimaryContainer

    // ── Shared island look ──────────────────────────────────────────────
    component Island: Item {
        id: island
        default property alias content: inner.data
        property real padding: 12
        property alias radius: bg.radius
        implicitHeight: root.islandHeight
        implicitWidth: inner.childrenRect.width + padding * 2
        Layout.alignment: Qt.AlignVCenter

        StyledRectangularShadow { target: bg; opacity: 0.6 }
        Rectangle {
            id: bg
            anchors.fill: parent
            radius: height / 2
            color: root.colIsland
            border.width: 1
            border.color: root.colIslandBorder
        }
        Item {
            id: inner
            anchors.fill: parent
            anchors.leftMargin: island.padding
            anchors.rightMargin: island.padding
        }
        // No width animation here: contents animate themselves, so the island always hugs them exactly
    }

    // ── Full-width background strip, 82% opaque (same as kitty) ─────────────────────────
    Rectangle {
        anchors.fill: parent
        color: ColorUtils.transparentize(Appearance.m3colors.m3background, 0.18)
    }

    // ── Left half: launcher + window, resources ─────────────────────────
    FocusedScrollMouseArea {
        id: leftArea
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left; right: parent.horizontalCenter }
        onScrollDown: Brightness.decreaseBrightness()
        onScrollUp: Brightness.increaseBrightness()
        onMovedAway: GlobalStates.osdBrightnessOpen = false
        onPressed: event => {
            if (event.button === Qt.LeftButton)
                GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen;
        }

        ScrollHint {
            reveal: leftArea.hovered
            icon: "light_mode"
            tooltipText: Translation.tr("Scroll to change brightness")
            side: "left"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        RowLayout {
            anchors { left: parent.left; leftMargin: root.edge; verticalCenter: parent.verticalCenter }
            spacing: root.gap

            // Launcher
            Island {
                padding: 4
                LeftSidebarButton {
                    anchors.verticalCenter: parent.verticalCenter
                    colBackground: "transparent"
                    colBackgroundHover: "#2c2c2e"
                    colRipple: "#48484a"
                    iconColor: root.colText
                }
            }

            // Resources: room for the stats pill, which is its own window (StatsIsland.qml, opened from Bar.qml)
            Item {
                id: statsSpace
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: GlobalStates.statsPillWidth
                implicitHeight: root.islandHeight
                Binding { target: GlobalStates; property: "statsPillX"; value: root.edge + statsSpace.x }
            }

            // Current window: also its own window (WindowIsland.qml). Last, so its changing width moves nothing
            Item {
                id: windowSpace
                Binding { target: GlobalStates; property: "windowPillX"; value: root.edge + windowSpace.x }
            }
        }
    }

    // The center (workspaces + living island) is its own window: LivingIsland.qml, opened from Bar.qml

    // ── Right half: tools, status, battery + clock ─────────────
    FocusedScrollMouseArea {
        id: rightArea
        anchors { top: parent.top; bottom: parent.bottom; left: parent.horizontalCenter; right: parent.right }
        onScrollDown: Audio.decrementVolume()
        onScrollUp: Audio.incrementVolume()
        onMovedAway: GlobalStates.osdVolumeOpen = false
        onPressed: event => {
            if (event.button === Qt.LeftButton)
                GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen;
        }

        ScrollHint {
            reveal: rightArea.hovered
            icon: "volume_up"
            tooltipText: Translation.tr("Scroll to change volume")
            side: "right"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
        }

        // Center the media popup (Super+M) under the island
        Binding {
            target: GlobalStates
            property: "mediaPillX"
            value: (root.width - Appearance.sizes.mediaControlsWidth) / 2 + Appearance.sizes.elevationMargin
        }

        RowLayout {
            anchors { right: parent.right; rightMargin: root.edge; verticalCenter: parent.verticalCenter }
            spacing: root.gap

            // Weather (only if enabled in settings)
            Loader {
                Layout.alignment: Qt.AlignVCenter
                active: Config.options.bar.weather.enable
                visible: active
                sourceComponent: Island { padding: 8; WeatherBar { anchors.verticalCenter: parent.verticalCenter } }
            }

            // Tools: always shown (screenshot, on-screen keyboard, dark mode)
            Island {
                padding: 4
                UtilButtons { anchors.verticalCenter: parent.verticalCenter; iconColor: root.colText; hoverColor: "#2c2c2e" }
            }

            // Status: tray + indicators (click = right sidebar)
            Island {
                padding: 4
                RowLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    SysTray {
                        id: tray
                        readonly property bool hasItems: TrayService.pinnedItems.length + TrayService.unpinnedItems.length > 0
                        visible: hasItems // no empty gap when the tray is empty
                        Layout.fillHeight: true
                        Layout.leftMargin: 6
                        invertSide: Config?.options.bar.bottom
                        showSeparator: false
                        iconColor: root.colText
                    }
                    Rectangle {
                        visible: tray.hasItems
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 1
                        implicitHeight: 14
                        color: root.colDivider
                    }
                    StatusIndicators { Layout.alignment: Qt.AlignVCenter }
                }
            }

            // Battery + clock (hover for popups, click = right sidebar)
            Island {
                padding: 12
                RowLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    BatteryPill { Layout.alignment: Qt.AlignVCenter; visible: Battery.available }
                    Rectangle {
                        visible: Battery.available
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 1
                        implicitHeight: 18
                        color: root.colDivider
                    }
                    MouseArea {
                        id: clockArea
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: clockCol.implicitWidth
                        implicitHeight: root.islandHeight
                        hoverEnabled: !Config.options.bar.tooltips.clickToShow
                        acceptedButtons: Qt.NoButton
                        ColumnLayout {
                            id: clockCol
                            anchors.centerIn: parent
                            spacing: -2
                            // Time over date, both centered in a fixed-width column
                            TextMetrics { id: dateMetrics; text: "WED 30 SEP"; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 0.8 }
                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: dateMetrics.width + 4 // fixed width
                                horizontalAlignment: Text.AlignHCenter
                                text: DateTime.time
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                font.family: Appearance.font.family.title
                                font.features: { "tnum": 1 } // equal-width digits
                                color: root.colText
                            }
                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: dateMetrics.width + 4
                                horizontalAlignment: Text.AlignHCenter
                                text: Qt.locale().toString(DateTime.clock.date, "ddd d MMM").toUpperCase()
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.8
                                color: root.colAccent
                            }
                        }
                        ClockWidgetPopup { hoverTarget: clockArea }
                    }
                }
            }
        }
    }
}
