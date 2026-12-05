#!/usr/bin/env bash
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER_DIR="$(cd "$SETUP_DIR/../.." && pwd)"
. "$INSTALLER_DIR/lib/lib.sh"

install_claude_code() {
  case "$1" in
    mac) mac ;;
    linux) linux ;;
    *) die "Unsupported OS: $1" ;;
  esac
}

mac() {
  brew_cask claude-code
}

linux() {
  has claude && return 0
  curl -fsSL https://claude.ai/install.sh | bash
}

install_claude_code "$1"
