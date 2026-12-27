pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.bar
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets

/** Speakers or microphone: overall volume, which device to use, and each app's own volume. */
ControlPage {
    id: root
    property bool isSink: true
    property var main: isSink ? Audio.sink : Audio.source
    property var devices: isSink ? Audio.outputDevices : Audio.inputDevices
    property var apps: isSink ? Audio.outputAppNodes : Audio.inputAppNodes
    title: isSink ? Translation.tr("Sound") : Translation.tr("Microphone")
    hasSwitch: false
    on: true
    onOpenSettings: {
        Quickshell.execDetached(["bash", "-c", Config.options.apps.volumeMixer]);
        GlobalStates.sidebarRightOpen = false;
    }
    PwObjectTracker { objects: root.isSink ? [...Audio.outputDevices, ...Audio.outputAppNodes] : [...Audio.inputDevices, ...Audio.inputAppNodes] } // needed to read and change them

    function deviceIcon(node) {
        const n = `${node?.name ?? ""} ${node?.description ?? ""}`.toLowerCase();
        return n.includes("bluez") || n.includes("headphone") || n.includes("headset") ? "headphones" : n.includes("hdmi") || n.includes("displayport") ? "tv" : isSink ? "speaker" : "mic";
    }
    function appIcon(node) {
        const named = AppSearch.guessIcon(node?.properties?.["application.icon-name"] ?? "");
        return Quickshell.iconPath(AppSearch.iconExists(named) ? named : AppSearch.guessIcon(node?.properties?.["node.name"] ?? ""), "application-x-executable");
    }
    function setVolume(node, v) { if (!node?.audio) return; node.audio.muted = false; node.audio.volume = v; }

    LevelSlider {
        muted: root.main?.audio?.muted ?? false
        icon: root.isSink ? (muted ? "volume_off" : "volume_up") : (muted ? "mic_off" : "mic")
        value: root.main?.audio?.volume ?? 0
        iconClickable: true
        onIconClicked: if (root.main?.audio) root.main.audio.muted = !root.main.audio.muted
        onMoved: v => root.setVolume(root.main, v)
    }

    PageHeading { text: root.isSink ? Translation.tr("Play through") : Translation.tr("Listen with") }
    Repeater {
        model: ScriptModel { values: root.devices }
        delegate: PageRow {
            id: device
            required property var modelData
            readonly property bool current: modelData?.id === root.main?.id
            icon: root.deviceIcon(modelData)
            title: modelData ? Audio.friendlyDeviceName(modelData) : ""
            highlighted: current
            clickable: !current
            onClicked: root.isSink ? Audio.setDefaultSink(modelData) : Audio.setDefaultSource(modelData)
            side: IslandIcon { visible: device.current; text: "check"; color: Ui.blue }
        }
    }
    IslandText { visible: root.devices.length === 0; Layout.leftMargin: 4; text: Translation.tr("No devices found"); color: Ui.dim }

    PageHeading { text: root.apps.length > 0 ? Translation.tr("Apps") : root.isSink ? Translation.tr("No apps are playing sound") : Translation.tr("No apps are using the microphone") }
    Repeater {
        model: ScriptModel { values: root.apps }
        delegate: Rectangle {
            id: app
            required property var modelData
            readonly property string media: modelData?.properties?.["media.name"] ?? ""
            readonly property string name: modelData ? Audio.appNodeDisplayName(modelData) : ""
            Layout.fillWidth: true
            implicitHeight: 82
            radius: 20
            color: Ui.tile
            ColumnLayout {
                anchors { fill: parent; margins: 10; leftMargin: 12; rightMargin: 12 }
                spacing: 6
                RowLayout {
                    spacing: 8
                    IconImage { implicitSize: 20; source: root.appIcon(app.modelData) }
                    IslandText { text: app.name; textFormat: Text.PlainText; font.weight: Font.Medium }
                    IslandText { Layout.fillWidth: true; text: app.media !== app.name ? app.media : ""; textFormat: Text.PlainText; color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller }
                }
                LevelSlider {
                    implicitHeight: 34
                    trackColor: Ui.track
                    muted: app.modelData?.audio?.muted ?? false
                    icon: root.isSink ? (muted ? "volume_off" : "volume_up") : (muted ? "mic_off" : "mic")
                    value: app.modelData?.audio?.volume ?? 0
                    iconClickable: true
                    onIconClicked: if (app.modelData?.audio) app.modelData.audio.muted = !app.modelData.audio.muted
                    onMoved: v => root.setVolume(app.modelData, v)
                }
            }
        }
    }
}
