pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

/**
 * Custom: the right sidebar in the living island's black style.
 * As tall as its content (up to the screen); only the notifications scroll.
 */
Rectangle {
    id: root
    property real maxHeight: 1000
    property string settingsQmlPath
    signal openWifiDialog()
    signal openBluetoothDialog()
    signal openAudioOutputDialog()
    signal openAudioInputDialog()
    signal openNightLightDialog()

    readonly property var monitor: Brightness.getMonitorForScreen(root.QsWindow.window?.screen)
    readonly property int count: Notifications.list.length
    readonly property real fixedHeight: header.implicitHeight + controls.implicitHeight + notifHeader.implicitHeight + day.implicitHeight + 32 + 14 * 3 + 8
    readonly property real notifSpace: maxHeight - fixedHeight
    radius: 28
    color: Ui.background
    border.width: 1
    border.color: Ui.outline
    implicitHeight: Math.min(maxHeight, fixedHeight + notifs.height)

    ColumnLayout {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 14

        RowLayout {
            id: header
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                spacing: 0
                IslandText { Layout.fillWidth: true; text: DateTime.clock.date.toLocaleDateString(Qt.locale(), "dddd, d MMMM"); font.pixelSize: Appearance.font.pixelSize.larger; font.weight: Font.Bold; font.family: Appearance.font.family.title }
                IslandText {
                    Layout.fillWidth: true
                    color: Ui.dim
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    text: (Battery.available ? `${Math.round(Battery.percentage * 100)}% ${Battery.isPluggedIn ? Translation.tr("plugged in") : Translation.tr("battery")} · ` : "") + Translation.tr("Up %1").arg(DateTime.uptime)
                }
            }
            RoundButton { icon: "restart_alt"; tip: Translation.tr("Reload Hyprland & Quickshell"); onClicked: { Quickshell.execDetached(["hyprctl", "reload"]); Quickshell.reload(true); } }
            RoundButton { icon: "settings"; tip: Translation.tr("Settings"); onClicked: { GlobalStates.sidebarRightOpen = false; Quickshell.execDetached(["qs", "-p", root.settingsQmlPath]); } }
            RoundButton { icon: "power_settings_new"; tip: Translation.tr("Session"); onClicked: GlobalStates.sessionOpen = true }
        }

        ColumnLayout {
            id: controls
            spacing: 8
            RowLayout {
                spacing: 8
                ConnectionTile {
                    icon: Network.materialSymbol
                    label: Network.ethernet ? Translation.tr("Ethernet") : Translation.tr("Wi-Fi")
                    active: Network.wifiStatus !== "disabled"
                    status: active || Network.ethernet ? (Network.networkName || Translation.tr("Not connected")) : Translation.tr("Off")
                    onToggle: Network.toggleWifi()
                    onOpen: root.openWifiDialog()
                }
                ConnectionTile {
                    visible: BluetoothStatus.available
                    icon: BluetoothStatus.connected ? "bluetooth_connected" : BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
                    label: Translation.tr("Bluetooth")
                    active: BluetoothStatus.enabled
                    status: !active ? Translation.tr("Off") : (BluetoothStatus.firstActiveDevice?.name ?? Translation.tr("Not connected")) + (BluetoothStatus.activeDeviceCount > 1 ? ` +${BluetoothStatus.activeDeviceCount - 1}` : "")
                    onToggle: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                    onOpen: root.openBluetoothDialog()
                }
            }
            RowLayout {
                spacing: 8
                SwitchTile {
                    readonly property bool muted: Audio.source?.audio?.muted ?? false
                    icon: muted ? "mic_off" : "mic"
                    label: muted ? Translation.tr("Mic muted") : Translation.tr("Mic on")
                    active: muted; tint: Ui.red
                    tip: Translation.tr("Right-click to choose the microphone")
                    onActivated: Audio.toggleMicMute()
                    onOptions: root.openAudioInputDialog()
                }
                SwitchTile {
                    icon: Notifications.silent ? "notifications_off" : "notifications"; label: Translation.tr("Silent")
                    active: Notifications.silent; tint: Ui.purple
                    tip: Translation.tr("Do not disturb")
                    onActivated: Notifications.silent = !Notifications.silent
                }
                SwitchTile {
                    icon: "bedtime"; label: Translation.tr("Night light")
                    active: Hyprsunset.temperatureActive; tint: Ui.amber
                    tip: Translation.tr("Right-click for warmth and schedule")
                    Component.onCompleted: Hyprsunset.fetchState()
                    onActivated: Hyprsunset.toggleTemperature()
                    onOptions: root.openNightLightDialog()
                }
                SwitchTile {
                    icon: "coffee"; label: Translation.tr("Screen on")
                    active: Idle.inhibit; tint: Ui.green
                    tip: Translation.tr("Keep the screen on and the laptop awake")
                    onActivated: Idle.toggleInhibit()
                }
                SwitchTile {
                    icon: "colorize"; label: Translation.tr("Pick color")
                    tip: Translation.tr("Copy a color from the screen")
                    onActivated: { GlobalStates.sidebarRightOpen = false; pick.start(); }
                    Timer { id: pick; interval: 300; onTriggered: Quickshell.execDetached(["hyprpicker", "-a"]) }
                }
            }
            LevelSlider {
                visible: !!root.monitor
                icon: "light_mode"
                value: root.monitor?.brightness ?? 0
                onMoved: v => root.monitor.setBrightness(Math.max(0.01, v))
            }
            RowLayout {
                spacing: 8
                LevelSlider {
                    muted: Audio.sink?.audio?.muted ?? false
                    icon: muted ? "volume_off" : "volume_up"
                    value: Audio.sink?.audio?.volume ?? 0
                    iconClickable: true
                    onIconClicked: Audio.toggleMute()
                    onMoved: v => { if (!Audio.sink?.audio) return; Audio.sink.audio.muted = false; Audio.sink.audio.volume = v; }
                }
                RoundButton { size: 46; iconSize: 21; icon: "speaker_group"; tip: Translation.tr("Speakers and app volumes"); onClicked: root.openAudioOutputDialog() }
            }
        }

        ColumnLayout {
            spacing: 8
            RowLayout {
                id: notifHeader
                Layout.preferredHeight: 28
                IslandText { Layout.leftMargin: 4; Layout.fillWidth: true; text: root.count > 0 ? Translation.tr("Notifications") : Translation.tr("No notifications"); font.weight: Font.DemiBold; color: root.count > 0 ? Ui.text : Ui.dim }
                RoundButton { visible: root.count > 0; size: 28; label: Translation.tr("Clear %1").arg(root.count); onClicked: Notifications.discardAllNotifications() }
            }
            Rectangle { // rounded window onto the scrolling list
                id: notifs
                Layout.fillWidth: true
                height: Math.min(cards.implicitHeight, root.notifSpace)
                Layout.preferredHeight: height
                visible: root.count > 0
                color: "transparent"
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: notifMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                StyledFlickable {
                    anchors.fill: parent
                    contentHeight: cards.implicitHeight
                    clip: true
                    Column {
                        id: cards
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: ScriptModel { values: Notifications.appNameList }
                            delegate: NotificationCard {
                                required property string modelData
                                width: cards.width
                                group: Notifications.groupsByAppName[modelData]
                            }
                        }
                    }
                }
            }
            Item { id: notifMask; visible: false; layer.enabled: true; implicitWidth: 0; implicitHeight: 0; width: notifs.width; height: notifs.height; Rectangle { anchors.fill: parent; radius: 22 } }
        }
    }
    DayPanel {
        id: day
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
    }
}
