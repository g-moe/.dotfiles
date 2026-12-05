#!/usr/bin/env bash
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER_DIR="$(cd "$SETUP_DIR/../.." && pwd)"
. "$INSTALLER_DIR/lib/lib.sh"

KEYCHAIN_LOCKED_STATUS=36

install_cursor_cli() {
  case "$1" in
    mac) mac ;;
    linux) linux ;;
    *) die "Unsupported OS: $1" ;;
  esac
}

_install() {
  # Use the vendor installer only when the stable executable is missing.
  # It supplies both agent and cursor-agent under ~/.local/bin.
  if [[ ! -x "$HOME/.local/bin/cursor-agent" ]]; then
    curl -fsSL https://cursor.com/install | bash
  fi
}

# Check the installed CLI on first and repeat runs without starting login.
_check_version() {
  "$HOME/.local/bin/cursor-agent" --version
}

# Every Cursor command, even --version, needs the macOS login keychain, which stays locked in an ssh session such as ssh-fleet.
# A locked keychain only blocks running the CLI, so check the installed version folder instead and say why.
_check_installed_files() {
  local cli_path version_dir

  cli_path="$(realpath "$HOME/.local/bin/cursor-agent")" || die 'The Cursor CLI link is broken.'
  [[ -x "$cli_path" ]] || die "The Cursor CLI at $cli_path is not executable."
  version_dir="$(dirname "$cli_path")"
  log "Cursor CLI installed (${version_dir##*/}); not run because the macOS login keychain is locked."
}

_is_login_keychain_locked() {
  local status=0

  security show-keychain-info "$HOME/Library/Keychains/login.keychain-db" >/dev/null 2>&1 || status=$?
  [[ "$status" == "$KEYCHAIN_LOCKED_STATUS" ]]
}

mac() {
  _install
  if _is_login_keychain_locked; then
    _check_installed_files
  else
    _check_version
  fi
}

linux() {
  _install
  _check_version
}

install_cursor_cli "$1"
