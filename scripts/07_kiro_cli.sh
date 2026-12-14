#!/usr/bin/env bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/utils.sh"

info "Setting up Kiro CLI..."

if command -v kiro-cli &> /dev/null || [[ -x "$HOME/.local/bin/kiro-cli" ]]; then
  success "Kiro CLI is already installed."
else
  info "Installing Kiro CLI..."
  curl -fsSL https://cli.kiro.dev/install | bash
  success "Kiro CLI installed."
fi
