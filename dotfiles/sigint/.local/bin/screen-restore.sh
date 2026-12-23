#!/bin/sh
# Restore screen brightness on resume from idle dim.
# If screen-dim.sh marked "skip" or is still running, handle accordingly.
# Invoked by hypridle on-resume.
# When ALS auto-brightness.service owns the backlight, ask it to undim instead.

if systemctl --user is-active --quiet auto-brightness.service; then
    exec auto-brightness undim
fi

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}"
STATE_FILE="$CACHE_DIR/screen-dim-state"
PID_FILE="$CACHE_DIR/screen-dim.pid"

mkdir -p "$CACHE_DIR" 2>/dev/null || {
    echo "screen-restore: cannot create $CACHE_DIR" >&2
    exit 1
}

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
