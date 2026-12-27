pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Custom: state of the `awake` command (~/.local/bin/awake), which holds off the idle sleep on battery.
 */
Singleton {
    id: root
    property double until: 0 // ms since epoch
    property double now: Date.now()
    readonly property bool active: until > now
    readonly property int minutesLeft: active ? Math.ceil((until - now) / 60000) : 0
    readonly property string leftText: minutesLeft >= 60
        ? `${Math.floor(minutesLeft / 60)}h ${String(minutesLeft % 60).padStart(2, "0")}m` : `${minutesLeft}m`

    function set(duration) { // "1h", "45m", "off"
        Quickshell.execDetached(["bash", "-c", '"$HOME/.local/bin/awake" "$1"', "awake", duration]);
        soon.restart();
    }
    function refresh() { root.now = Date.now(); file.reload(); }

    FileView {
        id: file
        path: Qt.resolvedUrl(`${Quickshell.env("XDG_RUNTIME_DIR")}/awake-until`)
        printErrors: false
        onLoaded: root.until = (parseInt(file.text()) || 0) * 1000
        onLoadFailed: root.until = 0
    }
    Timer { id: soon; interval: 300; onTriggered: root.refresh() }
    Timer { interval: 15000; running: true; repeat: true; onTriggered: root.refresh() } // may be changed from a terminal or phone
}
