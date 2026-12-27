pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.functions
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

/** Date, events (iCal links in ~/.config/illogical-impulse/calendars.txt), VTOP assignments and tasks. */
StyledPopup {
    id: root
    black: true
    property var calendar: ({ configured: false, events: [] })
    readonly property var tasks: Todo.list.filter(t => !t.done)
    readonly property int maxTasks: 5
    onActiveChanged: if (active) calendarProc.running = true // refresh when the popup opens

    ColumnLayout {
        anchors.centerIn: parent
        width: 330
        spacing: 10

        Process {
            id: calendarProc
            running: true
            command: ["bash", "-c", `"\${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/.venv/bin/python" "${FileUtils.trimFileProtocol(Directories.scriptPath)}/calendar/upcoming-events.py"`]
            stdout: StdioCollector { onStreamFinished: { try { root.calendar = JSON.parse(text); } catch (e) {} } }
        }
        Timer { running: true; repeat: true; interval: 5 * 60 * 1000; onTriggered: calendarProc.running = true } // downloads are cached for 10 min

        RowLayout {
            Layout.preferredWidth: 330
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                IslandText { Layout.fillWidth: true; text: Qt.locale().toString(DateTime.clock.date, "dddd"); font.weight: Font.Medium; color: "#ff5d55" }
                IslandText { Layout.fillWidth: true; text: Qt.locale().toString(DateTime.clock.date, "d MMMM yyyy"); font.pixelSize: 22; font.weight: Font.Bold; font.family: Appearance.font.family.title }
            }
            IslandText { Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 4; text: Translation.tr("Up %1").arg(DateTime.uptime); color: "#98989f"; font.pixelSize: Appearance.font.pixelSize.smaller }
        }

        PopupTile {
            visible: root.calendar.configured
            icon: "event"; tint: "#5eb0ff"
            title: Translation.tr("Events")
            value: root.calendar.events.length === 0 ? Translation.tr("Nothing today or tomorrow") : ""
            Repeater {
                model: root.calendar.events
                delegate: RowLayout {
                    id: event
                    required property var modelData
                    readonly property color shade: modelData.now ? "#5eb0ff" : "#98989f"
                    Layout.fillWidth: true
                    spacing: 10
                    IslandText {
                        Layout.preferredWidth: 132
                        text: (event.modelData.day === "today" ? "" : `${Translation.tr("Tomorrow")} `) + (event.modelData.allDay ? (event.modelData.day === "today" ? Translation.tr("All day") : "") : event.modelData.time)
                        font.features: { "tnum": 1 }
                        color: event.shade
                    }
                    IslandText { Layout.fillWidth: true; text: event.modelData.title; font.weight: event.modelData.now ? Font.Bold : Font.Normal }
                }
            }
        }
        VtopDues {}
        PopupTile {
            icon: "checklist"; tint: "#32d74b"
            title: Translation.tr("To Do")
            value: root.tasks.length === 0 ? Translation.tr("No tasks") : root.tasks.length
            Repeater {
                model: root.tasks.slice(0, root.maxTasks)
                delegate: RowLayout {
                    id: task
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle { implicitWidth: 5; implicitHeight: 5; radius: 3; color: "#98989f"; Layout.leftMargin: 6; Layout.rightMargin: 6 }
                    IslandText { Layout.fillWidth: true; text: task.modelData.content }
                }
            }
            IslandText { visible: root.tasks.length > root.maxTasks; text: Translation.tr("%1 more").arg(root.tasks.length - root.maxTasks); color: "#98989f"; font.pixelSize: Appearance.font.pixelSize.smaller }
        }
    }
}
