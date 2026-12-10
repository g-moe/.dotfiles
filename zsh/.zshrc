# Path to your oh-my-zsh installation
export ZSH="$HOME/.oh-my-zsh"

# Theme
ZSH_THEME="gtheme-dark"

# Plugins
plugins=(
  git
  docker
  kubectl
  node
  npm
  yarn
  python
  pip
  golang
  rust
  zsh-autosuggestions
  zsh-syntax-highlighting
  history-substring-search
  colored-man-pages
  extract
  web-search
)

# Platform detection
is_macos=false
[[ "$OSTYPE" == darwin* ]] && is_macos=true

# Homebrew
if [[ "$is_macos" == true && -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ "$is_macos" == true && -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi
if [[ -n "${NVM_BIN:-}" ]]; then
  typeset -U path
  path=("$NVM_BIN" $path)
fi

# User-installed commands
export PATH="$HOME/.local/bin:$PATH"

# Dotfiles agent-env (see .agents/agent-env.sh): agent launchers, such as Cursor's, come before the commands they wrap
export PATH="$HOME/.dotfiles/.agents/bin:$PATH"

# Prevent reload from expanding global aliases while Oh My Zsh parses plugins.
(( ${+galiases[yank]} )) && unalias 'yank'

# macOS-only plugins
if [[ "$is_macos" == true ]]; then
  plugins+=(brew macos copypath copyfile)
fi

if command grep --help 2>&1 | command grep -q -- '--color'; then
  # Enable grep color when the installed grep supports --color
  alias grep='grep --color=auto'
fi

# Oh My Zsh
if [[ -s "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

# History configuration
HISTSIZE=50000
SAVEHIST=50000
HISTFILE="$HOME/.zsh_history"
setopt SHARE_HISTORY
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_FIND_NO_DUPS
setopt HIST_SAVE_NO_DUPS
setopt EXTENDED_HISTORY

# Key bindings for history search
if (( ${+widgets[history-substring-search-up]} )); then
  bindkey '^[[A' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
fi
bindkey '^R' history-incremental-search-backward

# Print aliases and their directly preceding descriptions
unalias alias-ls 2>/dev/null
alias-ls() {
  local zshrc_file="${1:-$HOME/.zshrc}"

  awk '
    /^[[:space:]]*$/ {
      description = ""
      next
    }
    /^[[:space:]]*#[[:space:]]/ {
      description = $0
      sub(/^[[:space:]]*#[[:space:]]*/, "", description)
      next
    }
    /^[[:space:]]*alias[[:space:]]+/ {
      alias_name = $0
      sub(/^[[:space:]]*alias[[:space:]]+/, "", alias_name)
      sub(/^-g[[:space:]]+/, "", alias_name)
      sub(/[[:space:]]*=.*/, "", alias_name)
      if (printed) {
        print ""
      }
      if (description != "") {
        printf "\"%s\"\n%s\n", description, alias_name
      } else {
        print alias_name
      }
      printed = 1
      description = ""
      next
    }
    { description = "" }
  ' "$zshrc_file"
}

# List global MCP servers for Codex, Claude Code, and Cursor as one JSON object.
# Codex provides JSON output. The other clients do not, so read their global
# mcpServers objects and convert them to the same name-first list shape.
unalias mcp-ls 2>/dev/null
mcp-ls() {
  local codex_servers
  local claude_servers='[]'
  local cursor_servers='[]'

  codex_servers="$(codex mcp list --json)" || return
  if [[ -r "$HOME/.claude.json" ]]; then
    claude_servers="$(jq '[((.mcpServers // {}) | to_entries[]) | {name: .key} + .value]' \
      "$HOME/.claude.json")" || return
  fi
  if [[ -r "$HOME/.cursor/mcp.json" ]]; then
    cursor_servers="$(jq '[((.mcpServers // {}) | to_entries[]) | {name: .key} + .value]' \
      "$HOME/.cursor/mcp.json")" || return
  fi

  jq -n \
    --argjson codex "$codex_servers" \
    --argjson claude "$claude_servers" \
    --argjson cursor "$cursor_servers" \
    '{codex: $codex, claude: $claude, cursor: $cursor}'
}

# Search command history; for example, `hist git`.
alias hist='fc -rl 1 | grep -i'

# Reload zshrc
alias reload='source ~/.zshrc'

# Stop the process listening on a port
kill-port() {
  [[ "$1" == <-> ]] || {
    echo 'Usage: kill-port <port>' >&2
    return 2
  }

  local -a pids
  pids=(${(f)"$(lsof -tiTCP:"$1" -sTCP:LISTEN)"})
  (( ${#pids} )) || {
    echo "Nothing is listening on port $1."
    return 0
  }

  kill "${pids[@]}"
}

# Open files in VSCodium with the VS Code command
alias code='codium'

# Open Superfile
alias files='spf'

# List out directories with `cd` change directory
unalias cd 2>/dev/null
cd() {
  builtin cd "$@" && ls -a
}

# List configured SSH host aliases
unalias ssh-ls 2>/dev/null
ssh-ls() {
  [[ -r "$HOME/.ssh/config" ]] || return 0
  awk 'tolower($1)=="host" {for (i=2; i<=NF; i++) if ($i !~ /[*?]/) print $i}' "$HOME/.ssh/config"
}

# Ask for a local file or folder and an SSH host, then send it into that host's Documents folder
unalias ssh-send 2>/dev/null
ssh-send() {
  local file_path=""
  local host=""
  local -a hosts

  # 1. Ask for the local path, with tab completion
  vared -p 'File to send: ' file_path || return 1
  file_path="${(Q)file_path}"
  file_path="${file_path/#\~/$HOME}"
  if [[ ! -e "$file_path" ]]; then
    print -ru2 "ssh-send: '$file_path' does not exist"
    return 1
  fi

  # 2. Pick a host from the SSH config
  hosts=("${(@f)$(ssh-ls)}")
  if (( ${#hosts} == 0 )); then
    print -u2 'ssh-send: no hosts in ~/.ssh/config; add one with ssh-new'
    return 1
  fi
  PS3='Send to: '
  select host in "${hosts[@]}"; do
    [[ -n "$host" ]] && break
  done
  [[ -n "$host" ]] || return 1

  # A path without a leading slash is relative to the remote home, so this lands in ~/Documents on macOS, Linux, and Windows
  scp -r "$file_path" "$host:Documents/" || return 1

  # 3. Offer to delete the local copy once it has been sent, defaulting to keep
  local delete_reply=""
  read -r "delete_reply?Delete '$file_path' from this machine? [y/N] "
  if [[ "$delete_reply" == [yY] ]]; then
    rm -r -- "$file_path"
  fi
}

# Walk through creating a new SSH host config
alias ssh-new="$HOME/.dotfiles/packages/lib/bash/bin/shared-ssh-new-host.sh"

# Open or join the SSH fleet tmux session from SSH_FLEET_ALIASES in ~/.dotfiles/.env; `ssh-fleet --restart` rebuilds it, `ssh-fleet --cmd="..."` types a command into every pane, `ssh-fleet --clear` clears every pane
alias ssh-fleet="$HOME/.dotfiles/packages/lib/bash/bin/shared-ssh-fleet.sh"

# Record and uninstall a package on this platform
alias retire='RETIRE_FILE="$HOME/.dotfiles/packages/installer/packages/retire.json" "$HOME/.dotfiles/packages/lib/bash/bin/shared-retire-package.sh"'

if command -v copy-to-clipboard >/dev/null 2>&1; then
  # Copy to clipboard and print to terminal
  alias -g yank='| tee /dev/tty | copy-to-clipboard'
fi

# Git stash including untracked files
alias gitstash='git stash -u'

# Copy the current Git branch name to the clipboard
alias gitbranch-copy='git branch --show-current | pbcopy'

# Git clean dry run
alias gc-dry='git clean -nd'

# Git Clean
alias gc='git clean -fd'

# Support 256 color terminal
export TERM=xterm-256color

# Default editor (prefer nvim > vim > vi)
if command -v nvim >/dev/null 2>&1; then
  export EDITOR='nvim'
  export VISUAL='nvim'
elif command -v vim >/dev/null 2>&1; then
  export EDITOR='vim'
  export VISUAL='vim'
else
  export EDITOR='vi'
  export VISUAL='vi'
fi

# NVM
[[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"

# Keep Node matched to the current project, on directory change and at startup.
# _use_node_version is defined in .zshenv, which also runs it before this file.
autoload -U add-zsh-hook
add-zsh-hook chpwd _use_node_version
_use_node_version --silent

# Added by LM Studio CLI (lms)
if [[ -d "$HOME/.lmstudio/bin" ]]; then
  export PATH="$PATH:$HOME/.lmstudio/bin"
fi
# End of LM Studio CLI section

# Added by the Hunk installer (https://hunk.dev)
if [[ -d "$HOME/.hunk/bin" ]]; then
  export PATH="$HOME/.hunk/bin:$PATH"
fi
