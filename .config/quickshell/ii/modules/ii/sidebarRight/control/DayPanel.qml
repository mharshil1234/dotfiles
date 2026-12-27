pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar
import "../calendar/calendar_layout.js" as CalendarLayout
import QtQuick
import QtQuick.Layouts

/** Calendar, to-do list and timers. The open tab and whether it's folded are remembered. */
Rectangle {
    id: root
    readonly property int tab: Persistent.states.sidebar.bottomGroup.tab
    readonly property bool folded: Persistent.states.sidebar.bottomGroup.collapsed
    readonly property int openTasks: Todo.list.filter(t => !t.done).length
    radius: 22
    color: Ui.tile
    clip: true
    implicitHeight: 52 + (folded ? 0 : 266)
    Behavior on implicitHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    RowLayout { // tabs
        id: tabs
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        height: 36
        spacing: 4
        Repeater {
            model: [Translation.tr("Calendar"), Translation.tr("To Do") + (root.openTasks > 0 ? ` · ${root.openTasks}` : ""), Translation.tr("Timer")]
            delegate: RoundButton {
                required property string modelData
                required property int index
                readonly property bool current: root.tab === index && !root.folded
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: modelData
                color: current ? Ui.track : "transparent"
                tint: current ? Ui.text : Ui.dim
                onClicked: { Persistent.states.sidebar.bottomGroup.tab = index; Persistent.states.sidebar.bottomGroup.collapsed = false; }
            }
        }
        RoundButton {
            icon: root.folded ? "expand_less" : "expand_more"
            color: "transparent"
            tint: Ui.dim
            onClicked: Persistent.states.sidebar.bottomGroup.collapsed = !root.folded
        }
    }
    Loader {
        anchors { left: parent.left; right: parent.right; top: tabs.bottom; margins: 14; topMargin: 6 }
        height: 248
        active: !root.folded
        sourceComponent: [calendar, todo, timer][root.tab] ?? calendar
    }

    Component {
        id: calendar
        Item {
            id: cal
            property int shift: 0
            readonly property date today: DateTime.clock.date
            readonly property var shown: { today; return CalendarLayout.getDateInXMonthsTime(shift); }
            readonly property var days: [].concat(...CalendarLayout.getCalendarLayout(shown, shift === 0))
            MouseArea { anchors.fill: parent; onWheel: event => cal.shift += event.angleDelta.y > 0 ? -1 : 1 }
            RowLayout {
                id: month
                width: parent.width
                height: 30
                spacing: 4
                IslandText { Layout.fillWidth: true; Layout.leftMargin: 10; text: cal.shown.toLocaleDateString(Qt.locale(), "MMMM yyyy"); font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.DemiBold }
                RoundButton { visible: cal.shift !== 0; size: 28; label: Translation.tr("Today"); color: Ui.track; onClicked: cal.shift = 0 }
                RoundButton { size: 28; icon: "chevron_left"; color: "transparent"; onClicked: cal.shift-- }
                RoundButton { size: 28; icon: "chevron_right"; color: "transparent"; onClicked: cal.shift++ }
            }
            Grid {
                anchors { top: month.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
                columns: 7
                Repeater {
                    model: CalendarLayout.weekDays
                    delegate: IslandText {
                        required property var modelData
                        width: cal.width / 7; height: 22
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        text: Translation.tr(modelData.day); color: Ui.faint
                        font.pixelSize: Appearance.font.pixelSize.smaller; font.weight: Font.DemiBold
                    }
                }
                Repeater {
                    model: cal.days
                    delegate: Item {
                        id: day
                        required property var modelData
                        required property int index
                        width: cal.width / 7; height: 32
                        Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 15; visible: day.modelData.today === 1; color: Ui.text }
                        IslandText {
                            anchors.centerIn: parent
                            text: day.modelData.day
                            font.weight: day.modelData.today === 1 ? Font.Bold : Font.Medium
                            font.features: { "tnum": 1 }
                            color: day.modelData.today === 1 ? "#000000" : day.modelData.today === -1 ? "#48484a" : day.index % 7 > 4 ? Ui.dim : Ui.text
                        }
                    }
                }
            }
        }
    }

    Component {
        id: todo
        ColumnLayout {
            spacing: 6
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 38
                radius: 19
                color: Ui.track
                IslandText { anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } visible: input.text === ""; text: Translation.tr("Add a task"); color: Ui.dim }
                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 16; rightMargin: 42 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: Ui.text
                    selectionColor: Ui.blue
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.small
                    function add() { if (text.trim() !== "") Todo.addTask(text.trim()); text = ""; }
                    onAccepted: add()
                }
                RoundButton { anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } size: 28; icon: "add"; color: input.text.trim() ? Ui.blue : "transparent"; colorHover: color; tint: input.text.trim() ? "#000000" : Ui.dim; onClicked: input.add() }
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: Todo.list.map((t, i) => ({ content: t.content, done: t.done, at: i })).sort((a, b) => a.done - b.done)
                delegate: Item {
                    id: task
                    required property var modelData
                    width: ListView.view.width
                    height: Math.max(36, name.implicitHeight + 12)
                    HoverHandler { id: taskHover }
                    RowLayout {
                        anchors.fill: parent
                        spacing: 6
                        RoundButton {
                            size: 30; iconSize: 21
                            icon: task.modelData.done ? "check_circle" : "radio_button_unchecked"
                            color: "transparent"
                            tint: task.modelData.done ? Ui.green : Ui.dim
                            onClicked: task.modelData.done ? Todo.markUnfinished(task.modelData.at) : Todo.markDone(task.modelData.at)
                        }
                        IslandText { id: name; Layout.fillWidth: true; text: task.modelData.content; wrapMode: Text.Wrap; maximumLineCount: 3; font.strikeout: task.modelData.done; color: task.modelData.done ? Ui.faint : Ui.text }
                        RoundButton { opacity: taskHover.hovered ? 1 : 0; size: 26; iconSize: 15; icon: "close"; color: "transparent"; colorHover: Ui.track; tint: Ui.dim; onClicked: Todo.deleteItem(task.modelData.at) }
                    }
                }
                IslandText { anchors.centerIn: parent; visible: Todo.list.length === 0; text: Translation.tr("No tasks"); color: Ui.dim }
            }
        }
    }

    Component {
        id: timer
        ColumnLayout {
            id: timers
            spacing: 8
            function two(n) { return String(Math.floor(n)).padStart(2, "0"); }
            function lap(t) { return `${two(t / 6000)}:${two(t / 100 % 60)}.${two(t % 100)}`; }
            component Clock: Rectangle {
                id: clock
                required property string title
                required property string time
                required property bool running
                property color tint: Ui.blue
                property bool canReset: true
                signal start()
                signal reset()
                property bool canLap: false
                signal lap()
                Layout.fillWidth: true
                implicitHeight: 82
                radius: 18
                color: "#2c2c2e"
                RowLayout {
                    anchors { fill: parent; leftMargin: 16; rightMargin: 14 }
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        IslandText { Layout.fillWidth: true; text: clock.title; color: Ui.dim; font.pixelSize: Appearance.font.pixelSize.smaller; font.weight: Font.Medium }
                        IslandText { Layout.fillWidth: true; text: clock.time; font.pixelSize: 30; font.weight: Font.Bold; font.family: Appearance.font.family.title; font.features: { "tnum": 1 } }
                    }
                    RoundButton { visible: clock.canLap; size: 40; iconSize: 20; icon: "flag"; color: Ui.track; colorHover: "#48484a"; onClicked: clock.lap() }
                    RoundButton { visible: clock.canReset; size: 40; iconSize: 20; icon: "restart_alt"; color: Ui.track; colorHover: "#48484a"; onClicked: clock.reset() }
                    RoundButton { size: 40; iconSize: 22; icon: clock.running ? "pause" : "play_arrow"; color: clock.tint; colorHover: Qt.lighter(clock.tint, 1.12); tint: "#000000"; onClicked: clock.start() }
                }
            }
            Clock {
                title: TimerService.pomodoroLongBreak ? Translation.tr("Long break") : TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus · round %1").arg(TimerService.pomodoroCycle + 1)
                time: `${timers.two(TimerService.pomodoroSecondsLeft / 60)}:${timers.two(TimerService.pomodoroSecondsLeft % 60)}`
                running: TimerService.pomodoroRunning
                tint: TimerService.pomodoroBreak ? Ui.green : Ui.amber
                canReset: TimerService.pomodoroRunning || TimerService.pomodoroBreak || TimerService.pomodoroCycle > 0 || TimerService.pomodoroSecondsLeft < TimerService.pomodoroLapDuration
                onStart: TimerService.togglePomodoro()
                onReset: TimerService.resetPomodoro()
            }
            Clock {
                title: Translation.tr("Stopwatch")
                time: timers.lap(TimerService.stopwatchTime)
                running: TimerService.stopwatchRunning
                canReset: TimerService.stopwatchTime > 0
                onStart: TimerService.toggleStopwatch()
                onReset: TimerService.stopwatchReset()
                canLap: TimerService.stopwatchRunning
                onLap: TimerService.stopwatchRecordLap()
            }
            ListView { // laps, newest first
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: Array.from(TimerService.stopwatchLaps ?? []).map((t, i, all) => ({ n: i + 1, t: t - (all[i - 1] ?? 0) })).reverse()
                delegate: RowLayout {
                    id: lapRow
                    required property var modelData
                    width: ListView.view.width
                    height: 24
                    IslandText { Layout.fillWidth: true; Layout.leftMargin: 16; text: Translation.tr("Lap %1").arg(lapRow.modelData.n); color: Ui.dim }
                    IslandText { Layout.rightMargin: 16; text: timers.lap(lapRow.modelData.t); font.features: { "tnum": 1 } }
                }
            }
        }
    }
}
