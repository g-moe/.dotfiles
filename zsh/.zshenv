# Dotfiles agent-env (see .agents/agent-env.sh): run agent commands in bash with this zsh's environment and none of its behavior.
# Each agent marks the commands it runs: Claude Code and Codex set LC_AGENT_SHELL, Pi sets PI_CODING_AGENT, and OpenCode sets OPENCODE.
# Cursor is not handed over here: its commands replay saved zsh state, so .agents/bin/cursor-agent starts it with bash instead.
# ssh forwards LC_* by default, so an agent's command on another machine is marked too.
# Only a non-interactive `zsh -c '<command>'` is handed over; terminals and zsh scripts stay in zsh.
agent_marker="${LC_AGENT_SHELL:-}${PI_CODING_AGENT:-}${OPENCODE:-}"
if [[ -n "$agent_marker" && -n "${ZSH_EXECUTION_STRING:-}" && ! -o interactive ]]; then
  agent_bash_path=/opt/homebrew/bin/bash
  [[ -x "$agent_bash_path" ]] || agent_bash_path=/bin/bash
  BASH_ENV="$HOME/.dotfiles/.agents/agent-env.sh" \
    exec "$agent_bash_path" --noprofile --norc -c "$ZSH_EXECUTION_STRING" "$agent_bash_path" "$@"
fi
unset agent_marker

# AWS defaults apply to interactive terminals and noninteractive agent commands.
# Keep an explicitly selected profile or region.
export AWS_PROFILE="${AWS_PROFILE:-tradester-test}"
export AWS_REGION="${AWS_REGION:-us-east-1}"

# Load NVM and select the nearest project's version, or the default otherwise.
export NVM_DIR="$HOME/.nvm"

# Select Node for the current directory: the nearest .nvmrc walking up from
# $PWD, or the NVM default when no project declares one. Defined here so every
# shell has it; .zshrc reuses it on directory change. Pass --silent to switch
# without announcing it.
_use_node_version() {
  whence -w nvm >/dev/null 2>&1 || return 0

  local nvmrc target
  nvmrc="$(nvm_find_nvmrc 2>/dev/null)"
  if [[ -n "$nvmrc" ]]; then
    target="$(nvm version "$(<"$nvmrc")" 2>/dev/null)"
  else
    target="$(nvm version default 2>/dev/null)"
  fi

  [[ -n "$target" && "$target" != 'N/A' ]] || return 0
  [[ "$(nvm current)" == "$target" ]] && return 0

  if [[ "$1" == '--silent' ]]; then
    nvm use --silent "$target" >/dev/null 2>&1 || true
  else
    nvm use "$target"
  fi
}

if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  source "$NVM_DIR/nvm.sh" --no-use >/dev/null 2>&1
  _use_node_version --silent
fi

if [[ -s "$HOME/.cargo/env" ]]; then
  source "$HOME/.cargo/env"
fi
