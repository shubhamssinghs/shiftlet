#!/bin/bash
# Shiftlet installer. Does everything; no manual steps.
#
#   curl -fsSL https://raw.githubusercontent.com/shubhamssinghs/shiftlet/main/install.sh | bash
#   bash install.sh              install, or update an older version (asks first)
#   bash install.sh -y           same, without asking
#   bash install.sh --uninstall  remove Shiftlet (asks first, and whether to keep saved logins)
#
# Reinstalling keeps your saved accounts.

set -u
REPO_RAW="https://raw.githubusercontent.com/shubhamssinghs/shiftlet/main"
BIN_DIR="$HOME/.local/bin"
BIN="$BIN_DIR/shiftlet"
PLUGIN_NAME="shiftlet.10s.sh"
DEFAULT_PLUGINS="$HOME/SwiftBarPlugins"
SB_ID="com.ameba.SwiftBar"
SB_APP="/Applications/SwiftBar.app"

YES=0; MODE=install
for a in "$@"; do
  case "$a" in -y|--yes) YES=1 ;; --uninstall|uninstall) MODE=uninstall ;; esac
done

ok()   { printf '  \033[32m✓\033[0m %s\n' "$1"; }
step() { printf '\n\033[1m%s\033[0m\n' "$1"; }
fail() { printf '\n  \033[31m✗ %s\033[0m\n' "$1"; exit 1; }
confirm() {
  [ $YES = 1 ] && return 0
  printf '\n%s [y/N] ' "$1"; read -r ans </dev/tty || ans=""
  case "$ans" in y|Y|yes|YES|Yes) return 0 ;; esac; return 1
}
ask_line() { printf '%s' "$1" >&2; read -r reply </dev/tty || reply=""; printf '%s' "$reply"; }

# Use the files next to this script, or download them (curl | bash).
SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)"
if [ ! -f "$SRC/shiftlet" ] || [ ! -f "$SRC/$PLUGIN_NAME" ]; then
  SRC="$(mktemp -d)"
  for f in shiftlet "$PLUGIN_NAME"; do
    curl -fsSL "$REPO_RAW/$f" -o "$SRC/$f" || fail "Couldn't download $f. Check your internet connection."
  done
fi

plugin_dir() {
  d="$(defaults read "$SB_ID" PluginDirectory 2>/dev/null)"; d="${d/#\~/$HOME}"
  [ -n "$d" ] && [ -d "$d" ] && echo "$d"
}
old_files() {   # this version and the earlier "Claude Accounts" version
  for f in "$BIN" "$BIN_DIR/claude-switch"; do [ -e "$f" ] && echo "$f"; done
  for d in "$DEFAULT_PLUGINS" "$(plugin_dir)"; do
    [ -n "$d" ] || continue
    for f in "$d"/shiftlet.*.sh "$d"/claude-accounts.*.sh; do [ -e "$f" ] && echo "$f"; done
  done | sort -u
}
restart_swiftbar() {
  if pgrep -xq SwiftBar; then
    osascript -e 'tell application "SwiftBar" to quit' >/dev/null 2>&1
    i=0; while pgrep -xq SwiftBar && [ $i -lt 20 ]; do sleep 0.25; i=$((i+1)); done
    pgrep -xq SwiftBar && killall SwiftBar 2>/dev/null
  fi
  open "$SB_APP" || return 1
  i=0; while ! pgrep -xq SwiftBar && [ $i -lt 20 ]; do sleep 0.25; i=$((i+1)); done
  sleep 1; open -g "swiftbar://refreshallplugins" 2>/dev/null
  return 0
}

# ---------------------------------------------------------------- uninstall
if [ $MODE = uninstall ]; then
  exec bash "$SRC/shiftlet" uninstall
fi

# ---------------------------------------------------------------- install / update
echo "Shiftlet installer"
[ "$(uname)" = "Darwin" ] || fail "Shiftlet only works on macOS."
[ -d "/Applications/Claude.app" ] || echo "  Note: the Claude desktop app isn't in /Applications. Shiftlet needs it to switch accounts."

step "1. Checking for an older version"
files="$(old_files)"
if [ -n "$files" ]; then
  echo "  Found an installed copy:"; echo "$files" | sed 's/^/    /'
  echo "  Your saved accounts will be kept."
  confirm "Replace it with the new version?" || { echo "Cancelled. Nothing was changed."; exit 0; }
  echo "$files" | while IFS= read -r f; do rm -f "$f"; done
  ok "Removed the old version"
else
  ok "No older version found"
fi

step "2. Menu bar app (SwiftBar)"
if [ -d "$SB_APP" ]; then
  ok "SwiftBar is installed"
elif command -v brew >/dev/null 2>&1; then
  echo "  Installing SwiftBar with Homebrew…"
  # reinstall also covers the case where Homebrew still lists SwiftBar but the app was deleted
  brew reinstall --cask swiftbar >/dev/null 2>&1 || brew install --cask swiftbar >/dev/null 2>&1 || fail "Homebrew couldn't install SwiftBar. Install it from https://swiftbar.app and run this again."
  [ -d "$SB_APP" ] || fail "SwiftBar didn't install. Install it from https://swiftbar.app and run this again."
  ok "Installed SwiftBar"
