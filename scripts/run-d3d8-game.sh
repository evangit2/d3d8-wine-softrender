#!/usr/bin/env bash
# run-d3d8-game.sh — Run a D3D8 game under Wine with software rendering
# Usage: ./run-d3d8-game.sh <game.exe> [resolution] [timeout_seconds]
#
# Requires: wine, xvfb, xdotool, scrot, d3d8.dll proxy in game dir

set -euo pipefail

GAME_EXE="${1:?Usage: run-d3d8-game.sh <game.exe> [WxH] [timeout]}"
RESOLUTION="${2:-800x600}"
TIMEOUT="${3:-30}"
SCREENSHOT_DIR="./screenshots"

# Parse resolution
WIDTH="${RESOLUTION%x*}"
HEIGHT="${RESOLUTION#*x}"
DEPTH=16

# Setup display
DISPLAY_NUM=99
XVFB_PID=""

cleanup() {
    # Kill wine and Xvfb on exit
    killall -9 wine wineserver 2>/dev/null || true
    if [ -n "$XVFB_PID" ]; then
        kill "$XVFB_PID" 2>/dev/null || true
    fi
    echo "Cleanup done."
}
trap cleanup EXIT

# Check d3d8.dll proxy exists
GAME_DIR="$(dirname "$(realpath "$GAME_EXE")")"
if [ ! -f "$GAME_DIR/d3d8.dll" ]; then
    echo "WARNING: d3d8.dll proxy not found in $GAME_DIR"
    echo "The game will likely fail with D3DERR_NOTAVAILABLE."
    echo "Build d3d8to9 and copy d3d8.dll to the game directory."
    echo ""
fi

# Start Xvfb
echo "Starting Xvfb at ${WIDTH}x${HEIGHT}x${DEPTH}..."
Xvfb :$DISPLAY_NUM -screen 0 "${WIDTH}x${HEIGHT}x${DEPTH}" &>/dev/null &
XVFB_PID=$!
sleep 1

# Verify llvmpipe
RENDERER=$(DISPLAY=:$DISPLAY_NUM LIBGL_ALWAYS_SOFTWARE=1 glxinfo 2>/dev/null | grep "OpenGL renderer string" | cut -d: -f2- | xargs || echo "unknown")
echo "OpenGL renderer: $RENDERER"
if [[ "$RENDERER" != *"llvmpipe"* ]]; then
    echo "WARNING: llvmpipe not detected. Software rendering may not work."
    echo "Install libgl1-mesa-dri:i386 (Debian/Ubuntu) or mesa-dri-drivers.i686 (Fedora)"
fi

# Create screenshot dir
mkdir -p "$SCREENSHOT_DIR"
BASENAME="$(basename "$GAME_EXE" .exe)"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

# Launch game
echo "Launching $GAME_EXE..."
export DISPLAY=:$DISPLAY_NUM
export LIBGL_ALWAYS_SOFTWARE=1
export WINEDEBUG=-all

wine "$GAME_EXE" &>/dev/null &
WINE_PID=$!

# Take screenshots at intervals
ELAPSED=0
INTERVAL=5
SHOT_NUM=0

while [ $ELAPSED -lt $TIMEOUT ]; do
    sleep $INTERVAL
    ELAPSED=$((ELAPSED + INTERVAL))
    SHOT_NUM=$((SHOT_NUM + 1))
    SHOT_FILE="${SCREENSHOT_DIR}/${BASENAME}_${TIMESTAMP}_${SHOT_NUM}.png"
    DISPLAY=:$DISPLAY_NUM scrot "$SHOT_FILE" 2>/dev/null && \
        echo "Screenshot $SHOT_NUM: $SHOT_FILE (${ELAPSED}s)" || \
        echo "Screenshot $SHOT_NUM failed"
done

echo "Done. Screenshots saved to $SCREENSHOT_DIR/"