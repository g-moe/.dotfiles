#!/usr/bin/env bash
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER_DIR="$(cd "$SETUP_DIR/../.." && pwd)"
. "$INSTALLER_DIR/lib/lib.sh"

PNPM_DIR="$HOME/.local/lib/pnpm"

install_agent_tools() {
  case "$1" in
    mac) mac ;;
    linux) linux ;;
    *) die "Unsupported OS: $1" ;;
  esac
}

# Dotfiles agent-env (see .agents/agent-env.sh): agents run commands in bash 5, and macOS only ships bash 3.2.
# Homebrew's bash is never made a login shell; it only comes first on PATH.
# pnpm is installed once, outside nvm, so a new Node version can't leave it missing.
mac() {
  brew_formula bash ripgrep fd shellcheck ffmpeg pnpm
}

linux() {
  apt_install ripgrep fd-find shellcheck ffmpeg
  mkdir -p "$HOME/.local/bin"
  # Debian names the fd command `fdfind`.
  safe_symlink_group 'fd' /usr/bin/fdfind "$HOME/.local/bin/fd"
  _install_pnpm_linux
}

# pnpm has no apt package; its release archive holds the `pnpm` binary next to the `dist/` folder it needs.
_install_pnpm_linux() {
  local archive asset_arch

  case "$LINUX_ARCH" in
    amd64) asset_arch=x64 ;;
    arm64) asset_arch=arm64 ;;
    *) die "pnpm has no Linux build for $LINUX_ARCH" ;;
  esac
  archive="$(download_github_asset pnpm/pnpm "^pnpm-linux-${asset_arch}\\.tar\\.gz$" .tar.gz)"
  rm -rf "$PNPM_DIR"
  mkdir -p "$PNPM_DIR"
  tar -xzf "$archive" -C "$PNPM_DIR"
  rm -f "$archive"
  safe_symlink_group 'pnpm' "$PNPM_DIR/pnpm" "$HOME/.local/bin/pnpm"
}

install_agent_tools "$1"
