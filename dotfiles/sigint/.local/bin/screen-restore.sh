#!/bin/sh
# Restore screen brightness on resume from idle dim.
# If screen-dim.sh marked "skip" or is still running, handle accordingly.
# Invoked by hypridle on-resume.
# When ALS auto-brightness.service owns the backlight, ask it to undim instead.

RUN_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# Serialize with screen-dim.sh so a quick resume cannot interleave with a dim.
exec 9>"$RUN_DIR/screen-dim.lock" || exit 1
flock 9

if systemctl --user is-active --quiet auto-brightness.service; then
    exec auto-brightness undim
fi

STATE_FILE="$RUN_DIR/screen-dim-state"
PID_FILE="$RUN_DIR/screen-dim.pid"

# Kill a dim still in progress
if [ -f "$PID_FILE" ]; then
    kill "$(cat "$PID_FILE")" 2>/dev/null
    rm -f "$PID_FILE"
fi

if [ ! -f "$STATE_FILE" ]; then
    exit 0
fi

saved=$(cat "$STATE_FILE")
rm -f "$STATE_FILE"

[ "$saved" = "skip" ] && exit 0

brightnessctl -q set "$saved"
