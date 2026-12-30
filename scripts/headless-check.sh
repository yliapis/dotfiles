#!/usr/bin/env bash
# headless-check.sh — is this Mac ready to run with nobody at it?
#
# Read-only, and never calls sudo. Names a fix for each failed check, and exits
# 0 only when all of them pass. It cannot see Tailscale key expiry settings or
# prove a reboot works, so still test one before relying on the Mac.

set -euo pipefail

readonly DAEMON_PLIST="/Library/LaunchDaemons/com.tailscale.tailscaled.plist"
readonly TAILSCALE="/opt/homebrew/opt/tailscale/bin/tailscale"

failed=0
pass() { echo "  ok    $1"; }
fail() {
  echo "  FAIL  $1"
  echo "        $2"
  failed=1
}

check_ssh() {
  if "$(dirname "$0")/remote-login.sh" status >/dev/null 2>&1; then
    pass "SSH is on, and stays on after a reboot"
  else
    fail "SSH is off, or does not survive a reboot" "Run: make remote-login"
  fi
}

check_tailscale() {
  local state
  if [ ! -e "$DAEMON_PLIST" ]; then
    fail "Tailscale does not start at boot, before anyone logs in" \
      "Run: make tailscale-headless (this also turns off FileVault)"
    return 0
  fi
  state=$("$TAILSCALE" status --json 2>/dev/null \
    | plutil -extract BackendState raw -o - - 2>/dev/null) || state=""
  if [ "$state" = "Running" ]; then
    pass "Tailscale is connected, and starts at boot"
  else
    fail "Tailscale is not connected (state: ${state:-no answer})" "Run: sudo $TAILSCALE up"
  fi
}

check_filevault() {
  case "$(fdesetup status 2>&1 || true)" in
    *ecrypt*) fail "FileVault is still being turned off" "Wait for it to finish, then check again" ;;
    *"FileVault is Off"*) pass "FileVault is off, so the Mac starts without anyone unlocking it" ;;
    *) fail "FileVault is on, so nothing starts after a cold boot until someone unlocks the disk" \
      "Run: sudo fdesetup disable (this turns off disk encryption)" ;;
  esac
}

check_power() {
  local settings
  settings=$(pmset -g custom)
  if awk '$1 == "sleep" && $2 != "0" { on = 1 } END { exit !on }' <<<"$settings"; then
    fail "the Mac can go to sleep when idle" "Run: make always-on"
  else
    pass "the Mac does not go to sleep when idle"
  fi
  if ! pmset -g cap | grep -w autorestart >/dev/null; then
    echo "  n/a   this Mac cannot restart by itself after a power cut"
  elif awk '$1 == "autorestart" && $2 == "1" { on = 1 } END { exit !on }' <<<"$settings"; then
    pass "the Mac restarts after a power cut"
  else
    fail "the Mac stays off after a power cut" "Run: make always-on"
  fi
}

if [ "$(uname -s)" != "Darwin" ]; then
  echo "[headless-check] Error: this is only for macOS." >&2
  exit 1
fi

check_ssh
check_tailscale
check_filevault
check_power

if [ "$failed" = "1" ]; then
  echo "[headless-check] not ready to leave unattended"
  exit 1
fi
echo "[headless-check] ready to leave unattended"
