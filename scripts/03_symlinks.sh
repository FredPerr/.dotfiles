#!/usr/bin/env bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="$DOTFILES_DIR/config"

source "$SCRIPT_DIR/utils.sh"

symlink() {
  local src="$1"
  local dest="$2"

  if [[ ! -e "$src" ]]; then
    error "Source not found: $src — skipping."
    return
  fi

  mkdir -p "$(dirname "$dest")"
  ln -sf "$src" "$dest"
  success "Linked $dest → $src"
}

# Copy instead of symlink, for files the target app must own and write to
# (e.g. Kiro rewrites permissions.yaml when you approve commands).
copy() {
  local src="$1"
  local dest="$2"

  if [[ ! -e "$src" ]]; then
    error "Source not found: $src — skipping."
    return
  fi

  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
  success "Copied $dest ← $src"
}

info "Creating symlinks..."

# --- Terminal -----------------------------------------------------------
symlink "$CONFIG_DIR/zsh/.zshrc" "$HOME/.zshrc"
symlink "$CONFIG_DIR/zsh/.zshenv" "$HOME/.zshenv"
symlink "$CONFIG_DIR/terminal/.aliases" "$HOME/.aliases"
symlink "$CONFIG_DIR/zsh/functions" "$HOME/.zsh_functions"

# --- SSH ----------------------------------------------------------------
symlink "$CONFIG_DIR/ssh/config" "$HOME/.ssh/config"

# --- Git ----------------------------------------------------------------
symlink "$CONFIG_DIR/git/.gitconfig" "$HOME/.gitconfig"
symlink "$CONFIG_DIR/git/ignore" "$HOME/.config/git/ignore"

# --- Alacritty ----------------------------------------------------------
symlink "$CONFIG_DIR/alacritty/alacritty.toml" "$HOME/.config/alacritty/alacritty.toml"

# --- Aerospace ----------------------------------------------------------
symlink "$CONFIG_DIR/aerospace/aerospace.toml" "$HOME/.config/aerospace/aerospace.toml"
symlink "$CONFIG_DIR/aerospace/floating-logic.sh" "$HOME/.config/aerospace/floating-logic.sh"
chmod +x "$HOME/.config/aerospace/floating-logic.sh"

# --- VS Code ------------------------------------------------------------
VSCODE_DEST_DIR="$HOME/Library/Application Support/Code/User"
symlink "$CONFIG_DIR/vscode/settings.json" "$VSCODE_DEST_DIR/settings.json"
symlink "$CONFIG_DIR/vscode/keybindings.json" "$VSCODE_DEST_DIR/keybindings.json"

# --- Kiro ---------------------------------------------------------------
KIRO_DEST_DIR="$HOME/Library/Application Support/Kiro/User"
symlink "$CONFIG_DIR/kiro/settings.json" "$KIRO_DEST_DIR/settings.json"
symlink "$CONFIG_DIR/kiro/keybindings.json" "$KIRO_DEST_DIR/keybindings.json"
# Kiro IDE, Kiro CLI, and Kiro for VS Code share these global configuration
# directories through ~/.kiro. Do not duplicate them under VS Code's User dir.
symlink "$CONFIG_DIR/kiro/steering" "$HOME/.kiro/steering"
symlink "$CONFIG_DIR/kiro/agents" "$HOME/.kiro/agents"
symlink "$CONFIG_DIR/kiro/skills" "$HOME/.kiro/skills"
copy "$CONFIG_DIR/kiro/permissions.yaml" "$HOME/.kiro/settings/permissions.yaml"

# --- Tmux ---------------------------------------------------------------
symlink "$CONFIG_DIR/tmux" "$HOME/.config/tmux"

success "Symlinks done!"
