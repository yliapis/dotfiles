#!/usr/bin/env zsh
# install.sh — bootstrap or refresh this dotfiles repo on the local machine.
#
# Usage:
#   ./install.sh                      # initial bootstrap; do not source it
#   make install                      # same, plus the Brewfile and coding-tools sync
#   ./install.sh --refresh            # maintenance refresh (make refresh)
#   BREW_BUNDLE=1 ./install.sh        # Linux: also run the Brewfile
#   GUI_INSTALL=1 ./install.sh        # deprecated alias for BREW_BUNDLE=1
#   HERDR_PLUGIN_INSTALL=1 ./install.sh   # also install herdr plugins
#   INSTALL_PI=0 ./install.sh         # skip the pi coding agent
#   INSTALL_RUST=1 ./install.sh       # also install Rust (rustup)
#   UNINSTALL_RUST=1 ./install.sh     # remove Rust; DELETES ~/.cargo AND ~/.rustup
#   INSTALL_SNAPS=1 ./install.sh      # Linux: also install the snap packages
#   BACKUP_OLD_DOTFILES=1 ./install.sh    # back up the home files it overwrites
#   APT_UPGRADE=1 ./install.sh        # Linux: also run apt update/upgrade
#   SYNC_CODING_TOOLS=1 ./install.sh  # also run sync-coding-tools.sh
#   SYNC_CODING_TOOLS_DEST=/path ./install.sh  # sync under /path (default: $HOME)
#   BREW_BUNDLE_MAS=1 ./install.sh --refresh  # also run mas.Brewfile
#   CLEAR_CACHE=1 ./install.sh --refresh
#   TAILSCALE_HEADLESS=1 ./install.sh  # macOS: Tailscale at boot; TURNS OFF FILEVAULT
#   MACOS_ALWAYS_ON=1 ./install.sh    # macOS: no idle sleep, restart after a power cut
#
# Modes:
#   install   (default) platform/shell detect, Homebrew, optional Brewfile,
#                       copy home-config/, wire shell extras, run
#                       scripts/install-*.sh, optional sync-coding-tools.sh.
#   refresh   (--refresh) optional brew bundle / full re-bootstrap, brew
#                       upgrades, optional sync-coding-tools.sh, optional
#                       install-*.sh.
#
# Flags (CLI only; no positional arguments):
#   -r, --refresh         Set MODE=refresh (maintenance path above).
#   -h, --help            Print this usage and exit.
#   BREW_BUNDLE and other options are set via environment variables only.
#
# Environment variables (all optional; defaults shown):
#   MODE=install          install | refresh. -r / --refresh sets refresh.
#   BREW_BUNDLE=          Empty by default. On macOS the Brewfile always runs;
#                         on Linux set to 1 to run it. make install passes
#                         BREW_BUNDLE=1 unless you override it. GUI_INSTALL is
#                         a deprecated alias.
#   BREW_BUNDLE_MAS=      Unset by default. When 1, run mas.Brewfile (mas apps).
#                         On macOS install, empty/unset self-sets to 1; on
#                         Linux install and on refresh it stays unset unless
#                         you pass BREW_BUNDLE_MAS=1.
#   HERDR_PLUGIN_INSTALL=0
#                         Opt in to scripts/install-herdr-plugins.sh when 1;
#                         off by default in both modes. The script stays
#                         runnable directly regardless of this setting.
#   INSTALL_PI=1          Both modes: run scripts/install-pi.sh (the pi coding
#                         agent, https://pi.dev) when 1. On by default; set to
#                         0 to skip. The script stays runnable directly.
#   INSTALL_RUST=0        Both modes: run scripts/install-rust.sh (Rust via
#                         https://rustup.rs) when 1. Off by default. Installs
#                         Rust, or updates it if rustup is already there.
#   UNINSTALL_RUST=0      Both modes: when 1, remove that Rust if present.
#                         Overrides INSTALL_RUST. DELETES ~/.cargo and ~/.rustup,
#                         including programs from `cargo install`.
#   INSTALL_SNAPS=0       Both modes, Linux only: run scripts/install-snaps.sh
#                         (snap packages) when 1. Off by default. Fails if snap
#                         is not installed.
#   BACKUP_OLD_DOTFILES=0 Install, and refresh with RERUN_INSTALL=1: these
#                         overwrite the $HOME copies of the home-config/ files.
#                         When 1, first copy each one that differs to
#                         ~/.dotfiles-backup-<UTC-timestamp>/, with the same
#                         directory structure. make unlink does not remove or
#                         restore home-config/ files.
#   SYNC_CODING_TOOLS=0   Both modes: run scripts/sync-coding-tools.sh when 1.
#                         Off by default. make install and make refresh pass
#                         SYNC_CODING_TOOLS=1 unless you override it.
#   SYNC_CODING_TOOLS_DEST=$HOME
#                         Parent dest for the coding-tools sync. Per-tool
#                         homes default under this dest. make install,
#                         make refresh, and make sync pass $HOME unless
#                         you override it.
#   APT_UPGRADE=0         Both modes, Linux only: apt-get update plus
#                         apt-get upgrade when 1. No-op where apt-get is
#                         absent, macOS included.
#   TAILSCALE_HEADLESS=0  Both modes, macOS on Apple silicon only: when 1,
#                         UNINSTALL THE TAILSCALE APP, run tailscaled at boot
#                         in its place, sign in, and TURN OFF FILEVAULT (disk
#                         encryption). Needed once; later runs detect the
#                         daemon. See README.md.
#   MACOS_ALWAYS_ON=0     Both modes, macOS only: when 1, stop idle sleep and,
#                         where supported, restart after a power cut.
#   CLEAR_CACHE=0         Refresh only: brew bundle cleanup --force when 1.
#   RERUN_INSTALL=0       Refresh only: when 1, re-run full bootstrap instead
#                         of just brew bundle.
#   REFRESH_BREWFILE=1    Refresh only: run brew bundle unless RERUN_INSTALL=1.
#   REFRESH_SCRIPTS=1     Refresh only: re-run scripts/install-*.sh when 1.

