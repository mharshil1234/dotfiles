pragma Singleton
pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Custom: the next calendar event or VTOP deadline, for the living island.
 * Events: scripts/calendar/upcoming-events.py. Deadlines: vtop-dues.json, written by the /vtop-due skill.
 */
Singleton {
    id: root
    property int deadlineDays: 0 // only show deadlines due today (raise it to see them N days earlier)
    property var events: []
    property var dues: []
    readonly property date today: DateTime.clock.date

    function daysUntil(text) {
        const p = text.slice(0, 10).split("-").map(Number);
        return Math.round((new Date(p[0], p[1] - 1, p[2]) - new Date(today.getFullYear(), today.getMonth(), today.getDate())) / 86400000);
    }
    readonly property var event: {
        const e = events.find(e => !e.allDay) ?? events[0];
        if (!e) return null;
        return { kind: "event", icon: "event", title: e.title, when: e.now ? Translation.tr("Now, until %1").arg(e.endTime)
            : e.day === "tomorrow" ? `${Translation.tr("Tomorrow")} ${e.time}`.trim() : e.allDay ? Translation.tr("Today") : e.time, soon: e.now || e.day === "today" };
    }
    readonly property var deadline: {
        const a = dues.filter(a => !a.submitted && a.due && daysUntil(a.due) >= 0 && daysUntil(a.due) <= deadlineDays)
            .sort((a, b) => a.due < b.due ? -1 : 1)[0];
        if (!a) return null;
        const d = daysUntil(a.due);
        return { kind: "deadline", icon: "assignment", title: `${a.course} ${a.title}`,
            when: d === 0 ? Translation.tr("Due today") : d === 1 ? Translation.tr("Due tomorrow") : Translation.tr("In %1 days").arg(d), soon: d <= 2 };
    }
    readonly property var item: event?.soon ? event : deadline?.soon ? deadline : (event ?? deadline)

    Process {
        id: eventsProc
        running: true
        command: ["bash", "-c", `"\${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/.venv/bin/python" "${FileUtils.trimFileProtocol(Directories.scriptPath)}/calendar/upcoming-events.py"`]
        stdout: StdioCollector { onStreamFinished: { try { root.events = JSON.parse(text).events ?? []; } catch (e) {} } }
    }
    Timer { interval: 5 * 60 * 1000; running: true; repeat: true; onTriggered: eventsProc.running = true }
    FileView {
        id: duesFile
        path: Qt.resolvedUrl(`${FileUtils.trimFileProtocol(Directories.state)}/user/vtop-dues.json`)
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.dues = JSON.parse(duesFile.text()).assignments ?? []; } catch (e) {} }
        onLoadFailed: root.dues = []
    }
}
