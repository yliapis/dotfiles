#!/usr/bin/env bash
# remote-login.sh — turn this machine's SSH server on or off, or show its state.
#
# Run it by hand. The name keeps it out of install.sh's scripts/install-*.sh
# glob, so no install or refresh ever opens SSH.
#
# macOS only so far. This is Apple's own SSH server ("Remote Login" in System
# Settings), not Tailscale SSH. It uses launchctl because systemsetup
# -setremotelogin needs Full Disk Access, which sudo does not grant.

set -euo pipefail

readonly LABEL="com.openssh.sshd"
readonly SERVICE="system/$LABEL"
readonly PLIST="/System/Library/LaunchDaemons/ssh.plist"
readonly ACCESS_GROUP="com.apple.access_ssh"
readonly SETTINGS="System Settings > General > Sharing > Remote Login"

say() { echo "[remote-login] $*"; }
err() { echo "[remote-login] Error: $*" >&2; }

usage() {
  cat <<USAGE
Usage: $0 on | off [--force] | status

  on       turn SSH on, now and after every reboot
  off      turn SSH off; inside an SSH session this needs --force
  status   show the state; exits 0 only if SSH is on and survives a reboot
USAGE
}

is_running() { launchctl print "$SERVICE" >/dev/null 2>&1; }

# Apple ships the service disabled, so only an explicit entry survives a reboot.
# Older macOS prints "=> false" (not disabled) where newer prints "=> enabled".
is_enabled() {
  local overrides
  overrides=$(launchctl print-disabled system 2>/dev/null) || return 1
  grep -Eq "\"$LABEL\" => (enabled|false)" <<<"$overrides"
}

port_open() { nc -z -w 2 127.0.0.1 22 >/dev/null 2>&1; }

# launchctl returns before the service has finished starting or stopping.
wait_until() {
  local i
  for ((i = 0; i < 10; i++)); do
    "$@" && return 0
    sleep 1
  done
  return 1
}

macos_is_on() { is_running && port_open; }
macos_is_off() { ! is_running && ! port_open; }

macos_status() {
  if is_running && is_enabled; then
    say "SSH is on, and stays on after a reboot"
    return 0
  elif is_running; then
    say "SSH is on, but only until the next reboot"
  elif is_enabled; then
    say "SSH is off now, but turns on at the next reboot"
  else
    say "SSH is off"
  fi
  return 1
}

macos_fail() {
  err "$1"
  macos_status >&2 || true
  echo "  Check $SETTINGS" >&2
  return 1
}

# sudo drops SSH_CONNECTION, so running all of this as root would hide an SSH
# session from the check in macos_off.
can_change() {
  if [ "$(id -u)" = "0" ]; then
    err "run this as yourself, not with sudo; it asks for your password itself. Nothing was changed."
    return 1
  fi
  if ! [ -t 0 ]; then
    err "this needs sudo, which needs a terminal. Nothing was changed."
    echo "  Run in a terminal: $invocation" >&2
    return 1
  fi
}

warn_if_user_is_blocked() {
  local user
  user=$(id -un)
  dseditgroup -o read "$ACCESS_GROUP" >/dev/null 2>&1 || return 0
  if ! dseditgroup -o checkmember -m "$user" "$ACCESS_GROUP" >/dev/null 2>&1; then
    say "Warning: SSH will reject $user, who is not on the allowed list. Add them in $SETTINGS"
  fi
}

macos_on() {
  if is_running && is_enabled; then
    say "SSH is already on"
    warn_if_user_is_blocked
    return 0
  fi
  can_change || return 1
  say "turning SSH on, for every network this Mac joins; account passwords are accepted by default"
  sudo launchctl enable "$SERVICE" || macos_fail "could not enable SSH" || return 1
  if ! is_running; then
    sudo launchctl bootstrap system "$PLIST" || macos_fail "could not start SSH" || return 1
  fi
  wait_until macos_is_on || macos_fail "port 22 does not answer" || return 1
  macos_status || macos_fail "the setting was not saved" || return 1
  warn_if_user_is_blocked
}

macos_off() {
  if ! is_running && ! is_enabled; then
    say "SSH is already off"
    return 0
  fi
  if [ -n "${SSH_CONNECTION:-}" ] && [ "$force" != "1" ]; then
    err "this is an SSH session, and turning SSH off can lock you out. Nothing was changed."
    echo "  To do it anyway: $0 off --force" >&2
    return 1
  fi
  can_change || return 1
  say "turning SSH off"
  # Disable first: if stopping the service drops this session, the setting is
  # already saved. The check below decides whether the stop worked.
  sudo launchctl disable "$SERVICE" || macos_fail "could not disable SSH" || return 1
  if is_running; then
    sudo launchctl bootout "$SERVICE" || true
  fi
  wait_until macos_is_off || macos_fail "SSH did not stop, or something else answers on port 22" || return 1
  if is_enabled; then
    macos_fail "the setting was not saved"
    return 1
  fi
  say "SSH is off, and stays off after a reboot"
}

invocation="$0 $*"
force=0
case "$*" in
  on | off | status) action=$1 ;;
  "off --force") action=off force=1 ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac

platform=$(uname -s)
case "$platform:$action" in
  Darwin:on) macos_on ;;
  Darwin:off) macos_off ;;
  Darwin:status) macos_status ;;
  *)
    err "$platform is not supported yet, only macOS. Nothing was changed."
    exit 1
    ;;
esac
