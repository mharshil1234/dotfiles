#!/usr/bin/env bash
# Run by hypridle after 15 idle minutes; hypridle kills it when there is activity again.
# Plugged in: stay awake (locked) for remote access. `awake 3h`: wait until that ends, then sleep.
online=/sys/class/power_supply/ADP1/online
file="/run/user/$(id -u)/awake-until"

grep -q 1 "$online" && exit 0
while until=$(cat "$file" 2>/dev/null); ((${until:-0} > $(date +%s))); do sleep 30; done
grep -q 1 "$online" && exit 0 # plugged in while waiting
systemctl suspend-then-hibernate || systemctl suspend
