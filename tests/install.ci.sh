#!/bin/bash
# Installs, uses and removes the real thing, as root. Only for throwaway machines (GitHub Actions).
set -euo pipefail
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "This changes system settings. It only runs on GitHub Actions."; exit 1; }
cd "$(dirname "$0")/.."

APP="/Applications/One Eye Open.app"
SETUP="$APP/Contents/Resources/setup.sh"
DIR="/Library/Application Support/One Eye Open"
LABEL=io.github.bluespotato.one-eye-open.helper
PLIST="/Library/LaunchDaemons/$LABEL.plist"
MINE="$HOME/.one-eye-open"

ok() { echo "ok: $1"; }
bad() { echo "FAILED: $1"; echo "--- log"; sudo tail -40 /var/log/one-eye-open.log || true; pmset -g; exit 1; }
expect() { [ "$2" = "$3" ] || bad "$1 (want: $2, got: $3)"; ok "$1"; }
sleep_blocked() { pmset -g | awk '$1 == "SleepDisabled" { v = $2 } END { print v + 0 }'; }
wait_for() { # name, wanted SleepDisabled value
  for _ in $(seq 30); do if [ "$(sleep_blocked)" = "$2" ]; then ok "$1"; return; fi; sleep 1; done
  bad "$1"
}

sw_vers; uname -m; pmset -g batt; pmset -g custom
ioreg -r -k AppleClamshellState -d 1 | grep -i clamshell || echo "(no lid on this machine)"
ls -l /usr/bin/timeout 2>/dev/null || echo "(no /usr/bin/timeout: the perl fallback is in use)"

ditto "build/One Eye Open.app" "$APP"
# a second copy of the app whose program is tests/SystemCheck.swift: the app's own code, driven from here
CHECK="/Applications/Check.app"
ditto "$APP" "$CHECK"
swiftc -module-name OneEyeOpen -parse-as-library app/Core.swift app/System.swift tests/SystemCheck.swift -o "$CHECK/Contents/MacOS/OneEyeOpen"
codesign --force --sign - "$CHECK"
app() { "$CHECK/Contents/MacOS/OneEyeOpen" "$@"; }

# as if it had been downloaded: macOS refuses to run programs with this mark until the user approves them
xattr -r -w com.apple.quarantine "0383;$(printf %x "$(date +%s)");Safari;" "$APP"
mkdir -p "$MINE"; echo "$APP" > "$MINE/app-path"   # the app does this itself when it starts, checked further down

expect "sleep is allowed before installing" 0 "$(sleep_blocked)"
expect "app: sees that the helper is missing" missing "$(app helper)"
expect "installs" installed "$(sudo /bin/bash "$SETUP" install "$USER")"
wait_for "plugged in: sleep is blocked" 1

expect "the folder, helper and probe belong to root and only root can write" "root:755 root:755 root:755" \
  "$(stat -f '%Su:%Lp' "$DIR" "$DIR/helper.sh" "$DIR/thermal" | xargs)"
expect "the log is private" "root:admin:640" "$(stat -f '%Su:%Sg:%Lp' /var/log/one-eye-open.log)"
expect "the thermal probe works" yes "$("$DIR/thermal" | grep -qE '^[0-3]$' && echo yes)"
expect "watches this user's home" "$HOME" "$(plutil -extract EnvironmentVariables.OEO_HOME raw "$PLIST")"

expect "app: sees that the helper is installed" current "$(app helper)"
expect "app: reads that sleep is blocked" 1 "$(app blocked)"
expect "app: reads that it is plugged in" true "$(app ac)"
expect "app: sees that the helper is running" true "$(app alive)"

expect "app: pauses" true "$(app pause)"
expect "only the user can read the settings folder" 700 "$(stat -f %Lp "$MINE")"
wait_for "paused: sleep is allowed" 0
expect "app: reads that sleep is allowed" 0 "$(app blocked)"
expect "app: resumes" false "$(app resume)"
wait_for "resumed: sleep is blocked" 1
expect "app: saves a setting" 50 "$(app "limit 50")"
expect "helper: understands the settings the app wrote" "50 10 1" "$(OEO_LIB=1 OEO_HOME="$HOME" /bin/bash -c 'source "$1"; load_settings; echo "$MIN_BATTERY $QUIET_MIN $BATTERY_MODE"' _ "$DIR/helper.sh")"

expect "app: login item is off at first" false "$(app login)"
expect "app: turns the login item on" true "$(app "login on")"
expect "app: turns the login item off" false "$(app "login off")"

