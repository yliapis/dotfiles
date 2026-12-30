#!/usr/bin/env bash
# macos-always-on.sh — stop idle sleep and, where supported, restart after a
# power cut. Run by `make always-on`, and by install.sh when MACOS_ALWAYS_ON=1.
#
# To undo: sudo pmset -a sleep 1; sudo pmset -a autorestart 0

set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
  echo "[macos-always-on] Error: this is only for macOS. Nothing was changed." >&2
  exit 1
fi

# Only call sudo for values that need to change.
if pmset -g custom | awk '$1 == "sleep" && $2 != "0" { on = 1 } END { exit !on }'; then
  echo "turning off idle sleep"
  sudo pmset -a sleep 0
else
  echo "idle sleep is already off"
fi
if ! pmset -g cap | grep -w autorestart >/dev/null; then
  echo "this Mac cannot restart by itself after a power cut; skipping autorestart"
elif ! pmset -g custom | awk '$1 == "autorestart" && $2 == "1" { on = 1 } END { exit !on }'; then
  echo "turning on restart after a power cut"
  sudo pmset -a autorestart 1
else
  echo "restart after a power cut is already on"
fi
