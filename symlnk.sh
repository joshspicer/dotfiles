#!/usr/bin/env bash
#
# Link the dotfiles in this repo into your home folder. Safe to run again:
# it only replaces links, never a real file.
#
# The odd name is on purpose: Codespaces links dotfiles by itself, but only if
# it finds no install.sh, bootstrap.sh, setup.sh or similar.

repo="$(cd "$(dirname "$0")" && pwd)" || exit 1

for file in .bash_aliases .vimrc .zshrc; do
  if [ -e "$HOME/$file" ] && [ ! -L "$HOME/$file" ]; then
    echo "skipped ~/$file: a real file is already there" >&2
  else
    ln -sfn "$repo/$file" "$HOME/$file"
  fi
done
