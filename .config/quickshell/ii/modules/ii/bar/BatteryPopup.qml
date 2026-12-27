pragma ComponentBehavior: Bound
import qs.modules.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

StyledPopup {
    id: root
    black: true
    readonly property bool full: Battery.chargeState === UPowerDeviceState.FullyCharged
    readonly property real seconds: Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty
    readonly property color tint: Battery.isPluggedIn || full ? "#32d74b" : Battery.isCritical ? "#ff5d55" : Battery.isLow ? "#ffb340" : "#ffffff"
    function duration(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60);
        return h > 0 ? `${h}h ${m}m` : `${m}m`;
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: 280
        spacing: 12
        RowLayout {
            Layout.preferredWidth: 280
            spacing: 12
            IslandText { text: `${Math.round(Battery.percentage * 100)}%`; font.pixelSize: 34; font.weight: Font.Bold; font.family: Appearance.font.family.title; font.features: { "tnum": 1 } }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                IslandText { Layout.fillWidth: true; text: root.full ? Translation.tr("Fully charged") : Battery.isCharging ? Translation.tr("Charging") : Battery.isPluggedIn ? Translation.tr("Plugged in") : Translation.tr("On battery"); font.weight: Font.Medium; color: root.tint }
                IslandText {
                    Layout.fillWidth: true
                    visible: !root.full && root.seconds > 0 && Battery.energyRate > 0.01
                    text: (Battery.isCharging ? Translation.tr("Full in %1") : Translation.tr("%1 left")).arg(root.duration(root.seconds))
                    color: "#98989f"
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: "#3a3a3c"
            Rectangle { width: Math.max(8, parent.width * Math.min(1, Battery.percentage)); height: 8; radius: 4; color: root.tint }
        }
        PopupTile {
            visible: !root.full && Battery.energyRate > 0
            icon: "bolt"
            title: Battery.isCharging ? Translation.tr("Charging at") : Translation.tr("Using")
            value: `${Battery.energyRate.toFixed(1)} W`
        }
        PopupTile {
            visible: Battery.health > 0.01
            icon: "favorite"
            title: Translation.tr("Battery health")
            value: `${Math.round(Battery.health)}%`
        }
        RowLayout { // power mode
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [
                    { icon: "energy_savings_leaf", name: Translation.tr("Saver"), profile: PowerProfile.PowerSaver, tint: "#ffb340" },
                    { icon: "balance", name: Translation.tr("Balanced"), profile: PowerProfile.Balanced, tint: "#ffffff" },
                    { icon: "speed", name: Translation.tr("Fast"), profile: PowerProfile.Performance, tint: "#5eb0ff" }
                ].filter(m => m.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
                delegate: MouseArea {
                    id: mode
                    required property var modelData
                    readonly property bool current: PowerProfiles.profile === modelData.profile
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 58
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PowerProfiles.profile = modelData.profile
                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: mode.current ? mode.modelData.tint : mode.containsMouse ? "#2c2c2e" : "#1c1c1e"
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        IslandIcon { anchors.horizontalCenter: parent.horizontalCenter; text: mode.modelData.icon; iconSize: 20; color: mode.current ? "#000000" : "#ffffff" }
                        IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: mode.modelData.name; font.pixelSize: Appearance.font.pixelSize.smallest; font.weight: Font.Medium; color: mode.current ? "#000000" : "#98989f" }
                    }
                }
            }
        }
    }
}
