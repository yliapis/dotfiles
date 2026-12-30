#!/usr/bin/env bash
# install-tailscale.sh — Tailscale setup that the Brewfile cannot do.
#
# Linux: the official installer (https://tailscale.com/install.sh). On
# Ubuntu/Debian that script adds Tailscale's apt repo and installs the package.
#
# macOS: skipped by default, because the Brewfile cask tailscale-app covers it.
# With TAILSCALE_HEADLESS=1, or once the daemon is installed, it runs the
# open-source tailscaled at boot, before anyone logs in:
#   - UNINSTALLS THE TAILSCALE APP, which cannot run next to tailscaled, so
#     this Mac drops off Tailscale until the daemon signs in
#   - installs or updates /usr/local/bin/tailscaled from the Homebrew formula
#   - signs in with `tailscale up`
#   - TURNS OFF FILEVAULT (only when TAILSCALE_HEADLESS=1 is set for this run)
# `--check` only reports whether this Mac can switch, and changes nothing.
#
# Idempotent; safe to re-run from install.sh (picked up by the
# scripts/install-*.sh glob).

set -euo pipefail

readonly APP="/Applications/Tailscale.app"
readonly CASK="tailscale-app"
readonly CASK_RECEIPT="/opt/homebrew/Caskroom/$CASK"
readonly APP_BUNDLE_ID="io.tailscale.ipn.macsys"
readonly APP_PKG_ID="com.tailscale.ipn.macsys"
# The app, and the network extension that outlives it until a reboot.
readonly APP_PROCESSES='Tailscale\.app/Contents/|io\.tailscale\.ipn'
readonly FORMULA_BIN="/opt/homebrew/opt/tailscale/bin"
readonly DAEMON="/usr/local/bin/tailscaled"
readonly LABEL="com.tailscale.tailscaled"
readonly DAEMONS_DIR="/Library/LaunchDaemons"
readonly PLIST="$DAEMONS_DIR/$LABEL.plist"
readonly SWAP_LOG="/var/log/dotfiles-tailscaled-swap.log"

say() { echo "[install-tailscale] $*"; }
err() { echo "[install-tailscale] Error: $*" >&2; }

# sudo, tailscale up and fdesetup all need someone to answer them.
have_terminal() { [ -t 0 ]; }

app_installed() { [ -d "$CASK_RECEIPT" ] || [ -d "$APP" ]; }

