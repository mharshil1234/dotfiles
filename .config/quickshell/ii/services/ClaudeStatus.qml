pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

/**
 * Custom: status of running Claude Code sessions, for the living island.
 * Claude Code keeps one JSON file per session in ~/.claude/sessions; this only reads them.
 */
Singleton {
    id: root
    property string folderPath: `${FileUtils.trimFileProtocol(Directories.home)}/.claude/sessions`
    property var byPid: ({})
    property var lastStatus: ({}) // survives model resets, so "finished" isn't missed or repeated
    readonly property var sessions: Object.values(byPid).sort((a, b) => a.since - b.since)
    readonly property var waiting: sessions.filter(s => s.status === "waiting")
    readonly property var busy: sessions.filter(s => s.status === "busy")
    signal finished(string name)

    function put(pid, entry) {
        const before = lastStatus[pid];
        lastStatus[pid] = entry.status;
        const next = Object.assign({}, byPid);
        next[pid] = entry;
        byPid = next;
        if (before === "busy" && entry.status === "idle") root.finished(entry.name);
    }
    function drop(pid) {
        if (!(pid in byPid)) return;
        const next = Object.assign({}, byPid);
        delete next[pid];
        byPid = next;
    }

    FolderListModel {
        id: files
        folder: `file://${root.folderPath}`
        nameFilters: ["*.json"]
        showDirs: false
    }
    Instantiator {
        model: files
        delegate: Scope {
            id: session
            required property string filePath
            required property string fileBaseName
            property string pid: fileBaseName
            property var info: null
            property bool alive: true

            function publish() {
                const parked = (info?.status ?? "idle") === "idle" && (info?.kind === "bg" || !info?.promptedAt); // background worker, or opened but never used
                if (!info || info.spare || parked || !alive) { root.lastStatus[pid] = "idle"; root.drop(pid); return; }
                root.put(pid, {
                    name: info.nameSource === "derived" || !info.name ? (info.cwd ?? "").split("/").pop() : info.name,
                    status: info.status ?? "idle",
                    since: info.statusUpdatedAt ?? info.startedAt ?? 0
                });
            }
            Component.onDestruction: root.drop(pid)

            FileView {
                id: file
                path: Qt.resolvedUrl(session.filePath)
                watchChanges: true
                printErrors: false
                onFileChanged: reload()
                onLoaded: {
                    try { session.info = JSON.parse(file.text()); } catch (e) { return; } // half-written: next change fixes it
                    session.publish();
                }
            }
            // A crashed session leaves its file behind: check that the process still exists
            FileView {
                id: proc
                path: Qt.resolvedUrl(`/proc/${session.pid}/comm`)
                printErrors: false
                onLoaded: session.alive = true
                onLoadFailed: { session.alive = false; session.publish(); }
            }
            Timer {
                interval: 10000
                repeat: true
                running: session.alive && (session.info?.status ?? "idle") !== "idle"
                onTriggered: proc.reload()
            }
        }
    }
}
