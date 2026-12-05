#!/usr/bin/env bash
#
# Dotfiles Claude Code SessionStart hook: run each start-of-session step from the dotfiles.
# claude/settings.json runs this file; add a new step here instead of adding another hook there.
#
# Steps:
# 1. Load the agent environment in every Bash command (claude/claude-agent-env.sh)
#
# @example
# CLAUDE_ENV_FILE=/tmp/session-env bash ~/.dotfiles/claude/claude-session-start.sh
set -euo pipefail

CLAUDE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load the agent environment in every Bash command
bash "$CLAUDE_DIR/claude-agent-env.sh"
