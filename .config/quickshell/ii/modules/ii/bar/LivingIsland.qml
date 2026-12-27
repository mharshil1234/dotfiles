pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris

/**
 * Custom "living island": a solid black island around the workspaces, which always stay in the exact center.
 * Live content grows out on both sides of them (what on the left, state on the right), and the whole thing
 * opens into a card on hover. Click = keep it open.
 */
Item {
    id: root
    required property HyprlandMonitor monitor
    property MprisPlayer player: null
    property var brightnessMonitor: null
    property bool covered: false // behind a fullscreen window
    readonly property bool playing: player?.isPlaying ?? false

    readonly property real pillHeight: 34
    readonly property real cardWidth: 580
    readonly property color colText: "#ffffff"
    readonly property color colDim: "#98989f"
    readonly property color colTile: "#1c1c1e"
    readonly property color colClaude: "#e08a6a"
    readonly property color colGreen: "#32d74b"
    readonly property color colAmber: "#ffb340"
    readonly property color colBlue: "#5eb0ff"
    readonly property color colRed: "#ff5d55"

    // ── Open / closed ───────────────────────────────────────────────────
    property bool pinned: false // opened by a shortcut (qs -c ii ipc call island toggle)
    property bool hoverOpen: false
    readonly property bool expanded: pinned || hoverOpen
    property bool pickAwake: false // the card's button row shows awake durations instead
    onExpandedChanged: if (!expanded) pickAwake = false
    function toggle() { pinned = !expanded; hoverOpen = false; }
    HoverHandler { id: hover; onHoveredChanged: if (!hovered) root.pinned = false } // leaving always closes it, however it was opened
    Timer { // just long enough to ignore the pointer passing by
        interval: 100
        running: hover.hovered && !root.expanded && !playButton.containsMouse // the card would cover the button
        onTriggered: root.hoverOpen = true
    }
    Timer { interval: 130; running: !hover.hovered && root.hoverOpen; onTriggered: root.hoverOpen = false }

    // ── What to show ────────────────────────────────────────────────────
    property string flash: "" // short-lived: volume, brightness, power, bluetooth, done
    property string flashText: ""
    property string flashValue: ""
    property real flashLevel: -1 // bluetooth battery, 0-1
    property bool settled: false // ignore value changes while the shell starts
    function show(what, ms, text = "", value = "") {
        if (!settled) return;
        flash = what; flashText = text; flashValue = value;
        flashTimer.interval = ms;
        flashTimer.restart();
    }
    Timer { id: flashTimer; onTriggered: root.flash = "" }
    Timer { interval: 2500; running: true; onTriggered: root.settled = true }
    Connections {
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() { if (Audio.ready) root.show("volume", 1500); }
        function onMutedChanged() { if (Audio.ready) root.show("volume", 1500); }
    }
    Connections { target: Brightness; function onBrightnessChanged() { root.show("brightness", 1500); } }
    Connections { target: ClaudeStatus; function onFinished(name) { root.show("done", 5000, name); } }
    Connections { target: Battery; function onIsPluggedInChanged() { root.show("power", 3500); } }
    property var btDevice: BluetoothStatus.firstActiveDevice
    property string btName: ""
    onBtDeviceChanged: {
        if (btDevice) { btName = btDevice.name; flashLevel = btDevice.batteryAvailable ? btDevice.battery : -1; show("bluetooth", 4000, btName, Translation.tr("Connected")); }
        else if (btName) { flashLevel = -1; show("bluetooth", 3000, btName, Translation.tr("Disconnected")); }
    }

    readonly property string mode: {
        if (flash === "volume" || flash === "brightness") return flash;
        if (ClaudeStatus.waiting.length > 0) return "waiting";
        if (flash) return flash;
        if (TimerService.pomodoroRunning) return "focus";
        if (playing) return "music";
        if (ClaudeStatus.busy.length > 0) return "busy";
        if (player) return "music";
        if (AwakeTimer.active) return "awake";
        if (UpNext.item) return "next";
        return "rest";
    }
    readonly property var view: {
        switch (mode) {
        case "volume": return { icon: Audio.sink?.audio.muted ? "volume_off" : Audio.value < 0.4 ? "volume_down" : "volume_up", text: Audio.sink?.audio.muted ? Translation.tr("Muted") : Translation.tr("Volume"), color: Audio.sink?.audio.muted ? colRed : colText, level: Audio.value };
        case "brightness": return { icon: "light_mode", text: Translation.tr("Brightness"), color: colAmber, level: brightnessMonitor?.brightness ?? 0 };
        case "waiting": return { icon: "clawd", text: "Claude", color: colClaude, value: ClaudeStatus.waiting.length > 1 ? Translation.tr("%1 need you").arg(ClaudeStatus.waiting.length) : Translation.tr("Needs you"), strong: true };
        case "done": return { icon: "clawd", text: "Claude", color: colGreen, value: Translation.tr("Finished"), strong: true };
        case "power": return { icon: Battery.isPluggedIn ? "bolt" : "battery_android_full", text: Battery.isPluggedIn ? Translation.tr("Charging") : Translation.tr("On battery"), color: Battery.isPluggedIn ? colGreen : colAmber, level: Battery.percentage };
        case "bluetooth": return { icon: "headphones", text: flashText, color: colBlue, value: flashValue, level: flashLevel >= 0 ? flashLevel : undefined };
        case "focus": return { icon: TimerService.pomodoroBreak ? "local_cafe" : "timer", text: TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus"), color: colAmber, value: clock(TimerService.pomodoroSecondsLeft), strong: true };
        case "busy": return { icon: "clawd", text: "Claude", color: colClaude, value: ClaudeStatus.busy.length > 1 ? Translation.tr("%1 working").arg(ClaudeStatus.busy.length) : `${Translation.tr("Working")} ${ago(ClaudeStatus.busy[0]?.since ?? now)}` };
        case "awake": return { icon: "coffee", text: Translation.tr("Awake"), color: colAmber, value: AwakeTimer.leftText };
        case "next": return { icon: UpNext.item?.icon ?? "event", text: UpNext.item?.title ?? "", color: UpNext.item?.soon ? colRed : colBlue, value: UpNext.item?.when ?? "" };
        }
        return { icon: "", text: "", color: colText };
    }
    function clock(s) { s = Math.max(0, Math.floor(s || 0)); return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`; }

    property double now: Date.now()
    function ago(ms) {
        const s = Math.max(0, Math.floor((now - ms) / 1000));
        return s < 60 ? "" : s < 3600 ? `${Math.floor(s / 60)}m` : `${Math.floor(s / 3600)}h ${Math.floor(s % 3600 / 60)}m`;
    }
    Timer {
        interval: root.expanded ? 5000 : 20000
        running: !root.covered && (root.expanded || ClaudeStatus.busy.length > 0)
        repeat: true; triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    // The separate volume/brightness pop-up steps aside while this is visible (see OnScreenDisplay.qml)
    Binding { target: GlobalStates; property: "livingIslandVisible"; value: !root.covered }
    Component.onDestruction: GlobalStates.livingIslandVisible = false

    // ── Music: artwork, accent color, spectrum ──────────────────────────
    readonly property string trackTitle: StringUtils.cleanMusicTitle(player?.trackTitle) || Translation.tr("Spotify")
    readonly property string artUrl: player?.trackArtUrl ?? ""
    property string artFile: ""
    onArtUrlChanged: {
        artFile = "";
        if (!artUrl) return;
        artProc.running = false;
        artProc.target = `${FileUtils.trimFileProtocol(Directories.coverArt)}/${Qt.md5(artUrl)}`;
        artProc.command = ["bash", "-c", '[ -s "$2" ] || { curl -fsSL --max-time 15 -o "$2.part" -- "$1" && mv "$2.part" "$2"; }', "art", artUrl, artProc.target];
        artProc.running = true;
    }
    Process { id: artProc; property string target; onExited: code => { if (code === 0) root.artFile = artProc.target; } }
    ColorQuantizer { id: quantizer; source: root.artFile ? Qt.resolvedUrl(root.artFile) : ""; depth: 3; rescaleSize: 64 }
    readonly property color accent: { // the most vivid color of the artwork, bright enough for black
        const vivid = [...(quantizer.colors ?? [])].sort((a, b) => b.hsvSaturation * b.hsvValue - a.hsvSaturation * a.hsvValue)[0];
        if (!artFile || !vivid || vivid.hsvSaturation < 0.15) return "#e8e8ed";
        return Qt.hsla(vivid.hslHue, Math.max(0.55, vivid.hslSaturation), Math.max(0.64, Math.min(0.76, vivid.hslLightness)), 1);
    }
    property color accentNow: accent
    Behavior on accentNow { ColorAnimation { duration: 500 } }

    property list<real> bars: []
    Process {
        running: root.playing && !root.covered
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/cava/island_config.txt`]
        stdout: SplitParser { onRead: data => root.bars = data.split(";").slice(0, 24).map(v => (parseFloat(v) || 0) / 100) }
        onRunningChanged: if (!running) root.bars = []
    }
    Timer {
        running: root.playing && !root.covered
        interval: 1000; repeat: true
        onTriggered: root.player?.positionChanged()
    }
    readonly property real progress: player?.length > 0 ? Math.min(1, player.position / player.length) : 0

    // ── Shape ───────────────────────────────────────────────────────────
    readonly property real sideTarget: mode === "rest" ? 0 : Math.max(leftSide.implicitWidth, rightSide.implicitWidth) + 10
    property real side: sideTarget // same on both sides, so the workspaces never move
    Behavior on side { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
    property real open: expanded ? 1 : 0
    Behavior on open {
        NumberAnimation {
            duration: root.expanded ? 340 : 170
            easing.type: root.expanded ? Easing.OutBack : Easing.OutCubic
            easing.overshoot: 1.15
        }
    }
    readonly property real pillWidth: workspaces.implicitWidth + 20 + side * 2
    width: pillWidth + (Math.max(cardWidth, pillWidth) - pillWidth) * open
    height: pillHeight + card.implicitHeight * open

    RectangularShadow { // glow in the artwork's color while open, plain shadow otherwise
        anchors.fill: bg
        radius: bg.radius
        blur: 22
        spread: 0
        offset: Qt.vector2d(0, 3)
        color: root.open > 0.5 && root.player ? ColorUtils.transparentize(root.accentNow, 0.62) : "#80000000"
        opacity: Math.min(1, 0.4 + root.open)
    }
    Rectangle {
        id: bg
        anchors.fill: parent
        color: "#000000"
        radius: root.pillHeight / 2 + 13 * Math.min(1, root.open)
        border.width: 1
        border.color: "#232326"
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton
        property double lastClick: 0
        onClicked: event => {
            const t = Date.now();
            if (t - lastClick < 350) return; // the click can arrive twice; ignore the echo
            lastClick = t;
            if (event.button === Qt.LeftButton) root.hoverOpen = true;
            else if (event.button === Qt.MiddleButton) root.player?.togglePlaying();
            else if (event.button === Qt.BackButton) root.player?.previous();
            else root.player?.next();
        }
        onWheel: event => event.angleDelta.y > 0 ? Audio.incrementVolume() : Audio.decrementVolume()
    }

    // ── Pieces ──────────────────────────────────────────────────────────
    component Art: ClippingRectangle {
        id: art
        property real size: 24
        implicitWidth: size
        implicitHeight: size
        color: root.colTile
        IslandIcon { anchors.centerIn: parent; text: "music_note"; iconSize: art.size * 0.5; color: root.colDim }
        Image {
            anchors.fill: parent
            source: root.artFile ? Qt.resolvedUrl(root.artFile) : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(art.size * 2, art.size * 2)
            asynchronous: true
        }
    }
    component Spectrum: Row {
        id: spectrum
        property int count: 24
        property real barWidth: 3
        readonly property int step: Math.floor(24 / count)
        spacing: 2
        Repeater {
            model: spectrum.count
            Rectangle {
                required property int index
                anchors.verticalCenter: parent?.verticalCenter
                width: spectrum.barWidth
                height: Math.max(width, Math.min(1, root.bars[index * spectrum.step] ?? 0) * spectrum.height)
                radius: width / 2
                color: root.accentNow
            }
        }
    }

    // ── Pill: left side, workspaces, right side ─────────────────────────
    readonly property real sideOpacity: Math.max(0, 1 - open * 2.5)
    Item {
        x: 8
        width: root.side
        height: root.pillHeight
        clip: true
        opacity: root.sideOpacity
        visible: opacity > 0
        RowLayout {
            id: leftSide
            height: parent.height
            spacing: 8
            Art { visible: root.mode === "music"; size: 24; radius: 7 }
            ClawdIcon { visible: root.view.icon === "clawd"; Layout.leftMargin: 4 }
            IslandIcon { visible: root.mode !== "music" && root.view.icon !== "clawd"; text: root.view.icon; color: root.view.color; Layout.leftMargin: 4 }
            IslandText {
                // Trim to what the right side needs, so neither side is left with a gap
                Layout.maximumWidth: Math.max(root.mode === "music" ? 110 : 76, Math.min(170, rightSide.implicitWidth - 12))
                text: root.mode === "music" ? root.trackTitle : root.view.text
                font.weight: Font.Medium
            }
        }
    }
    IslandWorkspaces {
        id: workspaces
        anchors.horizontalCenter: parent.horizontalCenter
        y: (root.pillHeight - height) / 2
        monitor: root.monitor
    }
    Item {
        anchors.right: parent.right
        anchors.rightMargin: 8
        width: root.side
        height: root.pillHeight
        clip: true
        opacity: root.sideOpacity
        visible: opacity > 0
        RowLayout {
            id: rightSide
            anchors.right: parent.right
            height: parent.height
            spacing: 8
            // Something else going on besides the main thing
            ClawdIcon { visible: ClaudeStatus.busy.length > 0 && root.mode !== "busy"; unit: 1.25 }
            IslandIcon { visible: AwakeTimer.active && root.mode !== "awake"; text: "coffee"; iconSize: 15; color: root.colAmber }
            Rectangle {
                visible: root.view.level !== undefined
                implicitWidth: 56
                implicitHeight: 6
                radius: 3
                color: "#3a3a3c"
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, root.view.level ?? 0))
                    height: parent.height
                    radius: 3
                    color: root.view.color
                    Behavior on width { NumberAnimation { duration: 90 } }
                }
            }
            IslandText {
                visible: text !== ""
                Layout.maximumWidth: root.mode === "music" ? 110 : 150
                Layout.rightMargin: root.mode === "music" ? 0 : 4
                text: root.mode === "music" ? (root.player?.trackArtist ?? "") : root.view.level !== undefined ? Math.round(root.view.level * 100) : (root.view.value ?? "")
                color: root.view.strong ? root.view.color : root.view.level !== undefined ? root.colText : root.colDim
                font.weight: root.view.strong ? Font.DemiBold : Font.Medium
                font.features: { "tnum": 1 }
            }
            MouseArea { // play button; moving bars while playing, which turn into pause under the mouse
                id: playButton
                property double lastClick: 0
                visible: root.mode === "music"
                implicitWidth: 28 // as wide as the bars
                implicitHeight: 26
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                scale: pressed ? 0.88 : 1
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                onClicked: {
                    const t = Date.now();
                    if (t - lastClick < 350) return; // the click can arrive twice
                    lastClick = t;
                    root.player?.togglePlaying();
                }
                Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: playButton.containsMouse ? "#3a3a3c" : root.colTile; visible: !bars.visible }
                Spectrum { id: bars; anchors.centerIn: parent; visible: root.playing && !playButton.containsMouse; count: 6; height: 18 }
                IslandIcon { anchors.centerIn: parent; visible: !bars.visible; text: root.playing ? "pause" : "play_arrow" }
            }
        }
    }

    // ── Card ────────────────────────────────────────────────────────────
    component CardButton: MouseArea {
        id: cardButton
        required property string icon
        property real size: 40
        property real iconSize: 26
        implicitWidth: size
        implicitHeight: size
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        opacity: enabled ? 1 : 0.35
        scale: pressed ? 0.88 : containsMouse ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
        IslandIcon { anchors.centerIn: parent; text: cardButton.icon; iconSize: cardButton.iconSize }
    }
    component Tile: Rectangle {
        id: tile
        required property string icon
        required property color tint
        required property string heading
        required property string title
        required property string detail
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 72
        radius: 18
        color: root.colTile
        ColumnLayout {
            anchors { fill: parent; margins: 12; topMargin: 9; bottomMargin: 9 }
            spacing: 1
            RowLayout {
                spacing: 5
                ClawdIcon { visible: tile.icon === "clawd"; unit: 1 }
                IslandIcon { visible: tile.icon !== "clawd"; text: tile.icon; iconSize: 14; color: tile.tint }
                IslandText { Layout.fillWidth: true; text: tile.heading; font.pixelSize: Appearance.font.pixelSize.smaller; font.weight: Font.DemiBold; color: tile.tint }
            }
            IslandText { Layout.fillWidth: true; text: tile.title; font.weight: Font.Medium }
            IslandText { Layout.fillWidth: true; text: tile.detail; font.pixelSize: Appearance.font.pixelSize.smaller; color: root.colDim }
        }
    }
    component Toggle: MouseArea {
        id: toggleButton
        required property string icon
        required property string label
        property bool active: false
        property color tint: root.colText
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 44
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        scale: pressed ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: toggleButton.active ? toggleButton.tint : toggleButton.containsMouse ? "#2c2c2e" : root.colTile
            Behavior on color { ColorAnimation { duration: 160 } }
        }
        RowLayout {
            anchors.centerIn: parent
            spacing: 6
            IslandIcon { visible: text !== ""; text: toggleButton.icon; color: toggleButton.active ? "#000000" : root.colText }
            IslandText { text: toggleButton.label; font.weight: Font.DemiBold; color: toggleButton.active ? "#000000" : root.colText; font.features: { "tnum": 1 } }
        }
    }

    Item {
        anchors { fill: parent; topMargin: root.pillHeight }
        clip: true
        opacity: Math.max(0, Math.min(1, root.open * 1.6 - 0.6))
        visible: opacity > 0

        ColumnLayout {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(root.cardWidth, root.pillWidth) - 44
            spacing: 12
            Item { implicitHeight: 0 }

            // Music
            RowLayout {
                visible: root.player !== null
                spacing: 16
                Item {
                    implicitWidth: 112
                    implicitHeight: 112
                    RectangularShadow { anchors.fill: parent; radius: 18; blur: 30; color: ColorUtils.transparentize(root.accentNow, 0.55) }
                    Art { anchors.fill: parent; size: 112; radius: 18 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    RowLayout {
                        spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            IslandText { Layout.fillWidth: true; text: root.trackTitle; font.pixelSize: 19; font.weight: Font.Bold }
                            IslandText { Layout.fillWidth: true; text: root.player?.trackArtist ?? ""; font.pixelSize: Appearance.font.pixelSize.normal; color: root.accentNow }
                        }
                        Spectrum { visible: root.playing; count: 12; height: 30 }
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 22
                        CardButton { icon: "skip_previous"; iconSize: 32; enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
                        CardButton { icon: root.playing ? "pause" : "play_arrow"; size: 46; iconSize: 42; onClicked: root.player?.togglePlaying() }
                        CardButton { icon: "skip_next"; iconSize: 32; enabled: root.player?.canGoNext ?? false; onClicked: root.player.next() }
                    }
                }
            }
            RowLayout { // seek bar: click or drag
                visible: root.player !== null
                spacing: 10
                IslandText { Layout.preferredWidth: 34; text: root.clock(root.player?.position); font.pixelSize: Appearance.font.pixelSize.smaller; color: root.colDim; font.features: { "tnum": 1 } }
                MouseArea {
                    id: seek
                    Layout.fillWidth: true
                    implicitHeight: 16
                    hoverEnabled: true
                    enabled: root.player?.canSeek ?? false
                    preventStealing: true
                    readonly property real at: Math.max(0, Math.min(1, mouseX / width))
                    onReleased: root.player.position = at * root.player.length
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                        height: seek.containsMouse || seek.pressed ? 8 : 5
                        radius: height / 2
                        color: "#3a3a3c"
                        Behavior on height { NumberAnimation { duration: 120 } }
                        Rectangle {
                            width: parent.width * (seek.pressed ? seek.at : root.progress)
                            height: parent.height
                            radius: height / 2
                            color: root.accentNow
                        }
                    }
                }
                IslandText { Layout.preferredWidth: 34; horizontalAlignment: Text.AlignRight; text: root.clock(root.player?.length); font.pixelSize: Appearance.font.pixelSize.smaller; color: root.colDim; font.features: { "tnum": 1 } }
            }

            // No music: big clock
            RowLayout {
                visible: root.player === null
                Layout.fillWidth: true
                ColumnLayout {
                    spacing: -4
                    IslandText { text: DateTime.time; font.pixelSize: 46; font.weight: Font.Bold; font.family: Appearance.font.family.title; font.features: { "tnum": 1 } }
                    IslandText { text: Qt.locale().toString(DateTime.clock.date, "dddd, d MMMM"); color: root.colDim; font.pixelSize: Appearance.font.pixelSize.normal }
                }
                Item { Layout.fillWidth: true }
                Toggle { Layout.fillWidth: false; Layout.preferredWidth: 150; icon: "music_note"; label: Translation.tr("Open Spotify"); onClicked: Quickshell.execDetached(["spotify-launcher"]) }
            }

            // Claude and what's next
            RowLayout {
                spacing: 10
                Tile {
                    readonly property var session: ClaudeStatus.waiting[0] ?? ClaudeStatus.busy[0] ?? ClaudeStatus.sessions[ClaudeStatus.sessions.length - 1] ?? null
                    icon: "clawd"
                    tint: root.colClaude
                    heading: ClaudeStatus.sessions.length > 1 ? `Claude  ·  ${ClaudeStatus.sessions.length}` : "Claude"
                    title: session ? (session.name || "Claude") : Translation.tr("No sessions")
                    detail: !session ? Translation.tr("Nothing running") : session.status === "waiting" ? Translation.tr("Needs you")
                        : `${session.status === "busy" ? Translation.tr("Working") : Translation.tr("Idle")} ${root.ago(session.since)}`
                }
                Tile {
                    icon: UpNext.item?.icon ?? "event_available"
                    tint: UpNext.item?.soon ? root.colRed : root.colBlue
                    heading: UpNext.item?.kind === "deadline" ? Translation.tr("Next deadline") : Translation.tr("Up next")
                    title: UpNext.item?.title ?? Translation.tr("All clear")
                    detail: UpNext.item?.when ?? Translation.tr("Nothing coming up")
                }
            }

            // Quick actions
            RowLayout { // awake durations, after clicking "Awake"
                visible: root.pickAwake
                spacing: 8
                Repeater {
                    model: ["30m", "1h", "2h", "4h", "8h"]
                    delegate: Toggle {
                        required property string modelData
                        icon: ""
                        label: modelData
                        onClicked: { AwakeTimer.set(modelData); root.pickAwake = false; }
                    }
                }
                Toggle {
                    icon: AwakeTimer.active ? "" : "close"
                    label: AwakeTimer.active ? Translation.tr("Off") : ""
                    active: AwakeTimer.active
                    tint: root.colAmber
                    onClicked: { if (AwakeTimer.active) AwakeTimer.set("off"); root.pickAwake = false; }
                }
            }
            RowLayout {
                visible: !root.pickAwake
                spacing: 10
                Toggle {
                    icon: "timer"; tint: root.colAmber; active: TimerService.pomodoroRunning
                    label: active ? root.clock(TimerService.pomodoroSecondsLeft) : Translation.tr("Focus")
                    onClicked: TimerService.pomodoroRunning ? TimerService.resetPomodoro() : TimerService.togglePomodoro()
                }
                Toggle {
                    icon: "coffee"; tint: root.colAmber; active: AwakeTimer.active
                    label: active ? AwakeTimer.leftText : Translation.tr("Awake")
                    onClicked: root.pickAwake = true
                }
                Toggle {
                    icon: active ? "notifications_off" : "notifications"; active: Notifications.silent
                    label: active ? Translation.tr("Silent") : Translation.tr("Alerts on")
                    onClicked: { GlobalStates.dndUntil = 0; Notifications.silent = !Notifications.silent; }
                }
                Toggle {
                    icon: "videocam"; label: Translation.tr("Record")
                    onClicked: { root.pinned = false; root.hoverOpen = false; Quickshell.execDetached([Directories.recordScriptPath]); }
                }
            }
            Item { implicitHeight: 4 }
        }
    }

    IpcHandler {
        target: "island"
        enabled: root.monitor?.id === 0
        function toggle(): void { root.toggle(); }
        function awake(): void { root.pinned = true; root.pickAwake = true; } // open the card on the awake durations
    }
}
