#!/usr/bin/env bash
# install-snaps.sh — Linux snap packages. Idempotent; safe to re-run.
# install.sh skips it unless INSTALL_SNAPS=1. snapd updates installed snaps.

set -euo pipefail

if [ "$(uname -s)" != "Linux" ]; then
  echo "[install-snaps] not Linux; skipping"
  exit 0
fi

if ! command -v snap >/dev/null 2>&1; then
  echo "Error: snap command is absent; exiting"
  exit 1
fi

sudo snap install --classic code
sudo snap install docker