else
  open "https://swiftbar.app"
  fail "Shiftlet needs SwiftBar (free). I opened swiftbar.app: install it, then run this again."
fi

step "3. Installing Shiftlet"
PLUGINS="$(plugin_dir)"; [ -z "$PLUGINS" ] && PLUGINS="$DEFAULT_PLUGINS"
mkdir -p "$BIN_DIR" "$PLUGINS" || fail "Couldn't create the install folders."
cp "$SRC/shiftlet" "$BIN" && chmod 755 "$BIN" || fail "Couldn't install $BIN"
cp "$SRC/$PLUGIN_NAME" "$PLUGINS/$PLUGIN_NAME" && chmod 755 "$PLUGINS/$PLUGIN_NAME" || fail "Couldn't install the plugin"
xattr -d com.apple.quarantine "$BIN" "$PLUGINS/$PLUGIN_NAME" 2>/dev/null
ok "Script:  $BIN"
ok "Plugin:  $PLUGINS/$PLUGIN_NAME"

step "4. Connecting it to your menu bar"
defaults write "$SB_ID" PluginDirectory "$PLUGINS"
restart_swiftbar || fail "Couldn't start SwiftBar."
ok "SwiftBar is using $PLUGINS"

step "5. Checking your saved accounts"
out="$("$BIN" doctor </dev/tty 2>&1)"
if [ -n "$out" ]; then echo "$out" | sed 's/^/  /'; else ok "Everything looks fine"; fi

step "6. Which account is Claude signed in to?"
cur="$("$BIN" current)"
det="$("$BIN" detect 2>/dev/null)"
if [ -n "$det" ] && [ "$det" = "$cur" ]; then
  ok "Claude is signed in to “${cur}”"
elif [ -n "$det" ] && [ -n "$cur" ]; then
  echo "  Claude looks signed in to “${det}”, but Shiftlet last had it as “${cur}”."
  echo "  Nothing has been changed. If “${det}” is right, choose “Fix it” in the menu; your saved copy is kept."
elif [ -n "$cur" ]; then
  "$BIN" set-current "$cur" >/dev/null 2>&1
  ok "Claude is using “${cur}” (the account you used last)"
  echo "  Not right? Choose Rename in the menu."
elif [ -n "$det" ]; then
  if [ "$(ask_line "  Claude looks signed in to “${det}”. Is that right? [Y/n] ")" != "n" ]; then
    cur="$("$BIN" set-current "$det" --keep-older 2>/dev/null)"; ok "Claude is using “${cur}”"
  fi
else
  known="$("$BIN" saved 2>/dev/null)"
  if [ -n "$known" ]; then
    echo "  Couldn't tell which account Claude is using. Your saved accounts:"
    i=0
    while IFS= read -r n; do i=$((i+1)); echo "    $i) $n"; done <<EOF
$known
EOF
    count=$i; new=$((i+1)); echo "    $new) Another account (type its name)"
    while :; do
      pick="$(ask_line "  Which one is Claude signed in to now? [1-$new] ")"
      case "$pick" in ""|*[!0-9]*) echo "  Type a number from 1 to $new."; continue ;; esac
      if [ "$pick" -ge 1 ] && [ "$pick" -le "$count" ]; then name="$(echo "$known" | sed -n "${pick}p")"
      elif [ "$pick" -eq "$new" ]; then name="$(ask_line "  Name of the account (e.g. Work, Personal): ")"; [ -z "$name" ] && continue
      else echo "  Type a number from 1 to $new."; continue
      fi
      if res="$("$BIN" set-current "$name" 2>/dev/null)"; then cur="$res"; ok "Claude is using “${cur}”"; break; fi
      echo "  That didn't work. Try again."
    done
  else
    while :; do
      name="$(ask_line "  Give the account Claude is signed in to now a short name (e.g. Work, Personal): ")"
      [ -z "$name" ] && { echo "  Skipped. You can do this later from the menu (Set up)."; break; }
      if out="$("$BIN" init "$name" 2>&1)"; then cur="$("$BIN" current)"; ok "Saved it as “${cur}”"; break; fi
      echo "  ${out#shiftlet: } Try another name."
    done
  fi
fi

step "7. Checking"
first="$("$PLUGINS/$PLUGIN_NAME" 2>&1 | head -1)"
case "$first" in ""|*"isn't installed"*) fail "The plugin didn't run correctly: ${first:-no output}" ;; esac
open -g "swiftbar://refreshallplugins" 2>/dev/null; sleep 2; open -g "swiftbar://refreshallplugins" 2>/dev/null
if [ -n "$cur" ]; then ok "Your menu bar now shows “${cur}” with its badge"; else ok "Your menu bar now shows “Shiftlet”"; fi

echo
echo "All done."
if [ -n "$cur" ]; then echo "Click “${cur}” in the menu bar to switch accounts, or choose “Sign in to another account…” to add one."
else echo "Click “Shiftlet” in the menu bar and choose Set up."
fi
echo "Never use Log out inside Claude. Switch from the menu instead."
