pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

/**
 * Custom: system stats in the living island's black style. Pill: CPU history, memory, temperature.
 * Hover opens a card (CPU graph, memory, swap, disk, battery, biggest apps); click opens the task manager.
 */
Item {
    id: root
    readonly property real pillHeight: 34
    readonly property real cardWidth: 340
    readonly property color colDim: "#98989f"
    readonly property color colTile: "#1c1c1e"
    readonly property color colTrack: "#3a3a3c"
    readonly property color colRed: "#ff5d55"
    readonly property var limits: Config.options.bar.resources
    readonly property color colCpu: ResourceUsage.cpuUsage * 100 >= limits.cpuWarningThreshold ? colRed : "#5eb0ff"
    readonly property color colRam: ResourceUsage.memoryUsedPercentage * 100 >= limits.memoryWarningThreshold ? colRed : "#32d74b"
    readonly property color colSwap: ResourceUsage.swapUsedPercentage * 100 >= limits.swapWarningThreshold ? colRed : "#bf8cff"
    readonly property color colTemp: temp >= 90 ? colRed : "#ffb340"

    property int temp: 0
    property var details: ({ diskUsed: 0, diskFree: 1, apps: [] })
    readonly property var appNames: ({ qs: Translation.tr("Desktop shell"), mongod: "MongoDB", postgres: "PostgreSQL", code: "VS Code", "code-oss": "VS Code", node: "Node.js" })
    function appName(n) { return appNames[n] ?? n.charAt(0).toUpperCase() + n.slice(1); }
    function percent(v) { return `${Math.round((v || 0) * 100)}%`; }
    function gb(bytes) { return bytes >= 1e9 ? `${(bytes / 1073741824).toFixed(1)} GB` : `${Math.round(bytes / 1048576)} MB`; }

    Process { // the CPU sensor's number can change between boots
        running: true
        command: ["bash", "-c", 'for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name")" = coretemp ] && echo "$h/temp1_input"; done | head -1']
        stdout: StdioCollector { onStreamFinished: tempFile.path = text.trim() ? Qt.resolvedUrl(text.trim()) : "" }
    }
    FileView { id: tempFile; printErrors: false; onLoaded: root.temp = Math.round(Number(tempFile.text()) / 1000) }
    Connections { target: ResourceUsage; function onCpuUsageHistoryChanged() { if (tempFile.path != "") tempFile.reload(); } }
    Process {
        id: detailsProc
        command: [`${FileUtils.trimFileProtocol(Directories.scriptPath)}/island-stats.sh`]
        stdout: StdioCollector { onStreamFinished: { try { root.details = JSON.parse(text); } catch (e) {} } }
    }
    Timer { running: root.expanded; interval: 4000; repeat: true; triggeredOnStart: true; onTriggered: detailsProc.running = true }

    // ── Open / closed ───────────────────────────────────────────────────
    property bool pinned: false // qs -c ii ipc call stats toggle
    property bool hoverOpen: false
    readonly property bool expanded: pinned || hoverOpen
    HoverHandler { id: hover; onHoveredChanged: if (!hovered) root.pinned = false } // leaving always closes it, however it was opened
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
    readonly property real pillWidth: pill.implicitWidth + 24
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
    MouseArea {
        anchors.fill: parent
        onClicked: { root.pinned = false; root.hoverOpen = false; Quickshell.execDetached(["bash", "-c", Config.options.apps.taskManager]); }
    }

    component History: Row { // newest value on the right
        id: history
        property int count: 12
        property real barWidth: 3
        property color tint
        readonly property real peak: Math.max(0.3, ...ResourceUsage.cpuUsageHistory.slice(-count)) // zoom in when usage is low
        spacing: 2
        Repeater {
            model: history.count
            Rectangle {
                required property int index
                readonly property real value: ResourceUsage.cpuUsageHistory[ResourceUsage.cpuUsageHistory.length - history.count + index] ?? 0
                anchors.bottom: parent?.bottom
                width: history.barWidth
                height: Math.max(width, Math.min(1, value / history.peak) * history.height)
                radius: width / 2
                color: history.tint
                opacity: 0.35 + 0.65 * index / history.count
            }
        }
    }
    component Meter: ColumnLayout {
        id: meter
        required property string icon
        required property string label
        required property string detail
        required property real value
        required property color tint
        Layout.fillWidth: true
        spacing: 5
        RowLayout {
            spacing: 7
            IslandIcon { text: meter.icon; iconSize: 16; color: meter.tint }
            IslandText { Layout.fillWidth: true; text: meter.label; font.weight: Font.Medium }
            IslandText { text: meter.detail; color: root.colDim; font.features: { "tnum": 1 } }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: root.colTrack
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, meter.value))
                height: parent.height
                radius: 3
                color: meter.tint
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }
    }

    // ── Pill ────────────────────────────────────────────────────────────
    TextMetrics { id: number; text: "100%"; font.family: Appearance.font.family.main; font.pixelSize: Appearance.font.pixelSize.small }
    RowLayout {
        id: pill
        x: 12
        height: root.pillHeight
        spacing: 7
        opacity: Math.max(0, 1 - root.open * 2.5)
        visible: opacity > 0
        History { Layout.alignment: Qt.AlignVCenter; count: 10; height: 16; tint: root.colCpu }
        IslandText { Layout.preferredWidth: number.width - 6; text: root.percent(ResourceUsage.cpuUsage); font.weight: Font.Medium; font.features: { "tnum": 1 } }
        IslandIcon { text: "memory"; iconSize: 16; color: root.colRam }
        IslandText { text: root.percent(ResourceUsage.memoryUsedPercentage); font.weight: Font.Medium; font.features: { "tnum": 1 } }
        IslandIcon { Layout.leftMargin: 2; visible: root.temp > 0; text: "device_thermostat"; iconSize: 16; color: root.colTemp; Layout.rightMargin: -4 }
        IslandText { visible: root.temp > 0; text: `${root.temp}°`; font.weight: Font.Medium; font.features: { "tnum": 1 } }
    }

    // ── Card ────────────────────────────────────────────────────────────
    Item {
        anchors.fill: parent
        clip: true
        opacity: Math.max(0, Math.min(1, root.open * 1.6 - 0.6))
        visible: opacity > 0
        ColumnLayout {
            id: card
            x: 18
            width: root.cardWidth - 36
            spacing: 12
            Item { implicitHeight: 4 }

            RowLayout { // CPU
                spacing: 12
                IslandText { text: root.percent(ResourceUsage.cpuUsage); font.pixelSize: 34; font.weight: Font.Bold; font.family: Appearance.font.family.title; font.features: { "tnum": 1 } }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IslandText { text: Translation.tr("Processor"); font.weight: Font.Medium; color: root.colCpu }
                    IslandText { visible: root.temp > 0; text: `${root.temp}°C`; color: root.colDim; font.features: { "tnum": 1 } }
                }
            }
            History {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                count: 50
                barWidth: (root.cardWidth - 36 - 49 * spacing) / 50
                tint: root.colCpu
            }
            Meter {
                icon: "memory"; label: Translation.tr("Memory"); tint: root.colRam
                value: ResourceUsage.memoryUsedPercentage
                detail: Translation.tr("%1 of %2").arg(root.gb(ResourceUsage.memoryUsed * 1024)).arg(root.gb(ResourceUsage.memoryTotal * 1024))
            }
            Meter {
                visible: ResourceUsage.swapUsed > 0
                icon: "swap_horiz"; label: Translation.tr("Swap"); tint: root.colSwap
                value: ResourceUsage.swapUsedPercentage
                detail: Translation.tr("%1 of %2").arg(root.gb(ResourceUsage.swapUsed * 1024)).arg(root.gb(ResourceUsage.swapTotal * 1024))
            }
            Meter {
                icon: "hard_drive"; label: Translation.tr("Disk"); tint: value > 0.9 ? root.colRed : "#e8e8ed"
                value: root.details.diskUsed / (root.details.diskUsed + root.details.diskFree)
                detail: Translation.tr("%1 free").arg(root.gb(root.details.diskFree))
            }

            Rectangle { // biggest apps
                Layout.fillWidth: true
                implicitHeight: appsColumn.implicitHeight + 20
                radius: 16
                color: root.colTile
                ColumnLayout {
                    id: appsColumn
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; topMargin: 10 }
                    spacing: 4
                    IslandText { text: Translation.tr("Using the most memory"); font.pixelSize: Appearance.font.pixelSize.smaller; font.weight: Font.DemiBold; color: root.colDim }
                    Repeater {
                        model: root.details.apps
                        delegate: RowLayout {
                            id: app
                            required property var modelData
                            Layout.fillWidth: true
                            IslandText { Layout.fillWidth: true; text: root.appName(app.modelData.name) }
                            IslandText { text: root.gb(app.modelData.bytes); color: root.colDim; font.features: { "tnum": 1 } }
                        }
                    }
                }
            }
            Item { implicitHeight: 4 }
        }
    }

    IpcHandler {
        target: "stats"
        function toggle(): void { root.pinned = !root.expanded; root.hoverOpen = false; }
    }
}