# Sourced, `exit` would close the caller's shell and $0 would not be this file.
if [[ "${ZSH_EVAL_CONTEXT:-}" == *:file* || ( -n "${BASH_VERSION:-}" && "${BASH_SOURCE[0]}" != "$0" ) ]]; then
  echo "Error: install.sh must be executed, not sourced. Run ./install.sh" >&2
  return 1
fi

DOTFILES_ROOT="$(cd "$(dirname "$0")" && pwd)"

MODE=${MODE:-install}
BREW_BUNDLE=${BREW_BUNDLE:-${GUI_INSTALL:-}}
CLEAR_CACHE=${CLEAR_CACHE:-0}
RERUN_INSTALL=${RERUN_INSTALL:-0}
REFRESH_BREWFILE=${REFRESH_BREWFILE:-1}
REFRESH_SCRIPTS=${REFRESH_SCRIPTS:-1}
HERDR_PLUGIN_INSTALL=${HERDR_PLUGIN_INSTALL:-0}
INSTALL_PI=${INSTALL_PI:-1}
INSTALL_RUST=${INSTALL_RUST:-0}
UNINSTALL_RUST=${UNINSTALL_RUST:-0}
INSTALL_SNAPS=${INSTALL_SNAPS:-0}
BACKUP_OLD_DOTFILES=${BACKUP_OLD_DOTFILES:-0}
SYNC_CODING_TOOLS=${SYNC_CODING_TOOLS:-0}
SYNC_CODING_TOOLS_DEST=${SYNC_CODING_TOOLS_DEST:-$HOME}
APT_UPGRADE=${APT_UPGRADE:-0}
TAILSCALE_HEADLESS=${TAILSCALE_HEADLESS:-0}
MACOS_ALWAYS_ON=${MACOS_ALWAYS_ON:-0}
# Read by the Brewfile; only prepare_tailscale_headless may set it.
unset HOMEBREW_TAILSCALE_HEADLESS

# Homebrew >= 6.0 upgrades `auto_updates true` casks on a plain `brew upgrade`
# (and through `brew bundle`). Those apps ship their own updaters, and some need
# root to swap themselves out: Docker Desktop's cask uninstall deletes files
# under /Library/PrivilegedHelperTools, so brew shells out to sudo. An unattended
# refresh has no tty to answer the password prompt, and the upgrade then dies
# *after* the app artifact is moved out of /Applications, leaving the machine
# with no Docker Desktop at all. Let the self-updating casks update themselves.
export HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS=1

print_usage() {
  sed -n '4,36p' "$DOTFILES_ROOT/install.sh" | sed 's/^# //'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--refresh)
      MODE=refresh
      shift
      ;;
    -h|--help)
      print_usage
      exit 0
      ;;
    *)
      echo "Error: unrecognized argument: $1" >&2
      exit 1
      ;;
  esac
done

