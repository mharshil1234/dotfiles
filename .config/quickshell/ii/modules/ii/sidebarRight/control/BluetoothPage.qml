pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

ControlPage {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    property var mine: [...BluetoothStatus.connectedDevices, ...BluetoothStatus.pairedButNotConnectedDevices]
    property var others: BluetoothStatus.unpairedDevices
    readonly property var named: others.filter(d => d.name && !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(d.name))
    property bool showUnnamed: false
    title: Translation.tr("Bluetooth")
    offText: Translation.tr("Bluetooth is off")
    on: BluetoothStatus.enabled
    busy: adapter?.discovering ?? false
    onToggled: if (adapter) adapter.enabled = !adapter.enabled
    onOpenSettings: {
        Quickshell.execDetached(["bash", "-c", Config.options.apps.bluetooth]);
        GlobalStates.sidebarRightOpen = false;
    }
    function scan() { if (adapter && show && on) adapter.discovering = true; }
    onShowChanged: { if (show) scan(); else if (adapter) adapter.discovering = false; }
    onOnChanged: scanSoon.start()
    Timer { id: scanSoon; interval: 800; onTriggered: root.scan() }

    component Device: PageRow {
        id: row
        required property var modelData
        readonly property bool linked: modelData?.connected ?? false
        readonly property bool paired: modelData?.paired ?? false
        readonly property bool working: (modelData?.pairing ?? false) || modelData?.state === BluetoothDeviceState.Connecting || modelData?.state === BluetoothDeviceState.Disconnecting
        property bool pairedHere: false // connect as soon as pairing is done
        property bool opened: false
        onPairedChanged: if (paired && pairedHere) { pairedHere = false; modelData.trusted = true; modelData.connect(); }
        icon: Icons.getBluetoothDeviceMaterialSymbol(modelData?.icon || "")
        title: modelData?.name || Translation.tr("Unknown device")
        highlighted: linked
        clickable: paired
        onClicked: opened = !opened
        detail: modelData?.pairing ? Translation.tr("Pairing") : modelData?.state === BluetoothDeviceState.Connecting ? Translation.tr("Connecting")
            : modelData?.state === BluetoothDeviceState.Disconnecting ? Translation.tr("Disconnecting")
            : linked ? Translation.tr("Connected") + (modelData?.batteryAvailable ? ` · ${Math.round(modelData.battery * 100)}%` : "") : ""
        side: [
            RoundButton {
                size: 30
                enabled: !row.working
                opacity: enabled ? 1 : 0.4
                label: row.linked ? Translation.tr("Disconnect") : row.paired ? Translation.tr("Connect") : Translation.tr("Pair")
                color: Ui.track; colorHover: "#48484a"
                onClicked: {
                    if (row.linked) row.modelData.disconnect();
                    else if (row.paired) row.modelData.connect();
                    else { row.pairedHere = true; row.modelData.pair(); }
                }
            }
        ]
        RoundButton {
            visible: row.opened && row.paired
            Layout.fillWidth: true
            size: 34
            label: Translation.tr("Forget this device")
            color: Ui.track; colorHover: "#48484a"; tint: Ui.red
            onClicked: { row.opened = false; row.modelData.forget(); }
        }
    }

    PageHeading { visible: root.mine.length > 0; Layout.topMargin: 0; text: Translation.tr("My devices") }
    Repeater { model: ScriptModel { values: root.mine } delegate: Device {} }
    PageHeading { Layout.topMargin: root.mine.length > 0 ? 8 : 0; text: root.named.length > 0 ? Translation.tr("Nearby") : root.busy ? Translation.tr("Looking for devices") : Translation.tr("No other devices nearby") }
    Repeater { model: ScriptModel { values: root.named } delegate: Device {} }
    RoundButton {
        visible: root.others.length > root.named.length
        Layout.fillWidth: true
        size: 34
        label: root.showUnnamed ? Translation.tr("Hide unnamed devices") : Translation.tr("%1 without a name").arg(root.others.length - root.named.length)
        color: "transparent"; tint: Ui.dim
        onClicked: root.showUnnamed = !root.showUnnamed
    }
    Repeater { model: ScriptModel { values: root.showUnnamed ? root.others.filter(d => !root.named.includes(d)) : [] } delegate: Device {} }
}
