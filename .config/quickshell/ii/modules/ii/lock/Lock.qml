pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.panels.lock
import QtQuick
import Quickshell
import Quickshell.Hyprland

LockScreen {
    id: root

    // Monitor name -> workspace id to restore on unlock (set when locking)
    property var savedWorkspaces: ({})

    Timer {
        id: restoreTimer
        interval: 150
        repeat: false
        onTriggered: {
            // One sequential script so the dispatches can't race each other
            var batch = ""
            for (var j = 0; j < Quickshell.screens.length; ++j) {
                var monName = Quickshell.screens[j].name
                var wsId = root.savedWorkspaces[monName]
                if (wsId !== undefined) {
                    batch += `hyprctl dispatch 'hl.dsp.focus({monitor="${monName}"})'; hyprctl dispatch 'hl.dsp.focus({workspace=${wsId}})';`
                }
            }
            // Refocus the window that had focus when locking (address saved by the lock batch)
            batch += `f="\${XDG_RUNTIME_DIR:-/tmp}/ii-lock-window"; a=$(cat "$f" 2>/dev/null); [ -n "$a" ] && hyprctl dispatch "hl.dsp.focus({window=\\"address:$a\\"})"; rm -f "$f";`
            // Nudge the cursor so pointer focus is recomputed (otherwise clicks can go nowhere)
            batch += `p=$(hyprctl cursorpos); x=\${p%%,*}; y=\${p##* }; hyprctl dispatch "hl.dsp.cursor.move({x=$((x+1)),y=$y})"; hyprctl dispatch "hl.dsp.cursor.move({x=$x,y=$y})";`
            Quickshell.execDetached(["bash", "-c", batch])
        }
    }

    lockSurface: LockSurface {
        context: root.context
    }

    // Single batch for lock and unlock so we don't race multiple hyprctl calls
    Connections {
        target: GlobalStates
        function onScreenLockedChanged() {
            if (GlobalStates.screenLocked) {
                // Lock: save workspace per monitor and move all to temp workspace in one batch
                var next = {}
                // Save the focused window first so unlock can refocus it
                var batch = `hyprctl -j activewindow | grep -m1 '"address"' | cut -d'"' -f4 > "\${XDG_RUNTIME_DIR:-/tmp}/ii-lock-window"; `
                for (var i = 0; i < Quickshell.screens.length; ++i) {
                    var mon = Quickshell.screens[i].name
                    var mData = HyprlandData.monitors.find(m => m.name === mon)
                    if (mData?.activeWorkspace == undefined) {
                        return;
                    }
                    var ws = (mData?.activeWorkspace?.id ?? 1)
                    next[mon] = ws
                    batch += `hyprctl dispatch 'hl.dsp.focus({monitor="${mon}"})'; hyprctl dispatch 'hl.dsp.focus({workspace=${2147483647 - ws}})';`
                }
                root.savedWorkspaces = next
                Quickshell.execDetached(["bash", "-c", batch])
            } else {
                restoreTimer.start()
                // Tell startup scripts the screen was unlocked (spotify-after-unlock.sh waits for this)
                Quickshell.execDetached(["bash", "-c", "touch \"${XDG_RUNTIME_DIR:-/tmp}/ii-unlocked\""])
            }
        }
    }

    // Push everything down (visual only; workspace switch is in Connections above)
    Variants {
        model: Quickshell.screens
        delegate: Scope {
            required property ShellScreen modelData
            property bool shouldPush: GlobalStates.screenLocked
            property string targetMonitorName: modelData.name
            property int verticalMovementDistance: modelData.height
            property int horizontalSqueeze: modelData.width * 0.2
        }
    }
}