# Decide before anything changes: refuse, or name what the run will remove.
# Every branch says what to do next.
check_macos() {
  local plist
  if [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" != "1" ]; then
    err "the Tailscale daemon setup needs Apple silicon. Nothing was changed."
    return 1
  fi
  if app_installed; then
    # Uninstalling it needs sudo, and it cuts this Mac off Tailscale until the
    # daemon signs in, so an unattended run must never start that.
    if ! have_terminal; then
      err "the Tailscale app is installed and cannot run next to tailscaled. Uninstalling it needs a terminal. Nothing was changed."
      echo "  Run at the Mac, or on its local network: TAILSCALE_HEADLESS=1 $0"
      return 1
    fi
    say "the Tailscale app is installed; it will be uninstalled, and this Mac drops off Tailscale until the daemon signs in"
  elif pgrep -f "$APP_PROCESSES" >/dev/null; then
    err "the Tailscale app is gone, but its network extension is still running. Nothing was changed."
    echo "  Reboot, then re-run with TAILSCALE_HEADLESS=1. The Brewfile leaves the app"
    echo "  off this Mac while the tailscale formula is installed, so nothing undoes this."
    return 1
  fi
  for plist in "$DAEMONS_DIR" "$HOME/Library/LaunchAgents"; do
    if [ -e "$plist/homebrew.mxcl.tailscale.plist" ]; then
      err "Homebrew already runs a Tailscale service on this Mac. Nothing was changed."
      if [ "$plist" = "$DAEMONS_DIR" ]; then
        echo "  Stop it with: sudo brew services stop tailscale"
      else
        echo "  Stop it with: brew services stop tailscale"
      fi
      echo "  Then re-run with TAILSCALE_HEADLESS=1"
      return 1
    fi
  done
}

# The app and tailscaled both claim this Mac's Tailscale connection, so the app
# goes before the daemon arrives. The cask's own uninstall knows the pkg receipt
# and the login item; a copy installed by hand is removed by hand. The app's
# network extension often outlives it, and only a reboot clears that.
remove_app() {
  local i
  say "uninstalling the Tailscale app; this Mac drops off Tailscale until the daemon signs in"
  if [ -d "$CASK_RECEIPT" ] && ! brew uninstall --cask "$CASK"; then
    err "brew could not uninstall the Tailscale app, so nothing else was changed."
    return 1
  fi
  if [ -d "$APP" ]; then
    osascript -e "quit app id \"$APP_BUNDLE_ID\"" >/dev/null 2>&1 || true
    if ! sudo rm -rf "$APP"; then
      err "could not delete $APP, so nothing else was changed."
      return 1
    fi
  fi
  if pkgutil --pkg-info "$APP_PKG_ID" >/dev/null 2>&1; then
    sudo pkgutil --forget "$APP_PKG_ID" >/dev/null || true
  fi
  for ((i = 0; i < 30; i++)); do
    pgrep -f "$APP_PROCESSES" >/dev/null || return 0
    sleep 1
  done
  err "the Tailscale app is uninstalled, but its network extension is still running."
  echo "  Only a reboot clears it. Reboot, then re-run with TAILSCALE_HEADLESS=1."
  return 1
}

# Running, NeedsLogin, Stopped, ... or empty when the daemon does not answer.
backend_state() {
  local state
  state=$("$FORMULA_BIN/tailscale" status --json 2>/dev/null \
    | plutil -extract BackendState raw -o - - 2>/dev/null) || state=""
  echo "$state"
}

# The daemon passes through NoState and Starting; wait for it to settle.
settled_state() {
  local state="" i
  for ((i = 0; i < 30; i++)); do
    state=$(backend_state)
    case "$state" in
      Running | NeedsLogin | NeedsMachineAuth | Stopped) break ;;
    esac
    sleep 1
  done
  echo "$state"
}

# Runs as root, detached. install-system-daemon deletes the old daemon before it
# copies the new one, and it rewrites the launchd file without KeepAlive.
swap_script() {
  cat <<'ROOT'
set -u
formula_bin=$1 before=$2 token=$3 daemon=$4 plist=$5 label=$6
backup=$daemon.previous

install_from() {
  local tries=0
  "$1" install-system-daemon || return 1
  plutil -replace KeepAlive -bool true "$plist" || return 1
  launchctl bootout "system/$label"
  # bootout returns before the job is gone, and bootstrap fails until it is.
  until launchctl bootstrap system "$plist"; do
    tries=$((tries + 1))
    [ "$tries" -lt 15 ] || return 1
    sleep 1
  done
}

# A Mac that was connected must reconnect. Otherwise any answer will do.
healthy() {
  local state tries=0
  while [ "$tries" -lt 60 ]; do
    state=$("$formula_bin/tailscale" status --json 2>/dev/null \
      | plutil -extract BackendState raw -o - - 2>/dev/null) || state=""
    case "$before:$state" in
      Running:Running) return 0 ;;
      Running:* | *: | *:NoState) ;;
      *) return 0 ;;
    esac
    tries=$((tries + 1))
    sleep 1
  done
  return 1
}

# A leftover backup means an earlier run failed, so it is the last good version.
if [ -x "$daemon" ] && [ ! -x "$backup" ]; then
  if ! cp -p "$daemon" "$backup.tmp" || ! mv "$backup.tmp" "$backup"; then
    echo "done $token unchanged"
    exit 1
  fi
