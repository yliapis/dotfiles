#!/usr/bin/env bash
# install-rust.sh — Rust via rustup, with the official installer
# (https://rustup.rs). Idempotent; safe to re-run. install.sh skips it unless
# INSTALL_RUST=1 or UNINSTALL_RUST=1.
#
#   ./scripts/install-rust.sh                   # install, or update if present
#   UNINSTALL_RUST=1 ./scripts/install-rust.sh  # remove it if present
#
# The installer puts the toolchains in ~/.rustup and the commands in
# ~/.cargo/bin, and adds ~/.cargo/bin to PATH in ~/.zshenv and ~/.profile.
#
# A rustup from somewhere else, such as Homebrew, is left alone. A Rust without
# rustup, such as `brew "rust"`, is kept too, and rustup is installed next to it;
# Homebrew comes first on PATH, so its rustc wins until you uninstall it.
#
# Uninstalling deletes all of ~/.rustup and ~/.cargo. That includes programs
# from `cargo install` and a saved crates.io login.

set -euo pipefail

RUSTUP="${CARGO_HOME:-$HOME/.cargo}/bin/rustup"

if [ "${UNINSTALL_RUST:-0}" = "1" ]; then
  if [ -x "$RUSTUP" ]; then
    echo "[install-rust] uninstalling Rust"
    exec "$RUSTUP" self uninstall -y
  fi
  echo "[install-rust] no rustup at $RUSTUP; nothing to uninstall"
  exit 0
fi

if [ -x "$RUSTUP" ]; then
  echo "[install-rust] updating Rust"
  exec "$RUSTUP" update
fi

other_rustup=$(command -v rustup || true)
if [ -n "$other_rustup" ]; then
  echo "[install-rust] rustup already on PATH at $other_rustup; skipping"
  exit 0
fi

echo "[install-rust] installing via https://sh.rustup.rs"
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
"$RUSTUP" --version # fail if the installer left no working rustup
