import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Pending VTOP assignments, for the clock popup. The /vtop-due Claude skill writes the list
// (VTOP needs a manual login, so it can't refresh by itself). Hidden until the file exists.
Column {
    id: root
    property string filePath: `${FileUtils.trimFileProtocol(Directories.state)}/user/vtop-dues.json`
    property int maxShown: 5
    property var saved: null
    readonly property var today: DateTime.clock.date
    readonly property var pending: {
        if (!saved || !Array.isArray(saved.assignments)) return [];
        return saved.assignments
            .filter(a => !a.submitted && a.due && root.daysUntil(a.due) >= -7) // drop long-missed ones
            .sort((a, b) => a.due < b.due ? -1 : a.due > b.due ? 1 : 0);
    }
    readonly property int ageDays: saved?.fetched ? Math.max(0, -daysUntil(saved.fetched)) : 0

    function reload() { file.reload(); }

    function parseDay(text) { // "YYYY-MM-DD..." as a local date (Date.parse would read it as UTC)
        const p = text.slice(0, 10).split("-").map(Number);
        return new Date(p[0], p[1] - 1, p[2]);
    }
    function daysUntil(text) {
        const now = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        return Math.round((parseDay(text) - now) / 86400000);
    }
    function dueLabel(text) {
        const d = daysUntil(text);
        if (d < 0) return Translation.tr("Overdue");
        if (d === 0) return Translation.tr("Today");
        if (d === 1) return Translation.tr("Tomorrow");
        if (d < 7) return Qt.locale().toString(parseDay(text), "dddd");
        return Qt.locale().toString(parseDay(text), "d MMM");
    }

    visible: saved !== null
    spacing: 2

    FileView {
        id: file
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { root.saved = JSON.parse(file.text()); } catch (e) {}
        }
        onLoadFailed: root.saved = null
    }

    StyledPopupValueRow {
        icon: "assignment"
        label: Translation.tr("Assignments:")
        value: root.pending.length === 0 ? Translation.tr("Nothing pending") : `${root.pending.length}`
    }
    Repeater {
        model: root.pending.slice(0, root.maxShown)
        delegate: RowLayout {
            id: row
            required property var modelData
            readonly property int days: root.daysUntil(modelData.due)
            width: root.width
            spacing: 10
            StyledText {
                Layout.preferredWidth: 82
                text: root.dueLabel(row.modelData.due)
                font.weight: row.days <= 1 ? Font.Bold : Font.Normal
                color: row.days <= 0 ? Appearance.colors.colError : row.days <= 2 ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: `${row.modelData.course} · ${row.modelData.title}`
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
    }
    StyledText {
        visible: root.pending.length > root.maxShown || root.ageDays >= 2
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: root.ageDays >= 4 ? Appearance.colors.colError : Appearance.colors.colSubtext
        text: [
            root.pending.length > root.maxShown ? Translation.tr("%1 more").arg(root.pending.length - root.maxShown) : "",
            root.ageDays >= 2 ? Translation.tr("Checked %1 days ago, run /vtop-due").arg(root.ageDays) : ""
        ].filter(t => t).join(" · ")
    }
}