fi
if install_from "$formula_bin/tailscaled" && healthy; then
  rm -f "$backup"
  echo "done $token ok"
elif [ ! -x "$backup" ]; then
  "$formula_bin/tailscaled" uninstall-system-daemon
  echo "done $token removed"
elif install_from "$backup" && healthy; then
  rm -f "$backup"
  echo "done $token restored"
else
  echo "done $token failed"
fi
ROOT
}

# This Mac is often refreshed over Tailscale, so the swap runs in the background
# and finishes, or rolls back, even if the session that started it drops.
swap_daemon() {
  local token result="" i
  token="$$-$RANDOM"
  say "installing tailscaled; Tailscale drops for a moment"
  # shellcheck disable=SC2016 # expanded by the root shell, not here
  sudo /bin/bash -c 'umask 022; nohup /bin/bash -c "$1" swap "${@:3}" >"$2" 2>&1 </dev/null &' \
    launch "$(swap_script)" "$SWAP_LOG" \
    "$FORMULA_BIN" "$(backend_state)" "$token" "$DAEMON" "$PLIST" "$LABEL" || {
    err "could not run the install as root, so nothing was changed"
    return 1
  }
  for ((i = 0; i < 180; i++)); do
    result=$(sed -n "s/^done $token //p" "$SWAP_LOG" 2>/dev/null) || result=""
    [ -z "$result" ] || break
    sleep 1
  done
  case "$result" in
    ok) say "tailscaled is installed and starts at boot" && return 0 ;;
    restored) err "the new tailscaled did not reconnect, so the previous version was restored. See $SWAP_LOG" ;;
    removed) err "tailscaled did not start, so it was removed again. See $SWAP_LOG" ;;
    unchanged) err "could not back up the current tailscaled, so it was left as it is. See $SWAP_LOG" ;;
    *) err "tailscaled may not be running. See $SWAP_LOG" ;;
  esac
  return 1
}

sign_in() {
  local state up="sudo $FORMULA_BIN/tailscale up"
  state=$(settled_state)
  if [ "$state" = "NeedsLogin" ]; then
    if ! have_terminal; then
      err "this Mac is signed out of Tailscale. Run in a terminal: $up"
      return 1
    fi
    say "sign in with the link below (waits up to 10 minutes)"
    if ! sudo "$FORMULA_BIN/tailscale" up --timeout=10m; then
      err "sign-in did not finish. Run: $up"
      return 1
    fi
    say "signed in. Still to do by hand:"
    echo "  - Tailscale admin console: disable key expiry for this Mac, or it drops off later"
    echo "  - Tailscale admin console: remove this Mac's old entry, if it had one; its IP may have changed"
    if ! "$(dirname "$0")/remote-login.sh" status >/dev/null 2>&1; then
      echo "  - To reach this Mac over SSH, run: $(dirname "$0")/remote-login.sh on"
    fi
    echo "  - System Settings > General > Sharing: turn on Screen Sharing to use this Mac's screen remotely"
    state=$(settled_state)
  fi
  case "$state" in
    Running) return 0 ;;
    NeedsMachineAuth) err "approve this Mac in the Tailscale admin console, then re-run" ;;
    Stopped) err "Tailscale is turned off on this Mac. Run: $up" ;;
    *) err "tailscaled is not connected (state: ${state:-no answer})" ;;
  esac
  return 1
}

warn_if_sleep_is_on() {
  if pmset -g custom | awk '$1 == "sleep" && $2 != "0" { on = 1 } END { exit !on }'; then
    say "Warning: this Mac can still go to sleep and become unreachable. MACOS_ALWAYS_ON=1 stops that."
  fi
}

