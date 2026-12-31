#!/usr/bin/env bash
# local-dns.sh — choose the name.local that other devices on this network use
# to reach this Mac, or put the original name back.
#
#   HOSTNAME=mybox ./scripts/local-dns.sh   # this Mac becomes mybox.local
#   REVERT=1 ./scripts/local-dns.sh         # restore the original name
#   ./scripts/local-dns.sh                  # show the name; change nothing
#
# macOS only so far. This sets LocalHostName, which macOS announces over mDNS.
# It leaves alone ComputerName, HostName, and the name the router gives out.
#
# Run it by hand. The name keeps it out of install.sh's scripts/install-*.sh
# glob, so no install or refresh ever renames the machine.

set -euo pipefail
export LC_ALL=C # keeps [A-Za-z] to ASCII

readonly SAVED="$HOME/.local/state/dotfiles/local-dns.original"

say() { echo "[local-dns] $*"; }
err() { echo "[local-dns] Error: $*" >&2; }

usage() {
  cat <<USAGE
Usage: [HOSTNAME=<name> | REVERT=1] $0

  HOSTNAME=<name>  make this Mac <name>.local
  REVERT=1         restore the name it had before the first change;
                   HOSTNAME is then ignored
  neither          show the current name; change nothing
USAGE
}

current_name() { scutil --get LocalHostName; }

valid_name() { [[ "$1" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]; }

# Print each IPv4 address that answers to $1.local within $2 seconds.
lookup() { dns-sd -t "$2" -G v4 "$1.local" | awk '$2 == "Add" && !seen[$6]++ { print $6 }'; }

# Read addresses on stdin; print the ones that belong to another device.
not_ours() { grep -vxF "$(ifconfig | awk '$1 == "inet" { print $2 }')" || true; }

resolves_here() {
  local found
  found=$(lookup "$1" 1)
  [ -n "$found" ] && [ -z "$(not_ours <<<"$found")" ]
}

can_change() {
  if [ "$(id -u)" = "0" ]; then
    err "run this as yourself, not with sudo; it asks for your password itself. Nothing was changed."
    return 1
  fi
  if ! [ -t 0 ]; then
    err "this needs sudo, which needs a terminal. Nothing was changed."
    return 1
  fi
}

# macOS would quietly settle for a name like mybox-2 instead.
check_not_taken() {
  local other
  other=$(lookup "$1" 2 | not_ours)
  if [ -n "$other" ]; then
    err "another device already answers to $1.local (${other//$'\n'/, }). Nothing was changed."
    return 1
  fi
}

apply_name() {
  local i now
  sudo scutil --set LocalHostName "$1" || return 1
  for ((i = 0; i < 5; i++)); do
    if resolves_here "$1"; then break; fi
  done
  # Read the name last: macOS changes it if another device objects.
  now=$(current_name)
  if [ "$now" != "$1" ]; then
    err "asked for $1.local, but macOS chose $now.local"
    return 2
  fi
  if [ "$i" = "5" ]; then
    say "Warning: the name is saved, but $1.local does not resolve to this Mac yet. Is it on a network?"
  fi
}

show() {
  say "this Mac is $(current_name).local"
  if [ -e "$SAVED" ]; then
    say "REVERT=1 restores $(cat "$SAVED").local"
  fi
}

set_name() {
  local name=${1%.local} old new_save=0 rc=0
  if ! valid_name "$name"; then
    err "'$1' is not a valid name. Use 1-63 letters, digits, and hyphens, with no hyphen at either end. Nothing was changed."
    return 1
  fi
  old=$(current_name)
  if [ "$name" = "$old" ]; then
    say "this Mac is already $name.local"
    return 0
  fi
  can_change || return 1
  check_not_taken "$name" || return 1
  # Only the first change saves a name, so REVERT=1 always goes back to the
  # original and not to the previous attempt.
  if ! [ -e "$SAVED" ]; then
    mkdir -p "$(dirname "$SAVED")"
    printf '%s\n' "$old" >"$SAVED"
    new_save=1
  fi
  say "renaming $old.local to $name.local"
  apply_name "$name" || rc=$?
  if [ "$rc" = "1" ]; then
    if [ "$new_save" = "1" ]; then rm -f "$SAVED"; fi
    err "could not set the name. Nothing was changed."
  fi
  [ "$rc" = "0" ] || return 1
  say "this Mac is now $name.local; $old.local stops working. To undo: REVERT=1 $0"
}

revert_name() {
  local original old
  if ! [ -e "$SAVED" ]; then
    err "there is no saved name to restore. Nothing was changed."
    return 1
  fi
  original=$(cat "$SAVED")
  if ! valid_name "$original"; then
    err "$SAVED does not hold a valid name. Nothing was changed."
    return 1
  fi
  old=$(current_name)
  if [ "$original" != "$old" ]; then
    can_change || return 1
    check_not_taken "$original" || return 1
    say "restoring $old.local to $original.local"
    if ! apply_name "$original"; then
      err "the original name was not restored; $SAVED still holds it"
      return 1
    fi
  fi
  rm -f "$SAVED"
  say "this Mac is $original.local again"
}

case "$*" in
  "") ;;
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
if [ "$platform" != "Darwin" ]; then
  err "$platform is not supported yet, only macOS. Nothing was changed."
  exit 1
fi

case "${REVERT:-0}" in
  0) ;;
  1)
    revert_name
    exit
    ;;
  *)
    err "REVERT must be 1 or 0, not '$REVERT'. Nothing was changed."
    exit 1
    ;;
esac

# Bash fills in $HOSTNAME by itself when the caller did not set it, so only the
# environment shows whether a name was asked for.
if name=$(printenv HOSTNAME); then
  set_name "$name"
else
  show
fi
