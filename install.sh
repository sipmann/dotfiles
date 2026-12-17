#!/bin/sh
# Bootstrap Linux (Ubuntu, Fedora, Arch) e macOS:
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/sipmann/dotfiles/main/install.sh)"
# Servidor (só o nvim e o que ele precisa):
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/sipmann/dotfiles/main/install.sh)" -- --servidor
# ou, de um clone local:  ./install.sh [--servidor]
set -eu
GITHUB_USER="${GITHUB_USER:-sipmann}"

# opções: --servidor responde a pergunta do perfil; o resto vai direto para o `chezmoi init`
perfil=""
for arg in "$@"; do
  shift
  case $arg in
    --servidor) perfil=servidor ;;
    --completo) perfil=completo ;;
    *) set -- "$@" "$arg" ;;
  esac
done
[ -n "$perfil" ] && set -- "$@" --promptChoice "Perfil=$perfil"

# macOS: o Homebrew vem antes de tudo (instala também as ferramentas de linha de comando do Xcode)
if [ "$(uname -s)" = Darwin ]; then
  for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [ -x "$brew" ] && break
  done
  if [ ! -x "$brew" ]; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    brew=$( [ -x /opt/homebrew/bin/brew ] && echo /opt/homebrew/bin/brew || echo /usr/local/bin/brew )
  fi
  eval "$("$brew" shellenv)"
fi

if ! command -v chezmoi >/dev/null 2>&1; then
  bin="$HOME/.local/bin"
  sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "$bin"
  chezmoi="$bin/chezmoi"
else
  chezmoi=chezmoi
fi

script_dir=""   # pela pasta do script só quando ele é um arquivo (não pelo curl)
[ -f "$0" ] && script_dir=$(cd "$(dirname -- "$0")" && pwd)
if [ -n "$script_dir" ] && [ -f "$script_dir/.chezmoi.toml.tmpl" ]; then
  exec "$chezmoi" init --apply --source="$script_dir" "$@"
else
  exec "$chezmoi" init --apply "$@" "$GITHUB_USER"
fi
