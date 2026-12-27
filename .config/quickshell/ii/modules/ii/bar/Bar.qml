pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Scope {
    id: bar
    property bool showBarBackground: Config.options.bar.showBackground

    Variants {
        // For each monitor
        model: {
            const screens = Quickshell.screens;
            const list = Config.options.bar.screenList;
            if (!list || list.length === 0)
                return screens;
            return screens.filter(screen => list.includes(screen.name));
        }
        LazyLoader {
            id: barLoader
            active: GlobalStates.barOpen && !GlobalStates.screenLocked
            required property ShellScreen modelData
            component: PanelWindow { // Bar window
                id: barRoot
                screen: barLoader.modelData

                Timer {
                    id: showBarTimer
                    interval: (Config?.options.bar.autoHide.showWhenPressingSuper.delay ?? 100)
                    repeat: false
                    onTriggered: {
                        barRoot.superShow = true
                    }
                }
                Connections {
                    target: GlobalStates
                    function onSuperDownChanged() {
                        if (!Config?.options.bar.autoHide.showWhenPressingSuper.enable) return;
                        if (GlobalStates.superDown) showBarTimer.restart();
                        else {
                            showBarTimer.stop();
                            barRoot.superShow = false;
                        }
                    }
                }
                property bool superShow: false
                property bool mustShow: hoverRegion.containsMouse || superShow
                exclusionMode: ExclusionMode.Ignore
                exclusiveZone: (Config?.options.bar.autoHide.enable && (!mustShow || !Config?.options.bar.autoHide.pushWindows)) ? 0 :
                    Appearance.sizes.baseBarHeight + (Config.options.bar.cornerStyle === 1 ? Appearance.sizes.hyprlandGapsOut : 0)
                WlrLayershell.namespace: "quickshell:bar"
                implicitHeight: Appearance.sizes.barHeight + Appearance.rounding.screenRounding
                mask: Region {
                    item: hoverMaskRegion
                }
                color: "transparent"

                // Positioning
                anchors {
                    top: !Config.options.bar.bottom
                    bottom: Config.options.bar.bottom
                    left: true
                    right: true
                }

                margins {
                    right: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.right) * -1
                    bottom: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.bottom) * -1
                }

                // Include in focus grab
                Component.onCompleted: {
                    GlobalFocusGrab.addPersistent(barRoot);
                }
                Component.onDestruction: {
                    GlobalFocusGrab.removePersistent(barRoot);
                }

                MouseArea  {
                    id: hoverRegion
                    hoverEnabled: true
                    anchors {
                        fill: parent
                        rightMargin: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.right) * 1
                        bottomMargin: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.bottom) * 1
                    }

                    Item {
                        id: hoverMaskRegion
                        anchors {
                            fill: barContent
                            topMargin: -Config.options.bar.autoHide.hoverRegionWidth
                            bottomMargin: -Config.options.bar.autoHide.hoverRegionWidth
                        }
                    }

                    IslandBarContent { // custom islands bar; change back to BarContent for the stock bar
                        id: barContent
                        
                        implicitHeight: Appearance.sizes.barHeight
                        anchors {
                            right: parent.right
                            left: parent.left
                            top: parent.top
                            bottom: undefined
                            topMargin: (Config?.options.bar.autoHide.enable && !mustShow) ? -Appearance.sizes.barHeight : 0
                            bottomMargin: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.bottom) * -1
                            rightMargin: (Config.options.interactions.deadPixelWorkaround.enable && barRoot.anchors.right) * -1
                        }
                        Behavior on anchors.topMargin {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        Behavior on anchors.bottomMargin {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }

                        states: State {
                            name: "bottom"
                            when: Config.options.bar.bottom
                            AnchorChanges {
                                target: barContent
                                anchors {
                                    right: parent.right
                                    left: parent.left
                                    top: undefined
                                    bottom: parent.bottom
                                }
                            }
                            PropertyChanges {
                                target: barContent
                                anchors.topMargin: 0
                                anchors.bottomMargin: (Config?.options.bar.autoHide.enable && !mustShow) ? -Appearance.sizes.barHeight : 0
                            }
                        }
                    }

                    // Round decorators
                    Loader {
                        id: roundDecorators
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: barContent.bottom
                            bottom: undefined
                        }
                        height: Appearance.rounding.screenRounding
                        active: showBarBackground && Config.options.bar.cornerStyle === 0 // Hug

                        states: State {
                            name: "bottom"
                            when: Config.options.bar.bottom
                            AnchorChanges {
                                target: roundDecorators
                                anchors {
                                    right: parent.right
                                    left: parent.left
                                    top: undefined
                                    bottom: barContent.top
                                }
                            }
                        }

                        sourceComponent: Item {
                            implicitHeight: Appearance.rounding.screenRounding
                            RoundCorner {
                                id: leftCorner
                                anchors {
                                    top: parent.top
                                    bottom: parent.bottom
                                    left: parent.left
                                }

                                implicitSize: Appearance.rounding.screenRounding
                                color: showBarBackground ? ColorUtils.transparentize(Appearance.m3colors.m3background, 0.18) : "transparent" // custom: match the islands bar strip

                                corner: RoundCorner.CornerEnum.TopLeft
                                states: State {
                                    name: "bottom"
                                    when: Config.options.bar.bottom
                                    PropertyChanges {
                                        leftCorner.corner: RoundCorner.CornerEnum.BottomLeft
                                    }
                                }
                            }
                            RoundCorner {
                                id: rightCorner
                                anchors {
                                    right: parent.right
                                    top: !Config.options.bar.bottom ? parent.top : undefined
                                    bottom: Config.options.bar.bottom ? parent.bottom : undefined
                                }
                                implicitSize: Appearance.rounding.screenRounding
                                color: showBarBackground ? ColorUtils.transparentize(Appearance.m3colors.m3background, 0.18) : "transparent" // custom: match the islands bar strip

                                corner: RoundCorner.CornerEnum.TopRight
                                states: State {
                                    name: "bottom"
                                    when: Config.options.bar.bottom
                                    PropertyChanges {
                                        rightCorner.corner: RoundCorner.CornerEnum.BottomRight
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Custom: the living island around the workspaces, in its own small window above the bar
    Variants {
        model: {
            const list = Config.options.bar.screenList;
            return !list || list.length === 0 ? Quickshell.screens : Quickshell.screens.filter(screen => list.includes(screen.name));
        }
        LazyLoader {
            id: islandLoader
            required property ShellScreen modelData
            active: GlobalStates.barOpen && !GlobalStates.screenLocked
            component: PanelWindow {
                id: islandWindow
                screen: islandLoader.modelData
                visible: !island.covered
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "quickshell:island"
                WlrLayershell.layer: WlrLayer.Overlay
                anchors.top: true
                implicitWidth: 760
                implicitHeight: 430
                mask: Region { item: island }
                Component.onCompleted: GlobalFocusGrab.addPersistent(islandWindow)
                Component.onDestruction: GlobalFocusGrab.removePersistent(islandWindow)
                LivingIsland {
                    id: island
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (Appearance.sizes.barHeight - pillHeight) / 2
                    monitor: Hyprland.monitorFor(islandWindow.screen)
                    brightnessMonitor: Brightness.getMonitorForScreen(islandWindow.screen)
                    covered: ToplevelManager.activeToplevel?.fullscreen ?? false
                    player: Mpris.players.values.find(p => (p.dbusName ?? "").startsWith("org.mpris.MediaPlayer2.spotify")) ?? null
                }
            }
        }
    }

    // Custom: system stats pill on the left, same idea as the living island
    LazyLoader {
        active: GlobalStates.barOpen && !GlobalStates.screenLocked
        component: PanelWindow {
            id: statsWindow
            visible: GlobalStates.statsPillX >= 0 && !(ToplevelManager.activeToplevel?.fullscreen ?? false)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:island"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; left: true }
            margins.left: GlobalStates.statsPillX - 20 // room for the shadow
            implicitWidth: 390
            implicitHeight: 460
            mask: Region { item: stats }
            Component.onCompleted: GlobalFocusGrab.addPersistent(statsWindow)
            Component.onDestruction: GlobalFocusGrab.removePersistent(statsWindow)
            StatsIsland {
                id: stats
                x: 20
                y: (Appearance.sizes.barHeight - pillHeight) / 2
                Binding { target: GlobalStates; property: "statsPillWidth"; value: stats.pillWidth }
            }
        }
    }

    // Custom: current window pill next to it
    LazyLoader {
        active: GlobalStates.barOpen && !GlobalStates.screenLocked
        component: PanelWindow {
            id: windowWindow
            visible: GlobalStates.windowPillX >= 0 && !(ToplevelManager.activeToplevel?.fullscreen ?? false)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:island"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; left: true }
            margins.left: GlobalStates.windowPillX - 20 // room for the shadow
            implicitWidth: 430
            implicitHeight: 600
            mask: Region { item: windowIsland }
            Component.onCompleted: GlobalFocusGrab.addPersistent(windowWindow)
            Component.onDestruction: GlobalFocusGrab.removePersistent(windowWindow)
            WindowIsland {
                id: windowIsland
                x: 20
                y: (Appearance.sizes.barHeight - pillHeight) / 2
                monitor: Hyprland.monitorFor(windowWindow.screen)
            }
        }
    }

    IpcHandler {
        target: "bar"

        function toggle(): void {
            GlobalStates.barOpen = !GlobalStates.barOpen
        }

        function close(): void {
            GlobalStates.barOpen = false
        }

        function open(): void {
            GlobalStates.barOpen = true
        }
    }

    GlobalShortcut {
        name: "barToggle"
        description: "Toggles bar on press"

        onPressed: {
            GlobalStates.barOpen = !GlobalStates.barOpen;
        }
    }

    GlobalShortcut {
        name: "barOpen"
        description: "Opens bar on press"

        onPressed: {
            GlobalStates.barOpen = true;
        }
    }

    GlobalShortcut {
        name: "barClose"
        description: "Closes bar on press"

        onPressed: {
            GlobalStates.barOpen = false;
        }
    }
}
