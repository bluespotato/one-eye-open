#!/bin/bash
# Installs or removes the One Eye Open helper. Needs root; the app runs it after asking for your password.
#   setup.sh install <user name>    (that user's Claude Code / Codex logs are the ones being watched)
#   setup.sh uninstall
# By hand:  sudo /bin/bash "/Applications/One Eye Open.app/Contents/Resources/setup.sh" uninstall
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin   # as root, never pick up programs from the user's PATH
umask 022

LABEL=io.github.bluespotato.one-eye-open.helper
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Everything root runs lives in one root-owned folder. Not /usr/local: Homebrew on Intel makes that user-writable,
# which would let any program replace a script that runs as root
DIR="/Library/Application Support/One Eye Open"
PLIST="/Library/LaunchDaemons/$LABEL.plist"
LOG=/var/log/one-eye-open.log
OWNER=(-o root -g wheel)
RETRY_WAIT=3
PROBE_LIMIT=5   # seconds

die() { echo "$*" >&2; exit 1; }

# As a plist, because the plain output puts values with spaces on the next line
home_of() { dscl -plist /Search -read "/Users/$1" NFSHomeDirectory 2>/dev/null | parse_home; }
parse_home() {
  local home
  home=$(plutil -extract 'dsAttrTypeStandard:NFSHomeDirectory.0' raw -o - - 2>/dev/null) || return 0
  echo "$home"
}

# args: home uid. plutil writes the values, so special characters in a path cannot break the file
write_plist() {
  local tmp="$PLIST.tmp"
  plutil -create xml1 "$tmp"
  plutil -insert Label -string "$LABEL" "$tmp"
  plutil -insert ProgramArguments -json '["/bin/bash"]' "$tmp"
  plutil -insert ProgramArguments.1 -string "$DIR/helper.sh" "$tmp"
  plutil -insert EnvironmentVariables -json '{}' "$tmp"
  plutil -insert EnvironmentVariables.OEO_HOME -string "$1" "$tmp"
  plutil -insert EnvironmentVariables.OEO_UID -string "$2" "$tmp"
  plutil -insert RunAtLoad -bool true "$tmp"
  plutil -insert KeepAlive -bool true "$tmp"
  plutil -insert ExitTimeOut -integer 60 "$tmp"    # time to put the sleep settings back when stopped
  plutil -insert StandardOutPath -string "$LOG" "$tmp"
  plutil -insert StandardErrorPath -string "$LOG" "$tmp"
  install -m 644 "${OWNER[@]}" "$tmp" "$PLIST"
  rm -f "$tmp"
}

# The helper puts the sleep settings back itself when it is stopped
stop_helper() { launchctl bootout "system/$LABEL" 2>/dev/null || true; }

start_helper() {
  local try
  for try in 1 2 3 4 5; do   # fails while the old one is still shutting down
    if launchctl bootstrap system "$PLIST" 2>/dev/null; then return 0; fi
    sleep "$RETRY_WAIT"
  done
  return 1
}

probe_works() {
  local value
  value=$(perl -e 'alarm shift; exec { $ARGV[0] } @ARGV' "$PROBE_LIMIT" "$DIR/thermal" 2>/dev/null) || return 1
  case "$value" in [0-3]) return 0 ;; *) return 1 ;; esac
}

do_install() {
  local user="$1" home uid file
  [ -n "$user" ] && [ "$user" != root ] || die "Usage: setup.sh install <user name> (not root)"
  uid=$(id -u -- "$user" 2>/dev/null) || die "No such user: $user"
  [ "$uid" != 0 ] || die "Not for the root user"
  home=$(home_of "$user"); [ -d "$home" ] || die "No home folder for $user"
  for file in helper.sh thermal; do [ -f "$SRC/$file" ] || die "Missing file: $SRC/$file"; done

  stop_helper
  install -d -m 755 "${OWNER[@]}" "$DIR"
  install -m 755 "${OWNER[@]}" "$SRC/helper.sh" "$DIR/helper.sh"
  install -m 755 "${OWNER[@]}" "$SRC/thermal" "$DIR/thermal"
  # The copies keep the "downloaded from the internet" mark, and macOS may refuse to run a program that has it
  for file in helper.sh thermal; do xattr -d com.apple.quarantine "$DIR/$file" 2>/dev/null || true; done
  # the log names project folders, so other accounts on this Mac should not be able to read it
  [ -e "$LOG" ] || install -m 640 "${OWNER[@]}" /dev/null "$LOG"
  chgrp admin "$LOG" 2>/dev/null || true
  chmod 640 "$LOG"
  write_plist "$home" "$uid"
  start_helper || die "The helper did not start, so your Mac sleeps normally. Please try again in a minute. If that doesn't help, see if it is switched off in System Settings > General > Login Items."
  echo "installed"
  # Lines after the first are shown to the user
  probe_works || echo "The temperature probe does not run on this Mac, so it can only stay awake while plugged in."
}

do_uninstall() {
  local note=""
  stop_helper
  # If a killed helper left Low Power Mode on, restore it with the helper's own function
  if [ -f "$DIR/energy-mode.orig" ] && [ -f "$DIR/helper.sh" ]; then
    OEO_LIB=1 /bin/bash -c 'source "$1"; lowpower_off' _ "$DIR/helper.sh" \
      || note="Low Power Mode may still be on. Please check System Settings > Battery."
  fi
  pmset -a disablesleep 0
  rm -f "$PLIST" "$DIR/helper.sh" "$DIR/thermal" "$DIR/energy-mode.orig" "$DIR/heartbeat" "$LOG"
  rmdir "$DIR" 2>/dev/null || true
  echo "uninstalled"
  if [ -n "$note" ]; then echo "$note"; fi
}

main() {
  case "${1:-}" in install|uninstall) ;; *) die "Usage: setup.sh install <user name> | uninstall" ;; esac
  [ "$(id -u)" = 0 ] || die "This needs administrator rights (sudo)."
  if [ "$1" = install ]; then do_install "${2:-}"; else do_uninstall; fi
}

# With OEO_LIB=1 this file only defines its functions, for the tests
if [ "${OEO_LIB:-0}" != 1 ]; then main "$@"; fi
