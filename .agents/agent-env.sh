# shellcheck shell=bash
#
# Dotfiles agent-env: give an agent's bash command the user's zsh environment, without any zsh behavior.
#
# Claude Code, Codex, Pi, OpenCode, and agent commands over ssh run in bash and source this file before each command.
# Claude Code sources it through CLAUDE_ENV_FILE; the others reach it through the BASH_ENV that `.zshenv` sets.
# Cursor loads it once per session through ~/.bash_profile (.agents/agent-bash-profile.sh), when .agents/bin/cursor-agent starts it.
# The variables come from the user's real zsh, so anything an installer adds to a zsh file reaches agents on its own.
# Aliases, functions, and zsh options never come along, because only exported variables are kept.
# The shell keeps one addition: a quiet `cd` that switches Node to the new folder's `.nvmrc`.
# It prints nothing, never fails the command that sourced it, and runs on bash 3.2 and 5.
#
# @example
# BASH_ENV="$HOME/.dotfiles/.agents/agent-env.sh" bash -c 'node --version; echo "$AWS_PROFILE"'
# # v24.22.3
# # tradester-test

AGENT_ENV_CAPTURE_TIMEOUT_SECONDS=10
AGENT_ENV_SHELL_ONLY_NAMES=' _ PWD OLDPWD SHLVL HOME USER LOGNAME SHELL TERM ZDOTDIR NVM_BIN NVM_INC DISABLE_AUTO_UPDATE '

#
# Add the user's zsh variables and the project's Node to this shell's environment.
#
# Steps:
# 1. Rebuild the cached zsh environment when it is missing or a zsh startup file is newer
# 2. Export each cached variable the caller has not already set
# 3. Order PATH like zsh's, then add folders only the caller has
# 4. Use the Node for the current folder
# 5. Mark the shell as an agent's, so a `zsh -c` or ssh it starts is handed to bash too
#
# A value the caller already set wins, so a one-off `AWS_PROFILE=prod` still works.
# PATH is the exception: zsh's order wins, as in a terminal, because an ssh command starts with the bare system PATH, where macOS's old bash and tools come before Homebrew's.
#
# @example
# cd ~/code/tradester/tradester-monorepo/tradester-3 && _agent_env_load
# node --version # 'v24.22.1', from that project's .nvmrc
#
_agent_env_load() {
  local cache_file="${XDG_CACHE_HOME:-$HOME/.cache}/agent-shell/env"
  local variable_name_pattern='^[A-Za-z_][A-Za-z0-9_]*$'
  local zsh_file entry name zsh_path='' is_stale=''

  # Rebuild the cached zsh environment when it is missing or a zsh startup file is newer
  [[ -s "$cache_file" ]] || is_stale=1
  for zsh_file in "$HOME/.zshenv" "$HOME/.zprofile" "$HOME/.zshrc"; do
    [[ "$zsh_file" -nt "$cache_file" ]] && is_stale=1
  done
  [[ -n "$is_stale" ]] && _agent_env_capture "$cache_file"

  # Export each cached variable the caller has not already set
  if [[ -r "$cache_file" ]]; then
    while IFS= read -r -d '' entry; do
      name="${entry%%=*}"
      [[ "$name" =~ $variable_name_pattern ]] || continue
      [[ "$AGENT_ENV_SHELL_ONLY_NAMES" == *" $name "* || "$name" == ZSH* || "$name" == BASH* ]] && continue
      if [[ "$name" == PATH ]]; then
        zsh_path="${entry#*=}"
      elif [[ -z "${!name+set}" ]]; then
        export "$entry"
      fi
    done <"$cache_file"
  fi

  # Order PATH like zsh's, then add folders only the caller has
  export PATH="${zsh_path:+$zsh_path:}$PATH"

  # Use the Node for the current folder
  _agent_env_use_node

  # Mark the shell as an agent's, so a `zsh -c` or ssh it starts is handed to bash too
  export LC_AGENT_SHELL=1
}

