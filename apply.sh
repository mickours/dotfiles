#!/usr/bin/env bash
################
# Installation script for my config (Ubuntu/Arch and NixOS)
#
# On NixOS, nixos-config already provides grml-zsh, powerlevel10k and
# /etc/inputrc, and home-manager manages tmux, helix and zellij. So on NixOS
# this script only links the rest, and never replaces an existing regular
# file (only symlinks).
#
# Author: Michael Mercier <mickours@gmail.com>

###############
# install dependencies
# Arch: sudo pacman -S --noconfirm --needed zsh grml-zsh-config tmux gvim ctags ranger

# Debian/Ubuntu: install what is available in the apt repositories. Tools that
# are missing there (e.g. helix, zellij, yazi on older releases) can come from
# Nix, which zshrc.local loads on non-NixOS systems.
if [[ ! -e /etc/NIXOS ]] && command -v apt-get > /dev/null; then
  APT_WANTED="zsh git wget curl tmux vim htop universal-ctags fzf ripgrep fd-find
    eza git-delta lazygit hx zellij yazi"
  APT_PKGS=""
  APT_MISSING=""
  for pkg in $APT_WANTED; do
    if apt-cache policy "$pkg" 2> /dev/null | grep -q 'Candidate: [^(]'; then
      APT_PKGS="$APT_PKGS $pkg"
    else
      APT_MISSING="$APT_MISSING $pkg"
    fi
  done
  sudo apt-get update
  # shellcheck disable=SC2086
  sudo apt-get install -y $APT_PKGS
  [[ -n "$APT_MISSING" ]] && echo "Not available with apt (install with Nix):$APT_MISSING" >&2

  # Debian names the fd binary "fdfind"
  if ! command -v fd > /dev/null && command -v fdfind > /dev/null; then
    mkdir -p ~/.local/bin
    ln -sfv "$(command -v fdfind)" ~/.local/bin/fd
  fi
fi

# powerlevel10k theme, sourced by zshrc.local on non-NixOS systems
if [[ ! -e /etc/NIXOS && ! -d ~/.local/powerlevel10k ]]; then
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ~/.local/powerlevel10k
fi

###############
# install config files in $HOME

# get scipt local directory
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

if [[ -e /etc/NIXOS ]]; then
  IS_NIXOS=true
  # Not linked on NixOS: tmux.conf (home-manager), inputrc (/etc/inputrc)
  DOTFILES="vimrc zshrc.local ctags python_startup.py gitconfig cgvgrc p10k.zsh"
  # Not linked on NixOS: zsh (grml is loaded by /etc/zshrc),
  # zellij and helix (home-manager)
  CONFIG_DIR=""
else
  IS_NIXOS=false
  DOTFILES="tmux.conf vimrc zshrc.local ctags python_startup.py gitconfig inputrc cgvgrc p10k.zsh"
  CONFIG_DIR="zsh zellij helix"
fi

# go home...
cd

# install grml zsh config (on NixOS, /etc/zshrc already loads it)
if ! $IS_NIXOS; then
  wget -O - https://git.grml.org/f/grml-etc-core/etc/zsh/zshrc > .zshrc
fi

# make links at home
for files in $DOTFILES
do
  if $IS_NIXOS && [[ -e ".$files" && ! -L ".$files" ]]; then
    echo "Skipping ~/.$files: regular file exists (remove it to link it)" >&2
    continue
  fi
  rm ".$files" 2> /dev/null || true
  ln -sv "$DIR/$files" ".$files"
done

###############
# install config directories in ~/.config

mkdir -p ~/.config
for conf_dir in $CONFIG_DIR
do
  rm -r ".config/$conf_dir" 2> /dev/null || true
  ln -sv "$DIR/config/$conf_dir" ".config/"
done
