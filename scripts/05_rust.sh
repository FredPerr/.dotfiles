#!/usr/bin/env bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/utils.sh"

# Homebrew's rustup is keg-only, and on a fresh machine .zshenv is not loaded yet.
export PATH="$(brew --prefix rustup)/bin:$PATH"

info "Setting up the Rust toolchain..."
rustup default > /dev/null 2>&1 || rustup default stable
rustup component add rust-analyzer
# rustfmt.toml options and the CI lint step need the nightly rustfmt and clippy.
rustup toolchain install nightly --profile minimal --component rustfmt,clippy
success "Rust toolchain ready."

info "Installing cargo tools..."
cargo install --locked cargo-workspace-unused-pub
success "Cargo tools installed."
