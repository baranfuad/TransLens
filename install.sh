#!/bin/bash
# Copy a built TransLens.app into /Applications.
# Usage: ./install.sh [Release|Debug]   (default: Release)
set -euo pipefail

CONFIG="${1:-Release}"
SRC="build/Build/Products/$CONFIG/TransLens.app"

if [ ! -d "$SRC" ]; then
    echo "TransLens.app not found at $SRC. Build it first: ./build.sh"
    exit 1
fi

osascript -e 'quit app "TransLens"' 2>/dev/null || true
rm -rf "/Applications/TransLens.app"
cp -R "$SRC" /Applications/
echo "Installed: /Applications/TransLens.app"
