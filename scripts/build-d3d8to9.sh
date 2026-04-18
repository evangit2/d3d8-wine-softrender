#!/usr/bin/env bash
# build-d3d8to9.sh — Clone and build the d3d8to9 proxy DLL
# Output: build/d3d8.dll (copy this to your game directory)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/../build"
TOOLCHAIN="${SCRIPT_DIR}/../patches/i686-w64-mingw32.cmake"

# Check dependencies
if ! command -v i686-w64-mingw32-gcc &>/dev/null; then
    echo "ERROR: i686-w64-mingw32-gcc not found."
    echo "Install: sudo apt install gcc-mingw-w64-i686 (Debian/Ubuntu)"
    exit 1
fi

if ! command -v cmake &>/dev/null; then
    echo "ERROR: cmake not found."
    echo "Install: sudo apt install cmake"
    exit 1
fi

# Clone d3d8to9 if not already present
D3D8TO9_DIR="${SCRIPT_DIR}/../d3d8to9"
if [ ! -d "$D3D8TO9_DIR" ]; then
    echo "Cloning d3d8to9..."
    git clone --depth 1 https://github.com/crosire/d3d8to9.git "$D3D8TO9_DIR"
fi

# Build
echo "Building d3d8to9..."
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

cmake "$D3D8TO9_DIR" \
    -DCMAKE_TOOLCHAIN_FILE="$TOOLCHAIN" \
    -DCMAKE_BUILD_TYPE=Release

make -j"$(nproc 2>/dev/null || echo 4)"

if [ -f "d3d8.dll" ]; then
    echo ""
    echo "SUCCESS: d3d8.dll built at $(pwd)/d3d8.dll"
    echo ""
    echo "To use: copy d3d8.dll to the same directory as your game's .exe"
    echo "  cp d3d8.dll /path/to/game/d3d8.dll"
    echo ""
else
    echo "ERROR: Build failed — d3d8.dll not found"
    exit 1
fi