#!/usr/bin/env bash
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER_DIR="$(cd "$SETUP_DIR/../.." && pwd)"
ROOT_DIR="$(cd "$INSTALLER_DIR/../.." && pwd)"
. "$INSTALLER_DIR/lib/lib.sh"

configure_agent_shell() {
  case "$1" in
    mac) mac ;;
    linux) linux ;;
    *) die "Unsupported OS: $1" ;;
  esac
}

# Dotfiles agent-env (see .agents/agent-env.sh): a login bash started by an agent, such as Cursor's, loads the agent environment.
# The profile keeps reading ~/.profile, so every other login bash works as before.
_configure() {
  safe_symlink_group 'Agent shell' \
    "$ROOT_DIR/.agents/agent-bash-profile.sh" "$HOME/.bash_profile"
}

mac() {
  _configure
}

linux() {
  _configure
}

configure_agent_shell "$1"
