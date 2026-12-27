#!/usr/bin/env bash
# Details for the bar's stats card (StatsIsland.qml), printed as JSON: disk space and the apps using the most memory.
# Memory per app = resident minus shared pages, so shared libraries aren't counted once per process.
read -r used avail < <(df -B1 --output=used,avail / | tail -1)
apps=$(for d in /proc/[0-9]*; do
    { read -r _ res shr _ < "$d/statm" && read -r name < "$d/comm" && printf '%s\t%s\n' "$((res - shr))" "$name"; } 2>/dev/null
done | awk -F'\t' -v page="$(getconf PAGESIZE)" '{ m[$2] += $1 } END { for (n in m) printf "%.0f\t%s\n", m[n] * page, n }' | sort -rn | head -4 |
    jq -Rnc '[inputs | split("\t") | {bytes: (.[0] | tonumber), name: .[1]}]')
printf '{"diskUsed":%s,"diskFree":%s,"apps":%s}\n' "$used" "$avail" "${apps:-[]}"