# With FileVault on, nothing starts after a cold boot until someone unlocks the
# disk. Never act on a detected daemon alone: it may be back on deliberately.
turn_off_filevault() {
  local active=0 status
  fdesetup isactive >/dev/null 2>&1 || active=$?
  status=$(fdesetup status 2>&1) || true
  case "$status" in
    *ecrypt*) say "FileVault is being turned off: $status" && return 0 ;;
  esac
  [ "$active" != "1" ] || return 0
  if [ "${TAILSCALE_HEADLESS:-0}" != "1" ]; then
    say "Warning: FileVault is on, so this Mac is unreachable after a cold boot until someone unlocks it."
    echo "  To turn it off: sudo fdesetup disable"
    return 0
  fi
  if [ "$active" != "0" ]; then
    err "FileVault is busy, so it was not turned off: $status"
    echo "  When it is done, run: sudo fdesetup disable"
    return 1
  fi
  if ! have_terminal; then
    err "FileVault is still on. Run in a terminal: sudo fdesetup disable"
    return 1
  fi
  say "TURNING OFF FILEVAULT (disk encryption), so this Mac can start without anyone unlocking it."
  echo "  Anyone who takes this Mac will be able to read its disk."
  echo "  To keep FileVault on, press Ctrl-C at the prompt. That also stops the install."
  if ! sudo fdesetup disable; then
    err "FileVault was not turned off. Run: sudo fdesetup disable"
    return 1
  fi
  status=$(fdesetup status 2>&1) || true
  case "$status" in
    *ecrypt* | *"FileVault is Off"*) say "$status" ;;
    *)
      err "FileVault still looks on: $status"
      echo "  Run: sudo fdesetup disable"
      return 1
      ;;
  esac
}

install_macos() {
  if [ "${TAILSCALE_HEADLESS:-0}" != "1" ] && [ ! -e "$PLIST" ]; then
    # install.sh drops TAILSCALE_HEADLESS for the rest of a run whose check
    # refused, so a half-finished switch lands here too. Say which it is.
    if [ -x "$FORMULA_BIN/tailscaled" ] && ! app_installed; then
      say "the switch to tailscaled is unfinished: the app is gone, the daemon is not in yet, and the Brewfile is keeping the app off"
      say "finish it with TAILSCALE_HEADLESS=1, or go back to the app as README.md says"
    else
      say "macOS uses the Brewfile cask tailscale-app; skipping"
    fi
    return 0
  fi
  check_macos || return 1
  # Before the app goes, so a missing formula never leaves this Mac with neither.
  if [ ! -x "$FORMULA_BIN/tailscaled" ]; then
    err "the tailscale formula is missing. Run: TAILSCALE_HEADLESS=1 ./install.sh --refresh"
    return 1
  fi
  if app_installed; then
    remove_app || return 1
  fi
  if [ -e "$PLIST" ] && cmp -s "$FORMULA_BIN/tailscaled" "$DAEMON"; then
    say "tailscaled is up to date"
  elif have_terminal; then
    swap_daemon || return 1
  else
    err "tailscaled needs installing or updating, which needs sudo. Run in a terminal: TAILSCALE_HEADLESS=${TAILSCALE_HEADLESS:-0} $0"
    return 1
  fi
  sign_in || return 1
  if [ "${TAILSCALE_HEADLESS:-0}" = "1" ]; then
    warn_if_sleep_is_on
  fi
  turn_off_filevault
}

case "${1:-}" in
  "" | --check) ;;
  *)
    err "unrecognized argument: $1"
    exit 1
    ;;
esac

if [ "$(uname -s)" = "Darwin" ]; then
  if [ "${1:-}" = "--check" ]; then
    check_macos
  else
    install_macos
  fi
  exit
fi

if [ "$(uname -s)" != "Linux" ] || [ "${1:-}" = "--check" ]; then
  echo "[install-tailscale] nothing to do on $(uname -s); skipping"
  exit 0
fi

if command -v tailscale >/dev/null 2>&1; then
  echo "[install-tailscale] tailscale already on PATH; skipping"
  exit 0
fi

echo "[install-tailscale] installing via https://tailscale.com/install.sh"
curl -fsSL https://tailscale.com/install.sh | sh
