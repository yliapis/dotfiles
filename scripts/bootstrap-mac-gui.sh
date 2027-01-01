#!/usr/bin/env bash
# bootstrap-mac-gui.sh — set this Mac's scroll direction, Dock, and dark mode.
# Run by `make bootstrap-mac-gui`. To change a setting, edit it below.
#
# The Dock is replaced, not merged: anything not listed here leaves it. The old
# Dock is saved first, and the script prints the command that restores it.
#
# Quit System Settings first; while open, it can overwrite these changes.
#
# Run it by hand. The name keeps it out of install.sh's scripts/install-*.sh
# glob, so no install or refresh ever resets the Dock.

set -euo pipefail

# In Dock order. Apps that are not installed are skipped.
readonly DOCK_APPS=(
  "App Store"
  "System Settings"
  "Activity Monitor"
  "System Information"
  "Boom 3D"
  "Warp"
  "iTerm"
  "Claude"
  "ChatGPT"
  "Visual Studio Code"
  "Sublime Text"
  "Linear"
  "Notion"
  "Preview"
  "Safari"
  "Google Chrome"
  "Brave Browser"
  "Bandcamp"
  "TIDAL"
  "Spotify"
  "FaceTime"
  "Phone"
  "Messages"
  "FindMy"
)

say() { echo "[bootstrap-mac-gui] $*"; }
die() {
  echo "[bootstrap-mac-gui] Error: $*" >&2
  exit 1
}

find_app() {
  local dir
  # Utilities first: an app moved there wins over an older copy in /Applications.
  for dir in /Applications/Utilities /Applications /System/Applications /System/Applications/Utilities; do
    if [ -d "$dir/$1.app" ]; then
      echo "$dir/$1.app"
      return 0
    fi
  done
  return 1
}

set_scroll_direction() {
  # false = traditional, true = "natural". Mouse and trackpad share this.
  defaults write -g com.apple.swipescrolldirection -bool false
  say "scroll direction set; if it was different, log out and in to apply it"
}

set_dock() {
  local backup app path
  backup="$HOME/.local/state/dotfiles/dock-$(date -u +%Y-%m-%dT%H-%M-%SZ).plist"
  mkdir -p "$(dirname "$backup")"
  defaults export com.apple.dock "$backup"
  say "saved the current Dock. To restore it: defaults import com.apple.dock '$backup' && killall Dock"

  defaults write com.apple.dock autohide -bool false
  defaults write com.apple.dock orientation -string bottom
  defaults write com.apple.dock tilesize -int 54
  defaults write com.apple.dock show-recents -bool true

  dockutil --remove all --no-restart
  for app in "${DOCK_APPS[@]}"; do
    if path=$(find_app "$app"); then
      dockutil --add "$path" --no-restart
    else
      say "$app is not installed; skipping"
    fi
  done
  dockutil --add /Applications --view auto --display folder --sort name --no-restart
  dockutil --add /Applications/Utilities --view auto --display folder --sort name --no-restart
  dockutil --add "$HOME/Downloads" --view grid --display folder --sort dateadded --no-restart
  killall Dock
  say "Dock set"
}

set_dark_mode() {
  osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true' ||
    die "could not set dark mode; the other settings were applied. Allow your terminal to control System Events in System Settings > Privacy & Security > Automation, then run this again."
  say "dark mode set"
}

[ "$(uname -s)" = "Darwin" ] || die "this is only for macOS. Nothing was changed."
[ "$(id -u)" != "0" ] || die "run this as yourself, not with sudo. Nothing was changed."
command -v dockutil >/dev/null || die "dockutil not found. Run: brew install dockutil. Nothing was changed."

set_scroll_direction
set_dock
# Last, because it fails until macOS gets permission from the user.
set_dark_mode
