# shellcheck shell=bash
#
# Dotfiles agent-env (see .agents/agent-env.sh): the login bash profile, linked to ~/.bash_profile.
#
# A login bash reads only the first of ~/.bash_profile, ~/.bash_login, and ~/.profile, so this keeps reading ~/.profile exactly as before.
# When an agent starts the login bash, it also loads the agent environment.
# Cursor saves its shell state from a login bash, and on macOS that login puts Homebrew ahead of nvm, so without this Cursor gets Homebrew's Node instead of the project's.
#
# @example
# LC_AGENT_SHELL=1 bash -lc 'node -v' # the Node from the nearest .nvmrc, not Homebrew's
if [ -r "$HOME/.profile" ]; then
  . "$HOME/.profile"
fi

if [ -n "${LC_AGENT_SHELL:-}" ]; then
  . "$HOME/.dotfiles/.agents/agent-env.sh"
fi
