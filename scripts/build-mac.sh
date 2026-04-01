#!/usr/bin/env bash
set -euo pipefail

BUNDLE_DIR="src-tauri/target/release/bundle"

usage() {
  echo "Usage: $0 [--dmg | --app | --all]"
  echo "  --app   Build .app bundle only (default)"
  echo "  --dmg   Build .dmg installer only"
  echo "  --all   Build all targets"
  exit 1
}

TARGET="${1:---app}"

case "$TARGET" in
  --app)  BUNDLES="app" ;;
  --dmg)  BUNDLES="dmg" ;;
  --all)  BUNDLES="" ;;  # no --bundles flag = all targets
  *)      usage ;;
esac

echo "==> Installing frontend deps"
pnpm install --frozen-lockfile

echo "==> Building ($TARGET)"
if [ -z "$BUNDLES" ]; then
  pnpm tauri build
else
  pnpm tauri build --bundles "$BUNDLES"
fi

echo ""
echo "==> Build artifacts:"
if [ -d "$BUNDLE_DIR/macos" ]; then
  find "$BUNDLE_DIR/macos" -name "*.app" | while read -r f; do
    echo "  .app  -> $f"
  done
fi
if [ -d "$BUNDLE_DIR/dmg" ]; then
  find "$BUNDLE_DIR/dmg" -name "*.dmg" | while read -r f; do
    echo "  .dmg  -> $f"
  done
fi
