#!/usr/bin/env bash
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER_DIR="$(cd "$APP_DIR/../.." && pwd)"
. "$INSTALLER_DIR/lib/lib.sh"

WAVE_REPOSITORY='https://github.com/g-moe/wave.git'
WAVE_SOURCE_DIR="$HOME/code/dev/wave"
WAVE_DATA_DIR="$HOME/Library/Application Support/Local Browser"
WAVE_CLOUD_DIR="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Wave"

install_wave() {
  case "$1" in
    mac) mac ;;
    linux) linux ;;
    *) die "Unsupported OS: $1" ;;
  esac
}

_clone() {
  [[ -d "$WAVE_SOURCE_DIR/.git" ]] && return 0
  [[ ! -e "$WAVE_SOURCE_DIR" ]] || die "Refusing to replace $WAVE_SOURCE_DIR"
  mkdir -p "$(dirname "$WAVE_SOURCE_DIR")"
  git clone "$WAVE_REPOSITORY" "$WAVE_SOURCE_DIR"
}

# Wave keeps this Mac's open tabs in browser-state.json beside it, so only the shared settings are linked
_configure() {
  safe_symlink_group Wave \
    "$WAVE_CLOUD_DIR/browser-settings.json" "$WAVE_DATA_DIR/browser-settings.json"
}

mac() {
  _clone
  _configure
}

linux() {
  :
}

install_wave "$1"
