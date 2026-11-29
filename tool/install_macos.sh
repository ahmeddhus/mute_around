#!/bin/bash
# Builds Mute Around for macOS in release mode and installs it into
# /Applications (or another folder), replacing any earlier copy.
#
#   tool/install_macos.sh [--dest DIR] [--open]
#
#   --dest DIR   install into DIR instead of /Applications
#   --open       launch the installed app when done
#
# Needs no sudo: /Applications is writable by admin users. The virtual
# microphone (HAL plug-in) is installed by the app's own setup screen, not
# by this script.
set -euo pipefail

APP_NAME="Mute Around.app"
BUNDLE_ID="com.ahmeddhus.mutearound.muteAround"
DEST_DIR="/Applications"
OPEN_AFTER=0

usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dest)
      [[ $# -ge 2 ]] || { echo "error: --dest needs a directory" >&2; exit 2; }
      DEST_DIR="$2"
      shift 2
      ;;
    --open) OPEN_AFTER=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) echo "error: unknown option $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$(uname -s)" == "Darwin" ]] || { echo "error: this script runs on macOS only" >&2; exit 1; }
[[ -d "$DEST_DIR" ]] || { echo "error: $DEST_DIR does not exist" >&2; exit 1; }
[[ -w "$DEST_DIR" ]] || {
  echo "error: $DEST_DIR is not writable by $(whoami). Use an admin account or --dest ~/Applications." >&2
  exit 1
}

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# cargo may be installed but not on PATH: rustup's default location, or
# Homebrew's keg-only rustup. Look there before giving up.
if ! command -v cargo >/dev/null; then
  for dir in "$HOME/.cargo/bin" /opt/homebrew/opt/rustup/bin /usr/local/opt/rustup/bin; do
    if [[ -x "$dir/cargo" ]]; then
      export PATH="$dir:$PATH"
      break
    fi
  done
fi
if ! command -v cargo >/dev/null; then
  echo "error: cargo not found. Install Rust with rustup (https://rustup.rs):" >&2
  echo "  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh" >&2
  echo "then open a new terminal and run this script again." >&2
  exit 1
fi
for tool in flutter cmake xcodebuild; do
  command -v "$tool" >/dev/null || {
    echo "error: $tool not found. Run /setup-macos in Claude Code or see README 'Build from source'." >&2
    exit 1
  }
done

if git submodule status | grep -q '^-'; then
  echo "==> Initialising submodules"
  git submodule update --init --recursive
fi

echo "==> flutter pub get"
flutter pub get

echo "==> Generating code"
dart run build_runner build -d

echo "==> Building release app (the first build takes a few minutes)"
flutter build macos --release

SRC="$ROOT/build/macos/Build/Products/Release/$APP_NAME"
[[ -d "$SRC" ]] || { echo "error: build finished but $SRC is missing" >&2; exit 1; }

DEST="$DEST_DIR/$APP_NAME"

# The app keeps running in the menu bar after its window closes, so ask a
# running copy to quit before replacing it.
if pgrep -f "/$APP_NAME/Contents/MacOS/" >/dev/null; then
  echo "==> Quitting the running Mute Around"
  osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
  for _ in {1..20}; do
    pgrep -f "/$APP_NAME/Contents/MacOS/" >/dev/null || break
    sleep 0.5
  done
  if pgrep -f "/$APP_NAME/Contents/MacOS/" >/dev/null; then
    echo "error: Mute Around is still running. Quit it from the menu bar and run this again." >&2
    exit 1
  fi
fi

echo "==> Installing to $DEST"
# Copy next to the destination first so a failed copy leaves the old app intact.
STAGING="$DEST_DIR/.$APP_NAME.installing"
rm -rf "$STAGING"
ditto "$SRC" "$STAGING"
rm -rf "$DEST"
mv "$STAGING" "$DEST"

echo "Installed $DEST"
if [[ ! -d "/Library/Audio/Plug-Ins/HAL/MuteAround.driver" ]]; then
  echo "The virtual microphone isn't installed yet: open the app and click"
  echo "'Install Mute Around microphone' on the setup screen."
fi

if [[ "$OPEN_AFTER" -eq 1 ]]; then
  open "$DEST"
fi