case "$MODE" in
  install|refresh) ;;
  *)
    echo "Error: invalid MODE=$MODE (expected install or refresh)" >&2
    exit 1
    ;;
esac

REFRESH_FAILURES=()

# Run one step, recording a failure instead of aborting so later steps still
# run. do_bootstrap and do_refresh report the collected names and exit non-zero.
run_step() {
  local label=$1
  shift
  "$@" && return 0
  echo "Error: $label failed"
  REFRESH_FAILURES+=("$label")
  return 0
}

run_install_scripts() {
  if [ ! -d "$DOTFILES_ROOT/scripts" ]; then
    return 0
  fi
  local failed=0
  for script in "$DOTFILES_ROOT/scripts"/install-*.sh; do
    [ -f "$script" ] || continue
    if [ "$script" = "$DOTFILES_ROOT/scripts/install-herdr-plugins.sh" ] && [ "$HERDR_PLUGIN_INSTALL" != "1" ]; then
      echo "HERDR_PLUGIN_INSTALL not set to 1; skipping $(basename "$script")"
      continue
    fi
    if [ "$script" = "$DOTFILES_ROOT/scripts/install-pi.sh" ] && [ "$INSTALL_PI" != "1" ]; then
      echo "INSTALL_PI not set to 1; skipping $(basename "$script")"
      continue
    fi
    if [ "$script" = "$DOTFILES_ROOT/scripts/install-rust.sh" ] && [ "$INSTALL_RUST" != "1" ] && [ "$UNINSTALL_RUST" != "1" ]; then
      echo "INSTALL_RUST not set to 1; skipping $(basename "$script")"
      continue
    fi
    if [ "$script" = "$DOTFILES_ROOT/scripts/install-snaps.sh" ] && [ "$INSTALL_SNAPS" != "1" ]; then
      echo "INSTALL_SNAPS not set to 1; skipping $(basename "$script")"
      continue
    fi
    echo "running $(basename "$script")"
    if ! bash "$script"; then
      echo "Error: $(basename "$script") failed"
      failed=1
    fi
  done
  return "$failed"
}

backup_home_config() {
  local src_dir=$1 backup_dir files rel
  backup_dir="$HOME/.dotfiles-backup-$(date -u +%Y-%m-%dT%H-%M-%SZ)"
  files=$(cd "$src_dir" && find . ! -type d) || return 1
  while IFS= read -r rel; do
    rel=${rel#./}
    [ -e "$HOME/$rel" ] || continue
    cmp -s "$src_dir/$rel" "$HOME/$rel" && continue
    mkdir -p "$(dirname "$backup_dir/$rel")" || return 1
    # -L: GNU cp overwrites the target of a symlink, so save the contents.
    cp -pL "$HOME/$rel" "$backup_dir/$rel" || return 1
    echo "backed up $HOME/$rel to $backup_dir/$rel"
  done <<< "$files"
}

copy_home_config() {
  local src_dir="$DOTFILES_ROOT/home-config"
  if [ ! -d "$src_dir" ]; then
    echo "Error: missing home-config dir: $src_dir"
    exit 1
  fi
  if [[ "$BACKUP_OLD_DOTFILES" == "1" ]] && ! backup_home_config "$src_dir"; then
    echo "Error: backup failed; home files not overwritten"
    exit 1
  fi
  echo "copying $src_dir/ into $HOME (overwriting)"
  cp -af "$src_dir/." "$HOME/"
}

# Managed shell extras: single source line in ~/.zshrc / ~/.bashrc that points at
# the shared entrypoint, which sets up tools for whichever shell is running it.
ensure_dotfiles_shell_extras_source() {
  local snippet="$HOME/.shell_extras.sh"
  if [ ! -f "$snippet" ]; then
    echo "Error: missing shell extras: $snippet"
    exit 1
  fi
  if grep -qF '# dotfiles: shell extras (managed by dotfiles/install.sh)' "$DEFAULT_PROFILE_FILE" 2>/dev/null; then
    return 0
  fi
  printf '\n' >> "$DEFAULT_PROFILE_FILE"
  printf '%s\n' '# dotfiles: shell extras (managed by dotfiles/install.sh)' >> "$DEFAULT_PROFILE_FILE"
  printf '[ -f %q ] && . %q\n' "$snippet" "$snippet" >> "$DEFAULT_PROFILE_FILE"
}

detect_platform() {
  case "$OSTYPE" in
    darwin*)
      echo "macos detected"
      ;;
    linux-gnu*)
      echo "linux-gnu detected (likely ubuntu)"
      ;;
    "")
      echo "Error: OSTYPE undefined, try setting the variable properly"
      exit 1
      ;;
    *)
      echo "unsupported platform detected: $OSTYPE"
      exit 1
      ;;
  esac
}

