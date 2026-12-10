#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP="$PWD/build/AirPodsMotionLab.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp src/Info.plist "$APP/Contents/Info.plist"
cp web/index.html "$APP/Contents/Resources/index.html"
xcrun swiftc -swift-version 5 -O src/main.swift -o "$APP/Contents/MacOS/AirPodsMotionLab" -framework AppKit -framework CoreMotion -framework Network
codesign --force --sign - "$APP"
if [[ "${1:-}" == "--memoji" ]]; then
  xcrun clang -fblocks -O2 -Wno-objc-multiple-method-names src/memoji-server.m -o build/memoji-server -framework Foundation -framework AppKit
fi
echo "Build complete: $APP"