#
# Put the Node for the current folder first on PATH: the nearest `.nvmrc`, or the nvm default.
#
# Other nvm Node folders, empty entries, and repeats are dropped from PATH, so only one Node is ever on it.
# Runs when this file loads and after every `cd`, so `cd ../tradester-3 && node -v` gets that project's Node.
# Does not load nvm, so it costs about a millisecond instead of nvm's ~140 ms.
#
# @example
# cd ~/code/tradester/tradester-monorepo/tradester-3 && _agent_env_use_node
# node --version # 'v24.22.1', from that project's .nvmrc
#
_agent_env_use_node() {
  local nvm_dir="${NVM_DIR:-$HOME/.nvm}"
  local folder="$PWD" requested='' node_bin='' paths="$PATH:" entry merged

  # Pick Node from the nearest .nvmrc, or the nvm default
  while [[ -n "$folder" ]]; do
    if [[ -f "$folder/.nvmrc" ]]; then
      IFS= read -r requested <"$folder/.nvmrc"
      break
    fi
    folder="${folder%/*}"
  done
  node_bin="$(_agent_env_node_bin "$nvm_dir" "$requested")"
  if [[ -z "$node_bin" && -r "$nvm_dir/alias/default" ]]; then
    IFS= read -r requested <"$nvm_dir/alias/default"
    node_bin="$(_agent_env_node_bin "$nvm_dir" "$requested")"
  fi

  # Rebuild PATH with that Node first, dropping other Node versions and repeats
  merged="$node_bin"
  while [[ "$paths" == *:* ]]; do
    entry="${paths%%:*}"
    paths="${paths#*:}"
    [[ -z "$entry" || "$entry" == "$nvm_dir"/versions/node/*/bin ]] && continue
    [[ ":$merged:" == *":$entry:"* ]] || merged="${merged:+$merged:}$entry"
  done
  export PATH="$merged"
}

#
# Change folder like the builtin `cd`, then switch Node to the new folder's `.nvmrc`.
# Prints nothing extra, unlike the user's terminal `cd`, which lists the folder.
#
# @example
# cd ~/code/tradester/tradester-monorepo/tradester-3
# node --version # 'v24.22.1'
#
cd() {
  builtin cd "$@" || return
  _agent_env_use_node 2>/dev/null
}

#
# Run the user's real zsh once and save its exported variables to the cache file, NUL-separated.
#
# zsh starts as a login, interactive shell so it reads `.zshenv`, `.zprofile`, and `.zshrc`, the same files a terminal reads.
# It starts from an empty environment, so the cache holds what the zsh files set and nothing from the agent that called it.
# The variables are written to file descriptor 3, so anything the zsh files print stays out of the cache.
# perl's `alarm` limits the run, because macOS has no `timeout` command; a zsh file that waits for input can't hang agents.
# The cache is written to a temporary file and moved into place, so commands running at the same time never read half a file.
# Returns 1 and keeps the old cache when zsh fails or prints no variables.
#
# @example
# _agent_env_capture "$HOME/.cache/agent-shell/env"
# tr '\0' '\n' <"$HOME/.cache/agent-shell/env" | grep AWS_PROFILE # 'AWS_PROFILE=tradester-test'
#
_agent_env_capture() {
  local cache_file="$1"
  local zsh_path=/bin/zsh
  local temporary_file="$cache_file.$$"

  [[ -x "$zsh_path" ]] || zsh_path=/usr/bin/zsh
  mkdir -p "${cache_file%/*}" || return 1

  # Run zsh with an empty environment and a time limit
  /usr/bin/env -i HOME="$HOME" USER="${USER:-}" LOGNAME="${LOGNAME:-}" \
    PATH=/usr/bin:/bin:/usr/sbin:/sbin TERM=dumb DISABLE_AUTO_UPDATE=true \
    /usr/bin/perl -e 'alarm shift; exec @ARGV' "$AGENT_ENV_CAPTURE_TIMEOUT_SECONDS" \
    "$zsh_path" -lic '/usr/bin/env -0 >&3' 3>"$temporary_file" </dev/null >/dev/null 2>&1

  # Replace the cache only with a complete capture
  if [[ -s "$temporary_file" ]]; then
    mv -f "$temporary_file" "$cache_file"
  else
    rm -f "$temporary_file"
    return 1
  fi
}

#
# Print the `bin` folder of the installed nvm Node that matches a requested version.
#
# Accepts what `.nvmrc` files hold: `24`, `24.22`, `24.22.1`, or `v24.22.1`.
# An exact match wins; otherwise the last matching folder in name order is used.
# Names like `lts/*` or `node` are not supported and return 1, so the caller falls back to the nvm default.
#
# @example
# _agent_env_node_bin "$HOME/.nvm" 24.22.1 # '/Users/garrett/.nvm/versions/node/v24.22.1/bin'
# _agent_env_node_bin "$HOME/.nvm" 24 # '/Users/garrett/.nvm/versions/node/v24.22.3/bin'
#
_agent_env_node_bin() {
  local nvm_dir="$1"
  local requested="${2#v}"
  local version_pattern='^[0-9]+([.][0-9]+){0,2}$'
  local candidate=''
  local match

  [[ "$requested" =~ $version_pattern ]] || return 1
  if [[ -x "$nvm_dir/versions/node/v$requested/bin/node" ]]; then
    printf '%s' "$nvm_dir/versions/node/v$requested/bin"
    return 0
  fi
  for match in "$nvm_dir/versions/node/v$requested".*; do
    [[ -x "$match/bin/node" ]] && candidate="$match/bin"
  done
  [[ -n "$candidate" ]] && printf '%s' "$candidate"
}

# Load once, then remove what only loading needs; `cd` and the two Node helpers stay for later folder changes
_agent_env_load >/dev/null 2>&1
unset BASH_ENV AGENT_ENV_CAPTURE_TIMEOUT_SECONDS AGENT_ENV_SHELL_ONLY_NAMES
unset -f _agent_env_load _agent_env_capture
true
