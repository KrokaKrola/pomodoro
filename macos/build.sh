#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

usage() { echo "Usage: $0 [--build | --test | --install]"; exit 1; }

xcode() { xcodebuild -project Pomodoro.xcodeproj -scheme Pomodoro -derivedDataPath build -quiet "$@"; }
build_release() { xcode -configuration Release build; }

APP="build/Build/Products/Release/Pomodoro.app"

case "${1:---build}" in
  --build) build_release; echo "$PWD/$APP" ;;
  --test) xcode test ;;
  --install)
    build_release
    # Same name as the Tauri app, so never overwrite silently.
    if [ -e /Applications/Pomodoro.app ]; then
      echo "/Applications/Pomodoro.app already exists. Quit it, move it to the Trash, then rerun." >&2
      exit 1
    fi
    ditto "$APP" /Applications/Pomodoro.app
    ;;
  *) usage ;;
esac
