#!/usr/bin/env bash
#
# Dotfiles agent-env (see .agents/agent-env.sh): check that agent commands run in bash with the user's zsh environment and none of its behavior.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/test.sh"

zsh_path=/bin/zsh
[[ -x "$zsh_path" ]] || zsh_path=/usr/bin/zsh
temporary_dir="$(mktemp -d)"
trap 'rm -rf "$temporary_dir"' EXIT
home="$temporary_dir/home"
project="$temporary_dir/project"
mkdir -p "$home/.nvm/alias" "$home/installer-bin" "$project/nested"
ln -s "$ROOT_DIR" "$home/.dotfiles"
ln -s "$ROOT_DIR/zsh/.zshenv" "$home/.zshenv"

# Two installed Node versions; the default is a major version prefix
for version in 24.22.1 24.22.3; do
  mkdir -p "$home/.nvm/versions/node/v$version/bin"
  printf '#!/bin/sh\necho %s\n' "$version" >"$home/.nvm/versions/node/v$version/bin/node"
  chmod +x "$home/.nvm/versions/node/v$version/bin/node"
done
printf '24\n' >"$home/.nvm/alias/default"
printf '24.22.1\n' >"$project/.nvmrc"

# .zshrc stands in for an installer block, plus behavior that must not reach agents
cat >"$home/.zshrc" <<'EOF'
export PATH="$HOME/installer-bin:$PATH"
export AGENT_ENV_TEST_VALUE='from zsh'
alias g=git
cd() { builtin cd "$@" && ls -a; }
echo 'interactive noise'
EOF

agent() {
  (cd "$1" && env -i HOME="$home" PATH=/usr/bin:/bin LC_AGENT_SHELL=1 ${2:+"$2"} \
    "$zsh_path" -lc "$3")
}

# A Codex-style `zsh -lc` command runs in bash with zsh's environment
output="$(agent "$temporary_dir" '' 'echo "shell=${BASH_VERSION:+bash} value=$AGENT_ENV_TEST_VALUE"; cd "$HOME"; echo ===; grep -r x --include=*.nope . || echo glob-ok')"
[[ "$output" == $'shell=bash value=from zsh\n===\nglob-ok' ]] ||
  fail "Agent command must run in quiet bash with zsh's environment, got: $output"
[[ -s "$home/.cache/agent-shell/env" ]] || fail 'The zsh environment must be cached'

# PATH gets installer folders and the default Node, and aliases stay out
output="$(agent "$temporary_dir" '' 'echo "$PATH"; node; type g >/dev/null 2>&1 || echo no-alias')"
[[ "$output" == *"$home/installer-bin"* ]] || fail 'PATH must include folders added in zsh files'
[[ "$output" == *$'\n24.22.3\nno-alias' ]] || fail "Default Node must be the newest 24, got: $output"

# PATH follows zsh's order over a bare caller PATH, like an ssh command's, and keeps folders only the caller has
mkdir -p "$home/caller-bin"
printf '#!/bin/sh\necho zsh-copy\n' >"$home/installer-bin/agent-env-test-tool"
printf '#!/bin/sh\necho caller-copy\n' >"$home/caller-bin/agent-env-test-tool"
printf '#!/bin/sh\necho caller-only\n' >"$home/caller-bin/agent-env-test-caller-tool"
chmod +x "$home/installer-bin/agent-env-test-tool" "$home/caller-bin/agent-env-test-tool" "$home/caller-bin/agent-env-test-caller-tool"
output="$(cd "$temporary_dir" && env -i HOME="$home" PATH="$home/caller-bin:/usr/bin:/bin" LC_AGENT_SHELL=1 \
  "$zsh_path" -c 'agent-env-test-tool; agent-env-test-caller-tool')"
[[ "$output" == $'zsh-copy\ncaller-only' ]] || fail "PATH must follow zsh's order and keep caller-only folders, got: $output"

# The nearest .nvmrc picks Node, and a caller's own value wins
output="$(agent "$project/nested" AGENT_ENV_TEST_VALUE=caller 'node; echo "$AGENT_ENV_TEST_VALUE"')"
[[ "$output" == $'24.22.1\ncaller' ]] || fail "Project Node and caller values must win, got: $output"

