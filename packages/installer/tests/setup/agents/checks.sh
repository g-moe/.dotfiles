#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../../lib/test.sh"

agents="$INSTALLER_DIR/setup/agents.sh"
skills="$INSTALLER_DIR/setup/agents/skills.sh"
expect_file_contains "$agents" \
  '"$ROOT_DIR/.agents/AGENTS.md" "$HOME/.codex/AGENTS.md"' \
  'Agents setup must link Codex global instructions'
expect_file_contains "$agents" \
  '"$ROOT_DIR/.agents/AGENTS.md" "$HOME/.pi/agent/AGENTS.md"' \
  'Agents setup must link Pi global instructions'
expect_file_contains "$agents" \
  '"$ROOT_DIR/.agents/AGENTS.md" "$HOME/.claude/AGENTS.md"' \
  'Agents setup must link the Claude Code instruction import'
expect_file_contains "$agents" \
  '"$ROOT_DIR/.agents/CLAUDE.md" "$HOME/.claude/CLAUDE.md"' \
  'Agents setup must link Claude Code global instructions'
expect_file_contains "$agents" \
  '"$ROOT_DIR/claude/settings.json" "$HOME/.claude/settings.json"' \
  'Agents setup must link Claude Code settings'
expect_file_contains "$ROOT_DIR/claude/settings.json" \
  '"AskUserQuestion"' \
  'Claude Code settings must disable the question tool'
expect_file_contains "$ROOT_DIR/claude/settings.json" \
  '"defaultMode": "bypassPermissions"' \
  'Claude Code settings must default to full access'
expect_file_contains "$ROOT_DIR/claude/settings.json" \
  '"Read(./.env)"' \
  'Claude Code settings must block environment file reads'
expect_file_contains "$ROOT_DIR/claude/settings.json" \
  '"Read(./.env.*)"' \
  'Claude Code settings must block environment variant reads'
expect_file_contains "$ROOT_DIR/claude/settings.json" \
  '"commit": ""' \
  'Claude Code settings must disable commit attribution'
expect_file_contains "$ROOT_DIR/claude/settings.json" \
  '"pr": ""' \
  'Claude Code settings must disable pull-request attribution'
expect_file_contains "$agents" \
  "safe_symlink_group 'Agent usage CLI'" \
  'Agents setup must install the agent usage CLI'
expect_file_contains "$agents" \
  'packages/agent-usage/tsconfig.json' \
  'Agents setup must build the agent usage package'
expect_file_contains "$agents" \
  'chmod +x "$ROOT_DIR/packages/agent-usage/dist/cli/main.js"' \
  'Agents setup must make the agent usage CLI executable'
for target_root in \
  '$HOME/.agents/skills' \
  '$HOME/.codex/skills' \
  '$HOME/.claude/skills' \
  '$HOME/.cursor/skills'; do
  expect_file_contains "$skills" "\"$target_root\"" \
    "Agents setup must link skills for $target_root"
done

agents_line="$(grep -n "agents.sh" "$INSTALLER_DIR/install.sh" | head -1 | cut -d: -f1)"
skills_line="$(grep -n "agents/skills.sh" "$INSTALLER_DIR/install.sh" | cut -d: -f1)"
mcp_line="$(grep -n "agents/mcp-servers.sh" "$INSTALLER_DIR/install.sh" | cut -d: -f1)"
[[ "$skills_line" -gt "$agents_line" ]] ||
  fail 'Skill setup must run after the shared agent configuration'
[[ "$mcp_line" -gt "$agents_line" ]] ||
  fail 'MCP setup must run after the shared agent configuration'
[[ "$mcp_line" -gt "$skills_line" ]] ||
  fail 'MCP setup must run after skill setup'

expect_file_contains "$INSTALLER_DIR/setup/agents/agent-tools.sh" \
  'brew_formula bash ripgrep fd shellcheck ffmpeg pnpm' 'Mac must install bash 5 and the agent tools'
expect_file_contains "$INSTALLER_DIR/setup/agents/agent-tools.sh" \
  'apt_install ripgrep fd-find shellcheck ffmpeg' 'Linux must install the agent tools'
expect_file_contains "$INSTALLER_DIR/setup/agents/agent-tools.sh" \
  '/usr/bin/fdfind "$HOME/.local/bin/fd"' 'Linux must expose fdfind as fd'
expect_file_contains "$INSTALLER_DIR/setup/agents/agent-tools.sh" \
  'download_github_asset pnpm/pnpm' 'Linux must install pnpm outside nvm'
expect_file_contains "$INSTALLER_DIR/setup/agents/codex-cli.sh" \
  'brew_cask codex' 'Mac must install the Codex CLI cask'
expect_file_contains "$INSTALLER_DIR/setup/agents/claude-code.sh" \
  'brew_cask claude-code' 'Mac must install the Claude Code cask'
expect_file_contains "$INSTALLER_DIR/setup/agents/claude-code.sh" \
  'curl -fsSL https://claude.ai/install.sh | bash' \
  'Linux must use the native Claude Code installer'
expect_file_contains "$INSTALLER_DIR/setup/agents/claude-code.sh" \
  'has claude && return 0' \
  'Linux must not reinstall Claude Code when it is already installed'

pi="$INSTALLER_DIR/setup/agents/pi.sh"
expect_file_contains "$pi" \
  'npm install -g --ignore-scripts --min-release-age=0 --prefix "$HOME/.local"' \
  'Pi must use its non-interactive npm install command'
expect_file_contains "$pi" '@earendil-works/pi-coding-agent' \
  'Pi must install the official package'
expect_file_contains "$pi" '[[ -x "$HOME/.local/bin/pi" ]] && return 0' \
  'Pi must check its stable executable before installation'
for platform in mac linux; do
  platform_body="$(sed -n "/^${platform}() {/,/^}/p" "$pi")"
  grep -Fq '_install' <<<"$platform_body" ||
    fail "$platform must use the shared Pi installation path"
done

agents_body="$(sed -n '/^install_agents() {/,/^}/p' "$INSTALLER_DIR/install.sh")"
node_line="$(grep -n 'activate_repo_node' <<<"$agents_body" | cut -d: -f1)"
pi_line="$(grep -n 'agents/pi.sh' <<<"$agents_body" | cut -d: -f1)"
[[ -n "$node_line" && "$pi_line" -gt "$node_line" ]] ||
  fail 'Agent setup must activate Node.js before installing Pi'

all_body="$(sed -n '/^run_phase() {/,/^}/p' "$INSTALLER_DIR/install.sh")"
grep -Fq 'install_agents' <<<"$all_body" ||
  fail 'A full install must run agent setup'

expect_file_contains "$INSTALLER_DIR/setup/agents/agent-shell.sh" \
  '"$ROOT_DIR/.agents/agent-bash-profile.sh" "$HOME/.bash_profile"' 'Agent setup must link the login bash profile'

printf 'Agents setup checks passed.\n'
