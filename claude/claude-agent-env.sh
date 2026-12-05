#!/usr/bin/env bash
#
# Dotfiles agent-env (see .agents/agent-env.sh): make every Bash command in a Claude Code session load the agent environment.
# Run by claude/claude-session-start.sh, the SessionStart hook.
#
# Claude Code sources the file named by CLAUDE_ENV_FILE before each Bash command.
# This adds one line to that file that sources `.agents/agent-env.sh`, which brings in the user's zsh environment and the project's Node.
# SessionStart also fires on resume and compaction, so the line is added only once.
#
# @example
# CLAUDE_ENV_FILE=/tmp/session-env bash ~/.dotfiles/claude/claude-agent-env.sh
# cat /tmp/session-env # 'source "$HOME/.dotfiles/.agents/agent-env.sh"'
set -euo pipefail

source_line='source "$HOME/.dotfiles/.agents/agent-env.sh"'

[[ -n "${CLAUDE_ENV_FILE:-}" ]] || exit 0
grep -qxF "$source_line" "$CLAUDE_ENV_FILE" 2>/dev/null && exit 0
printf '%s\n' "$source_line" >>"$CLAUDE_ENV_FILE"
