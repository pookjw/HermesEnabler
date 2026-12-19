#!/bin/bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: scripts/reload_nanotimekitcompaniond.sh [iPhone-UDID]

Restarts nanotimekitcompaniond on a connected iPhone and reopens the Watch app
so the queued AddFace/SelectFace watch-face sync messages are pushed to the
paired Apple Watch.

The UDID can be omitted when exactly one physical iPhone is connected.
Requires macOS, Xcode, and xcrun devicectl.

Environment:
  DEVICE_UDID  Optional iPhone UDID (used when no argument is given).
EOF
}

case "${1:-}" in
    -h|--help)
        usage
        exit 0
        ;;
esac

device="${1:-${DEVICE_UDID:-}}"
if [ -z "$device" ]; then
    device=$(xcrun devicectl list devices 2>/dev/null \
        | grep -E 'iPhone' \
        | grep -E 'physical' \
        | grep -oE '[0-9A-F]{8}-[0-9A-F]{16}' \
        | head -n 1 || true)
fi
if [ -z "$device" ]; then
    echo "No connected physical iPhone found. Pass its UDID:" >&2
    echo "  scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>" >&2
    exit 1
fi

echo "Device: $device"

pid=$(xcrun devicectl device info processes --device "$device" 2>/dev/null \
    | awk '/nanotimekitcompaniond/ { print $1; exit }' || true)

if [ -n "$pid" ]; then
    echo "Stopping nanotimekitcompaniond (pid $pid)..."
    xcrun devicectl device process terminate --device "$device" --pid "$pid" --kill
    sleep 1
else
    echo "nanotimekitcompaniond is not running; starting it through the Watch app."
fi

echo "Opening the Watch app (com.apple.Bridge)..."
xcrun devicectl device process launch --device "$device" com.apple.Bridge

echo "Waiting for nanotimekitcompaniond to push the sync queue to the watch..."
sleep 16

echo "Done. Put the watch on the wrist / wake it to see the selected face."
echo "If nothing changed, keep the watch near the iPhone, wake the watch and open the Watch app once more."
