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

die() { echo "$*" >&2; exit 1; }

home_of() { dscl /Search -read "/Users/$1" NFSHomeDirectory 2>/dev/null | sed -n 's/^NFSHomeDirectory: //p'; }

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
  # the log names project folders, so other accounts on this Mac should not be able to read it
  [ -e "$LOG" ] || install -m 640 "${OWNER[@]}" /dev/null "$LOG"
  chgrp admin "$LOG" 2>/dev/null || true
  chmod 640 "$LOG"
  write_plist "$home" "$uid"
  start_helper || die "The helper did not start. Your Mac sleeps normally; please try again in a minute."
  echo "installed"
}

do_uninstall() {
  stop_helper
  # If a killed helper left Low Power Mode on, restore it with the helper's own function
  if [ -f "$DIR/energy-mode.orig" ] && [ -f "$DIR/helper.sh" ]; then
    OEO_LIB=1 /bin/bash -c 'source "$1"; lowpower_off' _ "$DIR/helper.sh" \
      || echo "Could not restore the energy mode. Please check System Settings > Battery."
  fi
  pmset -a disablesleep 0
  rm -f "$PLIST" "$DIR/helper.sh" "$DIR/thermal" "$DIR/energy-mode.orig" "$LOG"
  rmdir "$DIR" 2>/dev/null || true
  echo "uninstalled"
}

main() {
  case "${1:-}" in install|uninstall) ;; *) die "Usage: setup.sh install <user name> | uninstall" ;; esac
  [ "$(id -u)" = 0 ] || die "This needs administrator rights (sudo)."
  if [ "$1" = install ]; then do_install "${2:-}"; else do_uninstall; fi
}

# With OEO_LIB=1 this file only defines its functions, for the tests
if [ "${OEO_LIB:-0}" != 1 ]; then main "$@"; fi
