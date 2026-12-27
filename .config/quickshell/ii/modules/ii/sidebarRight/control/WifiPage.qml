pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts
import Quickshell

ControlPage {
    id: root
    property var networks: Network.friendlyWifiNetworks
    property var target: Network.wifiConnectTarget
    title: Translation.tr("Wi-Fi")
    offText: Translation.tr("Wi-Fi is off")
    on: Network.wifiEnabled
    busy: Network.wifiScanning
    onToggled: Network.enableWifi(!Network.wifiEnabled)
    onOpenSettings: {
        Quickshell.execDetached(["bash", "-c", Network.ethernet ? Config.options.apps.networkEthernet : Config.options.apps.network]);
        GlobalStates.sidebarRightOpen = false;
    }
    onShowChanged: if (show && on) Network.rescanWifi()
    onOnChanged: if (on) scanSoon.start() // just switched on: the radio needs a moment
    Timer { id: scanSoon; interval: 2500; onTriggered: if (root.show) Network.rescanWifi() }

    function strengthIcon(s) { return s > 80 ? "signal_wifi_4_bar" : s > 60 ? "network_wifi_3_bar" : s > 40 ? "network_wifi_2_bar" : s > 20 ? "network_wifi_1_bar" : "signal_wifi_0_bar"; }

    IslandText { visible: root.networks.length === 0; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 60; text: root.busy ? Translation.tr("Looking for networks") : Translation.tr("No networks found"); color: Ui.dim }
    Repeater {
        model: ScriptModel { values: root.networks }
        delegate: PageRow {
            id: row
            required property var modelData
            readonly property bool active: modelData?.active ?? false
            readonly property bool secure: modelData?.isSecure ?? false
            readonly property bool asking: modelData?.askingPassword ?? false
            readonly property bool connecting: root.target === modelData && !!modelData && !active
            property bool tried: false // a password was sent from here
            icon: root.strengthIcon(modelData?.strength ?? 0)
            title: modelData?.ssid ?? ""
            highlighted: active
            clickable: !active && !asking && !connecting
            detail: active ? `${Translation.tr("Connected")} · ${(modelData?.frequency ?? 0) > 5900 ? "6" : (modelData?.frequency ?? 0) > 4000 ? "5" : "2.4"} GHz`
                : connecting ? Translation.tr("Connecting") : asking ? (tried ? Translation.tr("Couldn't connect, check the password") : Translation.tr("Enter the password")) : ""
            onClicked: { tried = false; Network.connectToWifiNetwork(modelData); }
            onAskingChanged: if (asking) password.forceActiveFocus()
            side: [
                IslandIcon { visible: row.secure && !row.active; text: "lock"; iconSize: 16; color: Ui.dim },
                RoundButton { visible: row.active; size: 30; label: Translation.tr("Disconnect"); color: Ui.track; colorHover: "#48484a"; onClicked: Network.disconnectWifiNetwork() }
            ]

            RowLayout { // password
                visible: row.asking
                spacing: 6
                function send() { if (password.text === "") return; row.tried = true; Network.changePassword(row.modelData, password.text); password.text = ""; }
                id: prompt
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 38
                    radius: 19
                    color: Ui.track
                    IslandText { anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } visible: password.text === ""; text: Translation.tr("Password"); color: Ui.dim }
                    TextInput {
                        id: password
                        anchors { fill: parent; leftMargin: 16; rightMargin: 38 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        color: Ui.text
                        selectionColor: Ui.blue
                        font.family: Appearance.font.family.main
                        font.pixelSize: Appearance.font.pixelSize.small
                        echoMode: reveal.shown ? TextInput.Normal : TextInput.Password
                        inputMethodHints: Qt.ImhSensitiveData
                        onAccepted: prompt.send()
                    }
                    RoundButton { id: reveal; property bool shown; anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } size: 28; iconSize: 16; icon: shown ? "visibility_off" : "visibility"; color: "transparent"; tint: Ui.dim; onClicked: shown = !shown }
                }
                RoundButton { size: 38; icon: "close"; color: Ui.track; colorHover: "#48484a"; onClicked: { password.text = ""; row.modelData.askingPassword = false; } }
                RoundButton { size: 38; icon: "arrow_forward"; color: Ui.blue; colorHover: Qt.lighter(Ui.blue, 1.12); tint: "#000000"; onClicked: prompt.send() }
            }
            RoundButton { // open networks often need a sign-in page
                visible: row.active && !row.secure
                Layout.fillWidth: true
                size: 34
                label: Translation.tr("Open sign-in page")
                color: Ui.track; colorHover: "#48484a"
                onClicked: { Network.openPublicWifiPortal(); GlobalStates.sidebarRightOpen = false; }
            }
        }
    }
}
