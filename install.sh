#!/bin/sh
# Bootstrap Linux (Ubuntu, Fedora, Arch):
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/sipmann/dotfiles/main/install.sh)"
# ou, de um clone local:  ./install.sh
set -eu
GITHUB_USER="${GITHUB_USER:-sipmann}"

if ! command -v chezmoi >/dev/null 2>&1; then
  bin="$HOME/.local/bin"
  sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "$bin"
  chezmoi="$bin/chezmoi"
else
  chezmoi=chezmoi
fi

script_dir=$(cd "$(dirname "$0")" 2>/dev/null && pwd || true)
if [ -n "$script_dir" ] && [ -f "$script_dir/.chezmoi.toml.tmpl" ]; then
  exec "$chezmoi" init --apply --source="$script_dir"
else
  exec "$chezmoi" init --apply "$GITHUB_USER"
fi
