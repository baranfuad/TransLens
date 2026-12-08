#!/bin/bash
# Build TransLens with xcodebuild.
# Usage: ./build.sh [--release|-r] [--debug|-d]   (default: Release)
set -euo pipefail

CONFIG="Release"
while [[ $# -gt 0 ]]; do
    case "$1" in
        -d|--debug)   CONFIG="Debug" ;;
        -r|--release) CONFIG="Release" ;;
        *) echo "Usage: ./build.sh [--release|-r] [--debug|-d]"; exit 1 ;;
    esac
    shift
done

echo "Building TransLens ($CONFIG)..."
xcodebuild build \
    -project TransLens.xcodeproj \
    -scheme TransLens \
    -configuration "$CONFIG" \
    -destination 'platform=macOS' \
    -derivedDataPath build

echo "Built: build/Build/Products/$CONFIG/TransLens.app"
