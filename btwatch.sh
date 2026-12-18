#!/bin/bash
# btwatch - watch a Bluetooth device's connection status on macOS.
# Usage: btwatch.sh [-i SECONDS] [-l LOGFILE]     (default interval: 30s)
# Needs: jq (brew install jq). Uses built-in system_profiler.

INTERVAL=30
LOG=""
while getopts "i:l:h" opt; do
  case $opt in
    i) INTERVAL=$OPTARG ;;
    l) LOG=$OPTARG ;;
    *) echo "Usage: $0 [-i seconds] [-l logfile]"; exit 1 ;;
  esac
done
[[ "$INTERVAL" =~ ^[0-9]+$ && $INTERVAL -gt 0 ]] || { echo "Interval must be a positive integer"; exit 1; }
command -v jq >/dev/null || { echo "jq required: brew install jq"; exit 1; }

# Prints "Name<TAB>Address<TAB>connected|disconnected" for every paired device
list_devices() {
  system_profiler SPBluetoothDataType -json 2>/dev/null | jq -r '
    .SPBluetoothDataType[0] as $b
    | ( ($b.device_connected     // [])[] | to_entries[0] | [.key, .value.device_address, "connected"] ),
      ( ($b.device_not_connected // [])[] | to_entries[0] | [.key, .value.device_address, "disconnected"] )
    | @tsv'
}

devices=$(list_devices)
[[ -z "$devices" ]] && { echo "No paired Bluetooth devices found."; exit 1; }

echo "Paired Bluetooth devices:"
i=1
while IFS=$'\t' read -r name addr state; do
  printf "  %2d) %-30s %s  [%s]\n" "$i" "$name" "$addr" "$state"
  i=$((i+1))
done <<< "$devices"

read -rp "Pick a device number: " choice
sel=$(sed -n "${choice}p" <<< "$devices")
[[ -z "$sel" ]] && { echo "Invalid choice."; exit 1; }
NAME=$(cut -f1 <<< "$sel"); ADDR=$(cut -f2 <<< "$sel")

echo
echo "Watching '$NAME' ($ADDR) every ${INTERVAL}s. Ctrl-C to stop."
echo

prev=""; since=$(date +%s)
fmt() { local s=$1; printf "%dh %dm %ds" $((s/3600)) $((s%3600/60)) $((s%60)); }

while true; do
  state=$(list_devices | awk -F'\t' -v a="$ADDR" '$2==a {print $3}')
  [[ -z "$state" ]] && state="unknown"
  now=$(date +%s)
  ts=$(date '+%Y-%m-%d %H:%M:%S')
  if [[ "$state" != "$prev" ]]; then
    [[ -n "$prev" ]] && change=" *** CHANGED: $prev -> $state (was $prev for $(fmt $((now-since)))) ***" || change=""
    since=$now; prev=$state
  else
    change=""
  fi
  line="$ts  $NAME  $state  (for $(fmt $((now-since))))$change"
  echo "$line"
  [[ -n "$LOG" ]] && echo "$line" >> "$LOG"
  [[ -n "$change" && "$state" != "connected" ]] && printf '\a'
  sleep "$INTERVAL"
done