echo "/Applications/Deleted.app" > "$MINE/app-path"
wait_for "app deleted: sleep is allowed" 0
echo "$APP" > "$MINE/app-path"
wait_for "app is back: sleep is blocked" 1

expect "installs over itself" installed "$(sudo /bin/bash "$SETUP" install "$USER")"
wait_for "works after reinstalling" 1
echo "# older version" | sudo tee -a "$DIR/helper.sh" >/dev/null
expect "app: notices an outdated helper" outdated "$(app helper)"
expect "updates it" installed "$(sudo /bin/bash "$SETUP" install "$USER")"
expect "app: the helper is current again" current "$(app helper)"
sudo pkill -9 -f "$DIR/helper.sh"; sudo pmset -a disablesleep 0
wait_for "comes back by itself after being killed" 1

# ---------- on battery ----------
# These machines have no battery. So run the installed helper by hand with a pmset that only makes up the power source.
# Everything else is real: root, the settings, the thermal probe, the time limits, the places where agents keep their logs
sudo launchctl bootout "system/$LABEL"
wait_for "stopped: sleep is allowed" 0
expect "app: sees that the helper is not running" false "$(app alive)"
FAKE="$(mktemp -d)/pmset-on-battery"
cat > "$FAKE" <<'PMSET'
#!/bin/bash
if [ "$*" = "-g batt" ]; then printf "Now drawing from 'Battery Power'\n -InternalBattery-0 (id=1)\t80%%; discharging; present: true\n"; exit; fi
case "$1" in sleepnow|displaysleepnow) exit ;; esac
exec /usr/bin/pmset "$@"
PMSET
chmod +x "$FAKE"; BLOG="$(mktemp)"
sudo env OEO_LIB=1 OEO_HOME="$HOME" OEO_UID="$(id -u)" OEO_INTERVAL=1 \
  /bin/bash -c 'source "$1"; PMSET="$2"; main' _ "$DIR/helper.sh" "$FAKE" > "$BLOG" 2>&1 &
battery_bad() { cat "$BLOG"; bad "$1"; }
for _ in $(seq 20); do grep -q "awake=" "$BLOG" && break; sleep 1; done
grep -q "awake=0" "$BLOG" || battery_bad "on battery, no agent: sleep is allowed"; ok "on battery, no agent: sleep is allowed"
grep -q "thermal=[0-3]" "$BLOG" || battery_bad "on battery: the helper can read the temperature"; ok "on battery: the helper can read the temperature"
SESSION="$HOME/.claude/projects/ci test"; mkdir -p "$SESSION"
printf '{"type":"assistant","message":{"content":"hi"},"timestamp":"%s"}\n' "$(date -u +%Y-%m-%dT%H:%M:%S.000Z)" > "$SESSION/s.jsonl"
for _ in $(seq 20); do [ "$(sleep_blocked)" = 1 ] && break; sleep 1; done
[ "$(sleep_blocked)" = 1 ] || battery_bad "on battery, Claude Code works: sleep is blocked"; ok "on battery, Claude Code works: sleep is blocked"
app "battery off" >/dev/null; wait_for "on battery, switched off in the menu: sleep is allowed" 0
app "battery on" >/dev/null; wait_for "on battery, switched on again: sleep is blocked" 1
sudo pkill -TERM -f "$FAKE"
wait_for "on battery, helper stopped: sleep is allowed" 0
cat "$BLOG"

expect "repairs a stopped helper" installed "$(sudo /bin/bash "$SETUP" install "$USER")"
wait_for "plugged in again: sleep is blocked" 1
expect "app: sees that it is running again" true "$(app alive)"

# ---------- the app itself ----------
xattr -r -d com.apple.quarantine "$APP"   # what "Open Anyway" stands for; there is nobody here to click it
rm "$MINE/app-path"
open "$APP"
for _ in $(seq 15); do [ -f "$MINE/app-path" ] && break; sleep 1; done
expect "the app starts and writes down where it is" "$APP" "$(cat "$MINE/app-path" 2>/dev/null)"
sleep 6
expect "the app keeps running" yes "$(pgrep -x OneEyeOpen >/dev/null && echo yes)"
pkill -x OneEyeOpen

expect "uninstalls" uninstalled "$(sudo /bin/bash "$SETUP" uninstall)"
expect "sleep is allowed again" 0 "$(sleep_blocked)"
expect "nothing is left behind" "" "$(ls -d "$DIR" "$PLIST" /var/log/one-eye-open.log 2>/dev/null || true)"
expect "the helper no longer runs" "" "$(pgrep -f "$DIR/helper.sh" || true)"
expect "app: removes its own files" false "$(app clean)"
echo "All good."
