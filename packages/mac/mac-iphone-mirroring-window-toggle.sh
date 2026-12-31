#!/usr/bin/env bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Toggle iPhone Mirroring
# @raycast.mode silent

# Optional parameters:
# @raycast.icon /System/Applications/iPhone Mirroring.app/Contents/Resources/AppIcon.icns
# @raycast.packageName Window Tools

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SOURCE="$SCRIPT_DIR/window-toggle/Sources/mac-iphone-mirroring.swift"
CACHE_DIR="$HOME/Library/Caches/dotfiles/window-toggle"
BIN="$CACHE_DIR/iphone-mirroring"

if [[ ! -x "$BIN" || "$SOURCE" -nt "$BIN" ]]; then
  mkdir -p "$CACHE_DIR"
  BUILD_PATH="$(mktemp "$CACHE_DIR/iphone-mirroring.XXXXXX")"
  trap 'rm -f -- "$BUILD_PATH"' EXIT
  /usr/bin/swiftc "$SOURCE" -o "$BUILD_PATH"
  mv -f -- "$BUILD_PATH" "$BIN"
fi

"$BIN"
