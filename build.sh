#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

usage() { echo "Usage: $0 [--build | --test | --install]"; exit 1; }

xcode() { xcodebuild -project Pomodoro.xcodeproj -scheme Pomodoro -derivedDataPath build -quiet "$@"; }
build_release() { xcode -configuration Release build; }

APP="build/Build/Products/Release/Pomodoro.app"

INSTALLED="${INSTALL_DIR:-/Applications}/Pomodoro.app"

# The Tauri app has the same name, so only our own app is replaced.
check_replaceable() {
  [ -e "$INSTALLED" ] || return 0
  local id
  id=$(defaults read "$INSTALLED/Contents/Info" CFBundleIdentifier 2>/dev/null || true)
  if [ "$id" != com.pomodoro.mac ]; then
    echo "$INSTALLED is a different app (${id:-unknown}). Move it away, then rerun." >&2
    exit 1
  fi
}

# The app saves a running session on SIGTERM and restores it paused.
quit_installed() {
  local pids
  pids=$(pgrep -f "^$INSTALLED/Contents/MacOS/Pomodoro" || true)
  [ -n "$pids" ] || return 0
  kill $pids
  for _ in {1..50}; do
    kill -0 $pids 2>/dev/null || return 0
    sleep 0.1
  done
  echo "Pomodoro didn't quit. Close any open alert in it, then rerun." >&2
  exit 1
}

install_app() {
  check_replaceable
  build_release
  quit_installed
  if [ -e "$INSTALLED" ]; then trash "$INSTALLED"; fi
  ditto "$APP" "$INSTALLED"
  open "$INSTALLED"
  echo "Installed $INSTALLED"
}

case "${1:---build}" in
  --build) build_release; echo "$PWD/$APP" ;;
  --test) xcode test ;;
  --install) install_app ;;
  *) usage ;;
esac