# A cd inside the command switches Node to the new folder, quietly
output="$(agent "$temporary_dir" '' "node; cd '$project/nested'; node; cd '$temporary_dir'; node")"
[[ "$output" == $'24.22.3\n24.22.1\n24.22.3' ]] || fail "cd must switch Node to each folder's .nvmrc, got: $output"

# Arguments, stdin, and exit status pass through
output="$(printf 'piped\n' | env -i HOME="$home" PATH=/usr/bin:/bin LC_AGENT_SHELL=1 \
  "$zsh_path" -c 'read -r line; echo "$line $1"; exit 7' zsh first)" && status=0 || status=$?
[[ "$output" == 'piped first' && "$status" == 7 ]] ||
  fail "Stdin, arguments, and exit status must pass through, got: $output ($status)"

# Editing a zsh file rebuilds the cache
sleep 1
printf "export AGENT_ENV_TEST_VALUE='changed'\n" >>"$home/.zshrc"
output="$(agent "$temporary_dir" '' 'echo "$AGENT_ENV_TEST_VALUE"')"
[[ "$output" == changed ]] || fail "A changed zsh file must refresh the cache, got: $output"

# Pi and OpenCode markers hand commands to bash, and the loaded shell marks what it starts
for marker in PI_CODING_AGENT=true OPENCODE=1; do
  output="$(env -i HOME="$home" PATH=/usr/bin:/bin "$marker" "$zsh_path" -c 'echo "${BASH_VERSION:+bash} $LC_AGENT_SHELL"')"
  [[ "$output" == 'bash 1' ]] || fail "$marker must hand the command to bash and set LC_AGENT_SHELL, got: $output"
done

# Cursor's launcher starts the real command with bash and the agent marker, under either name
mkdir -p "$home/.local/bin"
printf '#!/bin/sh\necho "${0##*/} shell=${SHELL##*/} lc=$LC_AGENT_SHELL args=$*"\n' >"$home/.local/bin/cursor-agent"
cp "$home/.local/bin/cursor-agent" "$home/.local/bin/agent"
chmod +x "$home/.local/bin/cursor-agent" "$home/.local/bin/agent"
for command_name in cursor-agent agent; do
  output="$(env -i HOME="$home" PATH=/usr/bin:/bin SHELL="$zsh_path" "$ROOT_DIR/.agents/bin/$command_name" -p 'two words')"
  [[ "$output" == "$command_name shell=bash lc=1 args=-p two words" ]] ||
    fail "The $command_name launcher must start the real command with bash and LC_AGENT_SHELL, got: $output"
done

# An agent's login bash keeps ~/.profile and loads the agent environment; a plain login bash only keeps ~/.profile
ln -s "$ROOT_DIR/.agents/agent-bash-profile.sh" "$home/.bash_profile"
printf "export AGENT_ENV_TEST_PROFILE='from profile'\n" >"$home/.profile"
output="$(cd "$project" && env -i HOME="$home" PATH=/usr/bin:/bin LC_AGENT_SHELL=1 bash -lc 'echo "$AGENT_ENV_TEST_PROFILE"; node; type -t cd')"
[[ "$output" == $'from profile\n24.22.1\nfunction' ]] ||
  fail "An agent's login bash must read ~/.profile and load the agent environment, got: $output"
output="$(cd "$project" && env -i HOME="$home" PATH=/usr/bin:/bin bash -lc 'echo "$AGENT_ENV_TEST_PROFILE"; type -t cd')"
[[ "$output" == $'from profile\nbuiltin' ]] ||
  fail "A plain login bash must read only ~/.profile, got: $output"

# Without the marker, zsh is untouched
output="$(env -i HOME="$home" PATH=/usr/bin:/bin "$zsh_path" -c 'echo "${ZSH_VERSION:+zsh}"')"
[[ "$output" == zsh ]] || fail 'Commands without LC_AGENT_SHELL must stay in zsh'

# Claude Code's session hook adds the source line once, however often the session starts
claude_env_file="$temporary_dir/claude-env"
CLAUDE_ENV_FILE="$claude_env_file" bash "$ROOT_DIR/claude/claude-session-start.sh"
CLAUDE_ENV_FILE="$claude_env_file" bash "$ROOT_DIR/claude/claude-session-start.sh"
[[ "$(cat "$claude_env_file")" == 'source "$HOME/.dotfiles/.agents/agent-env.sh"' ]] ||
  fail 'The Claude Code session hook must add the agent environment exactly once'

printf 'agent-env: ok\n'