detect_shell() {
  if [ "${SHELL##*/}" = "zsh" ]; then
    echo "zsh detected"
    SHELL_DETECTED="zsh"
  elif [ "${SHELL##*/}" = "bash" ]; then
    echo "bash detected"
    SHELL_DETECTED="bash"
  else
    echo "unsupported shell detected: $SHELL"
    exit 1
  fi

  if [ "$SHELL_DETECTED" = "zsh" ]; then
    DEFAULT_PROFILE_FILE="$HOME/.zshrc"
  elif [ "$SHELL_DETECTED" = "bash" ]; then
    DEFAULT_PROFILE_FILE="$HOME/.bashrc"
  fi
}

# Ubuntu/Debian system packages: the apt counterpart to upgrade_brew. Guarded on
# the platform and on apt-get so macOS and any non-apt Linux skip it instead of
# failing. `sudo env DEBIAN_FRONTEND=...` rather than a leading assignment: sudo
# scrubs the environment, and setting the variable on sudo's own command line
# needs the sudoers setenv permission, while env is just a command sudo runs.
# Without it an unattended run stalls on a conffile or service-restart prompt.
upgrade_apt() {
  if [[ "$APT_UPGRADE" != "1" ]]; then
    echo "APT_UPGRADE not set to 1; skipping apt update/upgrade"
    return 0
  fi
  case "$OSTYPE" in
    linux-gnu*) ;;
    *) return 0 ;;
  esac
  if ! command -v apt-get > /dev/null 2>&1; then
    echo "apt-get not found; skipping apt update/upgrade"
    return 0
  fi
  echo "updating apt package lists"
  sudo apt-get update || return 1
  echo "upgrading apt packages"
  sudo env DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
}

ensure_curl() {
  if command -v curl > /dev/null 2>&1; then
    return 0
  fi
  case "$OSTYPE" in
    linux-gnu*)
      sudo apt install --update curl
      ;;
    *)
      echo "curl expected to be installed; exiting"
      exit 1
      ;;
  esac
}

ensure_tilix() {
  case "$OSTYPE" in
    linux-gnu*)
      echo "installing tilix terminal emulator"
      sudo apt-get install tilix
      ;;
  esac
}

ensure_profile_file() {
  if [ -f "$DEFAULT_PROFILE_FILE" ]; then
    echo "profile file exists"
  else
    echo "profile file does not exist, creating"
    touch "$DEFAULT_PROFILE_FILE"
  fi
}

ensure_homebrew() {
  if command -v brew &> /dev/null; then
    return 0
  fi
  echo "installing homebrew"
  bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  case "$OSTYPE" in
    darwin*)    BREW_ROOT="/opt/homebrew" ;;
    linux-gnu*) BREW_ROOT="/home/linuxbrew/.linuxbrew" ;;
  esac
  # activate for this script session; persistent PATH setup lives in ~/.shell_extras.sh
  eval "$("$BREW_ROOT/bin/brew" shellenv)"
}

disable_brew_analytics() {
  # https://docs.brew.sh/Analytics
  brew analytics off
}

run_brewfile() {
  echo "Running full brew install from Brewfile"
  brew bundle --file="$DOTFILES_ROOT/Brewfile"
}

run_brewfile_mas() {
  if [[ "$BREW_BUNDLE_MAS" != "1" ]]; then
    return 0
  fi
  if [[ "$OSTYPE" != darwin* ]]; then
    echo "BREW_BUNDLE_MAS=1 but not macOS; skipping mas.Brewfile"
    return 0
  fi
  echo "Running mas brew install from mas.Brewfile"
  brew bundle --file="$DOTFILES_ROOT/mas.Brewfile"
}

# Decide between the Tailscale app and tailscaled before the Brewfile installs
# either. A refusal drops the request for the whole run, so FileVault stays on.
prepare_tailscale_headless() {
  if [[ "$TAILSCALE_HEADLESS" != "1" ]]; then
    return 0
  fi
  if [[ "$OSTYPE" != darwin* ]]; then
    echo "TAILSCALE_HEADLESS=1 but not macOS; skipping"
    return 0
  fi
  if ! bash "$DOTFILES_ROOT/scripts/install-tailscale.sh" --check; then
    export TAILSCALE_HEADLESS=0
    return 1
  fi
  export TAILSCALE_HEADLESS HOMEBREW_TAILSCALE_HEADLESS=1
}

