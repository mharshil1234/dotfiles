#!/usr/bin/env bash
# Default to the balanced power profile at login and after every plug/unplug.
# A manually chosen profile (e.g. power-saver) stays until the next plug/unplug.
online=/sys/class/power_supply/ADP1/online
sock="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock"
[[ -r $online && -S $sock ]] || exit 1

# One watcher per Hyprland session
exec 9>"$XDG_RUNTIME_DIR/power-source-$HYPRLAND_INSTANCE_SIGNATURE.lock"
flock -n 9 || exit 0

exec 3< <(exec 9>&-; exec udevadm monitor --udev --subsystem-match=power_supply)
watcher=$!
trap 'kill "$watcher" 2>/dev/null' EXIT

last=
while [[ -S $sock ]]; do
    now=$(<"$online")
    if [[ $now != "$last" ]]; then powerprofilesctl set balanced; last=$now; fi
    # Wake on a power event; the 60 s timeout covers missed events and session exit
    read -r -t 60 -u 3 _
    (($? == 1)) && sleep 60 # udevadm ended: fall back to polling
done
