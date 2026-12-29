#!/bin/bash
# Tests for helper/setup.sh in a temporary folder, with fake launchctl / pmset. No root needed.
# The real installation as root is tested on throwaway machines, see .github/workflows/ci.yml
set -u
cd "$(dirname "$0")/.."
OEO_LIB=1 source helper/setup.sh
set +e

pass=0; fail=0
check() { # name want got
  if [ "$2" = "$3" ]; then pass=$((pass+1)); else fail=$((fail+1)); printf 'FAIL %s\n  want: %q\n  got:  %q\n' "$1" "$2" "$3"; fi
}

T=$(mktemp -d)
mkdir -p "$T/src" "$T/LaunchDaemons" "$T/home & <x>"
cp helper/helper.sh "$T/src/"; printf '#!/bin/bash\necho 0\n' > "$T/src/thermal"
xattr -w com.apple.quarantine "0383;00000000;Safari;" "$T/src/thermal"   # as if it had been downloaded
xattr -w com.apple.quarantine "0383;00000000;Safari;" "$T/src/helper.sh"
SRC="$T/src"; DIR="$T/Application Support/One Eye Open"; PLIST="$T/LaunchDaemons/$LABEL.plist"; LOG="$T/one-eye-open.log"
OWNER=(-g "$(id -gn)"); RETRY_WAIT=0; mkdir "$T/Application Support"
boots_fail=0
launchctl() { echo "launchctl $*" >> "$T/calls"; if [ "$1" = bootstrap ] && [ "$boots_fail" -gt 0 ]; then boots_fail=$((boots_fail - 1)); return 5; fi; }
pmset() { echo "pmset $*" >> "$T/calls"; }
real_home=$(home_of "$(id -un)")
home_of() { echo "$T/home & <x>"; }
calls() { cat "$T/calls" 2>/dev/null; : > "$T/calls"; }
me=$(id -un)
get() { plutil -extract "$1" raw -o - "$PLIST"; }

check "install succeeds" installed "$(do_install "$me")"
check "install: stop the old one, then start the new one" "$(printf 'launchctl bootout system/%s\nlaunchctl bootstrap system %s' "$LABEL" "$PLIST")" "$(calls)"
check "install: the download mark is gone, or macOS may refuse to run the probe" "" "$(xattr "$DIR/thermal" "$DIR/helper.sh" | grep quarantine)"
check "install: helper copied" "" "$(cmp helper/helper.sh "$DIR/helper.sh" 2>&1)"
check "install: files are not writable by others" "755 755 755 644" "$(stat -f %Lp "$DIR" "$DIR/helper.sh" "$DIR/thermal" "$PLIST" | xargs)"
check "install: log is not readable by others" 640 "$(stat -f %Lp "$LOG")"
check "plist is valid" "$PLIST: OK" "$(plutil -lint "$PLIST")"
check "plist: runs our copy" "/bin/bash|$DIR/helper.sh" "$(get ProgramArguments.0)|$(get ProgramArguments.1)"
check "plist: home with special characters survives" "$T/home & <x>" "$(get EnvironmentVariables.OEO_HOME)"
check "plist: uid" "$(id -u)" "$(get EnvironmentVariables.OEO_UID)"
check "plist: restarts by itself, 60 s to clean up" "true true 60" "$(get KeepAlive) $(get RunAtLoad) $(get ExitTimeOut)"
check "plist: no leftovers" "$LABEL.plist" "$(ls "$T/LaunchDaemons")"

boots_fail=2
check "install: retries while the old one is still stopping" installed "$(do_install "$me")"
boots_fail=9; : > "$T/calls"
check "install: gives up with a clear message" "The helper did not start, so your Mac sleeps normally. Please try again in a minute. If that doesn't help, see if it is switched off in System Settings > General > Login Items." "$( (do_install "$me") 2>&1)"
boots_fail=0; : > "$T/calls"

check "install: refuses root" "Usage: setup.sh install <user name> (not root)" "$( (do_install root) 2>&1)"
check "install: refuses an empty user" "Usage: setup.sh install <user name> (not root)" "$( (do_install "") 2>&1)"
check "install: refuses an unknown user" "No such user: nobody-here-xyz" "$( (do_install nobody-here-xyz) 2>&1)"
check "install: a refused install touches nothing" "" "$(calls)"
mv "$T/src/thermal" "$T/src/thermal.away"
check "install: incomplete app -> stops before touching the old helper" "Missing file: $T/src/thermal|" "$( (do_install "$me") 2>&1)|$(calls)"
mv "$T/src/thermal.away" "$T/src/thermal"
printf '#!/bin/bash\nexec sleep 30\n' > "$T/src/thermal"; PROBE_LIMIT=1; : > "$T/calls"
check "install: says so if the temperature probe cannot run" "The temperature probe does not run on this Mac, so it can only stay awake while plugged in." "$( (do_install "$me") 2>&1 | tail -1)"
check "install: ... but the helper is running" 1 "$(calls | grep -c bootstrap)"
printf '#!/bin/bash\necho 0\n' > "$T/src/thermal"
check "home folder of a real user" "$HOME" "$real_home"
check "home folder with spaces" "/Volumes/My Disk/ann" "$(printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict><key>dsAttrTypeStandard:NFSHomeDirectory</key><array><string>/Volumes/My Disk/ann</string></array></dict></plist>' | parse_home)"
check "home folder of nobody" "" "$(printf 'No such key' | parse_home)"
check "without root: refuses" "This needs administrator rights (sudo)." "$( (main uninstall) 2>&1)"
check "unknown command: shows usage" "Usage: setup.sh install <user name> | uninstall" "$( (main bogus) 2>&1)"

# a helper that was killed left Low Power Mode on
echo "powermode 0" > "$DIR/energy-mode.orig"; echo "lowpower_off() { echo restored >> \"$T/calls\"; }" > "$DIR/helper.sh"; : > "$T/calls"
check "uninstall: restores the energy mode" "uninstalled|1" "$(do_uninstall)|$(calls | grep -c restored)"
do_install "$me" >/dev/null; touch "$DIR/heartbeat"; echo "powermode 0" > "$DIR/energy-mode.orig"; echo "lowpower_off() { return 1; }" > "$DIR/helper.sh"
check "uninstall: says so if that fails" "uninstalled
Low Power Mode may still be on. Please check System Settings > Battery." "$(do_uninstall)"
do_install "$me" >/dev/null; : > "$T/calls"

check "uninstall succeeds" uninstalled "$(do_uninstall)"
check "uninstall: stops the helper and allows sleep" "$(printf 'launchctl bootout system/%s\npmset -a disablesleep 0' "$LABEL")" "$(calls)"
check "uninstall: nothing left behind" "" "$(ls "$T/LaunchDaemons" "$T/Application Support" | grep -v : ; ls "$LOG" 2>/dev/null)"
check "uninstall twice is fine" uninstalled "$(do_uninstall)"

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