apply_macos_always_on() {
  if [[ "$MACOS_ALWAYS_ON" != "1" ]]; then
    return 0
  fi
  if [[ "$OSTYPE" != darwin* ]]; then
    echo "MACOS_ALWAYS_ON=1 but not macOS; skipping"
    return 0
  fi
  bash "$DOTFILES_ROOT/scripts/macos-always-on.sh"
}

run_brewfile_if_enabled() {
  if [[ "$OSTYPE" == darwin* ]] || [ "$BREW_BUNDLE" = "1" ]; then
    run_brewfile
  else
    echo "non macos detected and BREW_BUNDLE not set to 1; skipping Brewfile"
  fi
}

sync_coding_tools() {
  if [[ "$SYNC_CODING_TOOLS" != "1" ]]; then
    echo "SYNC_CODING_TOOLS not set to 1; skipping sync-coding-tools.sh"
    return 0
  fi
  if [[ -x "$DOTFILES_ROOT/scripts/sync-coding-tools.sh" ]]; then
    SYNC_CODING_TOOLS_DEST="$SYNC_CODING_TOOLS_DEST" \
      "$DOTFILES_ROOT/scripts/sync-coding-tools.sh"
  fi
}

upgrade_brew() {
  run_step "brew upgrade" brew upgrade
  # --greedy-latest, not --greedy: HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS above
  # does not apply to --greedy, which would drag the self-updating casks back in.
  # --greedy-latest still covers `version :latest` casks, which brew cannot
  # version-compare and would otherwise never upgrade.
  run_step "brew upgrade --cask" brew upgrade --cask --greedy-latest
}

cleanup_brew_cache() {
  if [[ "$CLEAR_CACHE" == "1" ]]; then
    # Union both brewfiles so mas apps are not treated as orphans.
    brew bundle cleanup --force \
      --file=<(cat "$DOTFILES_ROOT/Brewfile" "$DOTFILES_ROOT/mas.Brewfile")
  fi
}

do_bootstrap() {
  echo "beginning dotfiles install"

  detect_platform
  detect_shell
  run_step "apt upgrade" upgrade_apt
  ensure_curl
  ensure_tilix
  ensure_profile_file
  ensure_homebrew
  disable_brew_analytics
  run_step "TAILSCALE_HEADLESS check" prepare_tailscale_headless
  run_step "brew bundle" run_brewfile_if_enabled
  run_step "brew bundle (mas)" run_brewfile_mas
  copy_home_config
  ensure_dotfiles_shell_extras_source
  run_step "MACOS_ALWAYS_ON" apply_macos_always_on
  run_step "install scripts" run_install_scripts
  run_step "sync-coding-tools.sh" sync_coding_tools

  if (( ${#REFRESH_FAILURES[@]} )); then
    echo "dotfiles install finished with failures: ${REFRESH_FAILURES[*]}"
    exit 1
  fi

  echo "dotfiles install complete"
}

do_refresh() {
  cd "$DOTFILES_ROOT" || exit 1

  if [[ "$RERUN_INSTALL" == "1" ]]; then
    do_bootstrap
  else
    run_step "TAILSCALE_HEADLESS check" prepare_tailscale_headless
    run_step "MACOS_ALWAYS_ON" apply_macos_always_on
    if [[ "$REFRESH_BREWFILE" == "1" ]]; then
      run_step "brew bundle" run_brewfile
    fi
    run_step "brew bundle (mas)" run_brewfile_mas
  fi

  run_step "brew bundle cleanup" cleanup_brew_cache
  upgrade_brew
  run_step "apt upgrade" upgrade_apt
  run_step "sync-coding-tools.sh" sync_coding_tools

  if [[ "$REFRESH_SCRIPTS" == "1" ]]; then
    run_step "install scripts" run_install_scripts
  fi

  if (( ${#REFRESH_FAILURES[@]} )); then
    echo "dotfiles refresh finished with failures: ${REFRESH_FAILURES[*]}"
    exit 1
  fi

  echo "dotfiles refresh complete"
}

if [[ "$MODE" == "refresh" ]]; then
  do_refresh
else
  # install: empty/unset BREW_BUNDLE_MAS self-sets to 1 on macOS only.
  if [[ -z "$BREW_BUNDLE_MAS" && "$OSTYPE" == darwin* ]]; then
    BREW_BUNDLE_MAS=1
  fi
  do_bootstrap
fi
