#!/bin/bash
# Tests for helper/helper.sh. Uses fake pmset / ioreg / thermal programs; never touches the real system.
set -u
cd "$(dirname "$0")/.."
HOME_DIR=$(cd "$(mktemp -d)" && pwd -P)
OEO_LIB=1 OEO_HOME="$HOME_DIR" OEO_UID="oeo-test-$$" source helper/helper.sh
DEFAULT_SOURCES="$AGENT_SOURCES"

pass=0; fail=0
check() { # name want got
  if [ "$2" = "$3" ]; then pass=$((pass+1)); else fail=$((fail+1)); printf 'FAIL %s\n  want: %q\n  got:  %q\n' "$1" "$2" "$3"; fi
}

# --- power_source: real `pmset -g batt` output ---
check "AC"      AC   "$(printf "Now drawing from 'AC Power'\n -InternalBattery-0 93%%; AC attached\n" | power_source)"
check "battery" BATT "$(printf "Now drawing from 'Battery Power'\n -InternalBattery-0 80%%; discharging\n" | power_source)"
check "empty -> BATT (safe side)" BATT "$(printf '' | power_source)"
check "only the first line counts" BATT "$(printf "Now drawing from 'Battery Power'\n 'AC Power' mention\n" | power_source)"

# --- lid_state / clamshell_causes_sleep ---
check "lid closed" Yes "$(printf '  "AppleClamshellState" = Yes\n' | lid_state)"
check "lid open"   No  "$(printf '  "AppleClamshellState" = No\n' | lid_state)"
check "lid unreadable -> ?" "?" "$(printf '' | lid_state)"
check "causes Yes" Yes "$(printf '      "AppleClamshellCausesSleep" = Yes\n' | clamshell_causes_sleep)"
check "causes No (external display + power)" No "$(printf '      "AppleClamshellCausesSleep" = No\n' | clamshell_causes_sleep)"
check "causes unknown -> Yes (safe side)" Yes "$(printf '' | clamshell_causes_sleep)"

# --- plan, with an idle agent, full battery, cool, not latched ---
p1() { # prev_src src prev_lid lid [causes]
  local prev_awake="" awake
  [ -n "$1" ] && prev_awake=$(want_awake "$1" 0 100 No 0)
  awake=$(want_awake "$2" 0 100 No 0)
  plan "$1" "$2" "$3" "$4" "${5:-Yes}" "$prev_awake" "$awake" 0 0
}
check "start on AC -> flag 1"                      "flag 1" "$(p1 "" AC No No)"
check "start on battery, lid open -> only flag 0"  "flag 0" "$(p1 "" BATT No No)"
# the helper was killed while holding a closed Mac awake and then came back: it must send it to sleep
check "start on battery, lid closed -> flag 0 + sleepnow" "$(printf 'flag 0\nsleepnow')" "$(p1 "" BATT No Yes)"
check "plug in -> flag 1"                          "flag 1" "$(p1 BATT AC No No)"
check "unplug, lid open -> only flag 0"            "flag 0" "$(p1 AC BATT No No)"
check "unplug, lid closed -> flag 0 + sleepnow"    "$(printf 'flag 0\nsleepnow')" "$(p1 AC BATT Yes Yes)"
check "close lid on AC -> displayoff"              "displayoff" "$(p1 AC AC No Yes)"
check "close lid on AC with an external display -> leave the displays on" "" "$(p1 AC AC No Yes No)"
check "lid stays closed on AC -> no repeat"        "" "$(p1 AC AC Yes Yes)"
check "close lid on battery -> nothing (macOS sleeps by itself)" "" "$(p1 BATT BATT No Yes)"
check "open lid on AC -> nothing"                  "" "$(p1 AC AC Yes No)"
check "pause on AC -> flag 0"                      "flag 0" "$(p1 AC OFF No No)"
# SleepDisabled was still 1 when the lid closed, so the kernel's only check has passed
check "pause, then close the lid at once -> flag 0 + sleepnow" "$(printf 'flag 0\nsleepnow')" "$(p1 AC OFF Yes Yes Yes)"
check "pause with an external display -> only flag 0" "flag 0" "$(p1 AC OFF Yes Yes No)"
check "pause, lid open -> only flag 0"             "flag 0" "$(p1 AC OFF No No Yes)"
check "start paused, lid closed -> only flag 0"    "flag 0" "$(p1 "" OFF No Yes Yes)"
check "pause on battery, lid closed -> only flag 0" "flag 0" "$(p1 BATT OFF No Yes Yes)"
check "resume on AC -> flag 1"                     "flag 1" "$(p1 OFF AC No No)"
check "resume on battery -> only flag 0"           "flag 0" "$(p1 OFF BATT No Yes)"
check "close lid while paused -> no displayoff"    ""       "$(p1 OFF OFF No Yes)"
check "start paused -> flag 0"                     "flag 0" "$(p1 "" OFF No No)"

# --- battery_percent / thermal_value ---
check "95%" 95 "$(printf "Now drawing from 'AC Power'\n -InternalBattery-0 (id=1234567)\t95%%; AC attached; not charging present: true\n" | battery_percent)"
check "18%" 18 "$(printf "Now drawing from 'Battery Power'\n -InternalBattery-0 (id=1)\t18%%; discharging; 0:40 remaining present: true\n" | battery_percent)"
check "no battery line -> 0" 0 "$(printf "Now drawing from 'AC Power'\n" | battery_percent)"
check "thermal 2" 2 "$(thermal_value 2)"
check "thermal empty -> ?" "?" "$(thermal_value '')"
check "thermal garbage -> ?" "?" "$(thermal_value 'error: x')"
check "thermal 7 -> ?" "?" "$(thermal_value 7)"

# --- want_awake: SRC THERMAL PCT AGENT LATCH ---
check "paused -> 0"                 0 "$(want_awake OFF 0 100 Yes 0)"
check "AC nominal -> 1"             1 "$(want_awake AC 0 100 No 0)"
check "AC serious -> 1"             1 "$(want_awake AC 2 100 No 0)"
check "AC critical -> 0"            0 "$(want_awake AC 3 100 No 0)"
check "AC thermal ? -> 1"           1 "$(want_awake AC '?' 100 No 0)"
check "AC latched -> 0"             0 "$(want_awake AC 1 100 No 1)"
check "battery, agent working -> 1" 1 "$(want_awake BATT 1 50 Yes 0)"
check "battery, agent idle -> 0"    0 "$(want_awake BATT 0 50 No 0)"
check "battery 19% -> 0"            0 "$(want_awake BATT 0 19 Yes 0)"
check "battery 20% -> 1"            1 "$(want_awake BATT 0 20 Yes 0)"
check "battery serious -> 0"        0 "$(want_awake BATT 2 50 Yes 0)"
check "battery thermal ? -> 0"      0 "$(want_awake BATT '?' 50 Yes 0)"
check "battery latched -> 0"        0 "$(want_awake BATT 0 50 Yes 1)"

# --- latched: src prev_src lid thermal prev_awake ---
check "latch: battery, closed, already released -> latched" 1 "$(latched BATT BATT Yes 0 0)"
check "latch: battery, closed, awake so far -> free"        0 "$(latched BATT BATT Yes 0 1)"
check "latch: battery, open -> free"                        0 "$(latched BATT BATT No 0 0)"
check "latch: unplugged while closed -> free"               0 "$(latched BATT AC Yes 0 1)"
check "latch: plugged in -> free"                           0 "$(latched AC BATT Yes 0 0)"
check "latch: just started, battery, closed -> latched"     1 "$(latched BATT '' Yes 0 '')"
check "latch: just started, battery, open -> free"          0 "$(latched BATT '' No 0 '')"
check "latch: overheated on AC, then unplugged -> latched"  1 "$(latched BATT AC Yes 0 0)"
check "latch: overheated on AC, still serious -> latched"   1 "$(latched AC AC No 2 0)"
check "latch: overheated on AC, probe unreadable -> latched" 1 "$(latched AC AC No '?' 0)"
check "latch: overheated on AC, cooled to fair -> free"     0 "$(latched AC AC Yes 1 0)"
check "latch: AC, was fine, now serious -> free"            0 "$(latched AC AC Yes 2 1)"

# --- want_lowpower: only on battery, lid closed, awake ---
check "lowpower: battery, closed, awake -> 1"  1 "$(want_lowpower BATT Yes 1)"
check "lowpower: battery, closed, asleep -> 0" 0 "$(want_lowpower BATT Yes 0)"
check "lowpower: battery, open -> 0"           0 "$(want_lowpower BATT No 1)"
check "lowpower: AC, closed -> 0"              0 "$(want_lowpower AC Yes 1)"

# --- plan: prev_src src prev_lid lid causes prev_awake awake prev_lp lp ---
check "battery, agent goes quiet, closed -> sleep" "$(printf 'flag 0\nlowpower off\nsleepnow')" "$(plan BATT BATT Yes Yes Yes 1 0 1 0)"
check "unplug while closed, agent working -> stay awake, low power" "$(printf 'flag 1\nlowpower on')" "$(plan AC BATT Yes Yes Yes 1 1 0 1)"
check "close lid on battery, agent working -> low power + screen off" "$(printf 'lowpower on\ndisplayoff')" "$(plan BATT BATT No Yes Yes 1 1 0 1)"
check "open lid on battery -> low power off, no sleepnow" "lowpower off" "$(plan BATT BATT Yes No Yes 1 1 1 0)"
check "plug in while closed -> flag 1 + low power off" "$(printf 'flag 1\nlowpower off')" "$(plan BATT AC Yes Yes Yes 1 1 1 0)"
check "pause while awake on battery -> sleep" "$(printf 'flag 0\nlowpower off\nsleepnow')" "$(plan BATT OFF Yes Yes Yes 1 0 1 0)"
check "lid open, agent stops -> only flag 0" "flag 0" "$(plan BATT BATT No No Yes 1 0 0 0)"
check "lid open, agent starts -> only flag 1" "flag 1" "$(plan BATT BATT No No Yes 0 1 0 0)"
check "critical on AC, closed -> sleep" "$(printf 'flag 0\nsleepnow')" "$(plan AC AC Yes Yes Yes 1 0 0 0)"
check "critical on AC with external display -> only flag 0" "flag 0" "$(plan AC AC Yes Yes No 1 0 0 0)"

# --- battery_energy_mode: real `pmset -g custom` output, both names, battery section only ---
check "energy mode: powermode, battery section only" "powermode 0" "$(printf 'Battery Power:\n powermode            0\n sleep                1\nAC Power:\n powermode            2\n' | battery_energy_mode)"
check "energy mode: lowpowermode" "lowpowermode 1" "$(printf 'Battery Power:\n Sleep On Power Button 1\n lowpowermode         1\n standby              1\nAC Power:\n lowpowermode         0\n' | battery_energy_mode)"
check "energy mode: missing on battery -> ?" "?" "$(printf 'Battery Power:\n sleep 1\nAC Power:\n powermode 2\n' | battery_energy_mode)"
check "energy mode: unknown value -> ?" "?" "$(printf 'Battery Power:\n powermode 7\n' | battery_energy_mode)"

# --- setting: untrusted text in, a number in range out ---
S=$(printf 'min_battery=35\nquiet_minutes=999\nbattery_mode=$(touch /tmp/x)\njunk\nother=5\nzero=008\ndup=10\ndup=40\n')
check "setting: normal"              35 "$(setting min_battery 20 10 90 <<<"$S")"
check "setting: missing -> default"  20 "$(setting nope 20 10 90 <<<"$S")"
check "setting: out of range -> default" 10 "$(setting quiet_minutes 10 1 120 <<<"$S")"
check "setting: not a number -> default" 1 "$(setting battery_mode 1 0 1 <<<"$S")"
check "setting: leading zeros are not octal" 8 "$(setting zero 1 0 90 <<<"$S")"
check "setting: last one wins"       40 "$(setting dup 1 0 90 <<<"$S")"
check "setting: huge number -> default" 20 "$(setting min_battery 20 10 90 <<<"min_battery=99999999999999999999")"
check "setting: negative -> default" 20 "$(setting min_battery 20 10 90 <<<"min_battery=-5")"
check "setting: empty file -> default" 20 "$(setting min_battery 20 10 90 <<<"")"

# --- from here on the real tick() runs against fake programs ---
FAKE=$(mktemp -d); AG="$FAKE/agents"; mkdir "$AG" "$FAKE/user"
cat > "$FAKE/pmset" <<'SH'
#!/bin/bash
# `fail` / `ignore` hold a regular expression: matching write commands exit with an error / pretend to work
F=$(dirname "$0"); K=$(cat "$F/key")
case "$1 ${2:-}" in
  "-g batt") cat "$F/batt"; exit ;;
  "-g custom") printf 'Battery Power:\n %s            %s\nAC Power:\n %s            2\n' "$K" "$(cat "$F/pm")" "$K"; exit ;;
  "-g ") printf 'System-wide power settings:\n SleepDisabled\t\t%s\n' "$(cat "$F/sd")"; exit ;;
esac
echo "$*" >> "$F/calls"
if [ -s "$F/fail" ] && grep -qE -- "$(cat "$F/fail")" <<<"$*"; then exit 1; fi
if [ -s "$F/ignore" ] && grep -qE -- "$(cat "$F/ignore")" <<<"$*"; then exit 0; fi
case "$1 ${2:-}" in
  "-b $K") echo "$3" > "$F/pm" ;;
  "-a disablesleep") echo "$3" > "$F/sd" ;;
esac
SH
printf '#!/bin/bash\ncat "$(dirname "$0")/rootdomain"\n' > "$FAKE/ioreg"
printf '#!/bin/bash\ncat "$(dirname "$0")/therm"\n' > "$FAKE/thermal"
chmod +x "$FAKE/pmset" "$FAKE/ioreg" "$FAKE/thermal"
PMSET="$FAKE/pmset"; IOREG="$FAKE/ioreg"; THERMAL="$FAKE/thermal"; STATE_DIR="$FAKE/state"
PAUSE_FLAG="$FAKE/user/paused"; SETTINGS="$FAKE/user/settings"; APP_PATH_FILE="$FAKE/user/app-path"
ORIG="$STATE_DIR/energy-mode.orig"; OEO_HOME="$FAKE/home"; APP="$OEO_HOME/Applications/My App.app"; mkdir -p "$APP"
AGENT_SOURCES="$AG|*.jsonl;$AG/tasks|*.output;$FAKE/nope|*.jsonl"

iso() { local n="$1"; if [ "${n#+}" = "$n" ]; then n="-$n"; fi; date -u -v"${n}M" +%Y-%m-%dT%H:%M:%S.000Z; }  # N minutes ago; +N = in N minutes
say() { printf '{"type":"%s","message":{"content":"hi"},"timestamp":"%s"}\n' "$1" "$(iso "$2")"; }
power() { printf "Now drawing from '%s Power'\n -InternalBattery-0 (id=1)\t%s%%; x present: true\n" "$1" "$2" > "$FAKE/batt"; }
lid() { printf '  "AppleClamshellState" = %s\n  "AppleClamshellCausesSleep" = Yes\n' "$1" > "$FAKE/rootdomain"; }
calls() { cat "$FAKE/calls" 2>/dev/null; : > "$FAKE/calls"; }  # reading clears it, so each round shows only what is new
fresh() { # a Mac whose helper just started: battery 80%, lid open, cool, agent just said something
  prev_src=""; prev_lid=No; prev_awake=""; prev_lp=0; agent_seen=0; sleep_asked=0; last_tick=0; released=0; offset=0
  echo 0 > "$FAKE/sd"; : > "$FAKE/fail"; : > "$FAKE/ignore"; echo powermode > "$FAKE/key"
  power Battery 80; lid No; echo 0 > "$FAKE/therm"; echo 0 > "$FAKE/pm"
  rm -f "$PAUSE_FLAG" "$SETTINGS" "$ORIG"; echo "$APP" > "$APP_PATH_FILE"; say assistant 1 > "$AG/s.jsonl"; calls >/dev/null
}
run() { tick >> "$FAKE/log" 2>&1; out=$(calls); }  # must run in this shell (not in $(...)), or the state is lost

offset=0; clock() { echo $(( $(date +%s) + offset )); }; skip() { offset=$((offset + $1)); }  # fake clock
agent_path() { active_agent_file "$AGENT_SOURCES" 10 | cut -d' ' -f2-; }
quiet() { say assistant 11 > "$AG/s.jsonl"; agent_seen=0; }  # as if time has passed: the last message is 11 minutes old

# active_agent_file: goes by the time of the messages, not by when the file changed
fresh
check "agent: message 1 minute ago -> found" "$AG/s.jsonl" "$(agent_path)"
{ say assistant 30; printf '{"type":"bridge-session","sessionId":"x"}\n{"type":"cost-state","totalCostUSD":1}\n'; } > "$AG/s.jsonl"
check "agent: idle session that just got bookkeeping lines -> no" "" "$(agent_path)"
{ say assistant 30; say system 1; } > "$AG/s.jsonl"
check "agent: system notice after idling -> no" "" "$(agent_path)"
{ say user 1; for _ in $(seq 60); do echo '{"type":"artifact-autoreact-ledger"}'; done; } > "$AG/s.jsonl"
check "agent: message followed by many bookkeeping lines -> found" "$AG/s.jsonl" "$(agent_path)"
printf '{"timestamp":"%s","ordinal":3,"type":"response_item","payload":{}}\n' "$(iso 1)" > "$AG/s.jsonl"
check "agent: Codex format -> found" "$AG/s.jsonl" "$(agent_path)"
say assistant 1 > "$AG/s.jsonl"; touch -t "$(date -v-20M +%Y%m%d%H%M)" "$AG/s.jsonl"
check "agent: file untouched for 20 minutes -> no" "" "$(agent_path)"
say assistant 1 > "$AG/other.json"
check "agent: only matching file names" "" "$(agent_path)"
mkdir "$AG/tasks"; echo building > "$AG/tasks/b1.output"
check "agent: background task just wrote output -> found" "$AG/tasks/b1.output" "$(agent_path)"
touch -t "$(date -v-20M +%Y%m%d%H%M)" "$AG/tasks/b1.output"
say assistant 2 > "$AG/s.jsonl"
got=$(( $(date +%s) - $(active_agent_file "$AGENT_SOURCES" 10 | cut -d' ' -f1) ))
check "agent: reports the time of the last message (about 120 s ago)" Yes "$([ "$got" -ge 119 ] && [ "$got" -le 125 ] && echo Yes || echo "$got")"
say assistant +30 > "$AG/s.jsonl"
check "agent: time in the future (broken log) -> no" "" "$(agent_path)"
check "agent: no sources -> no" "" "$(active_agent_file "" 10)"
: > "$AG/s.jsonl"; touch -t "$(date -v+30M +%Y%m%d%H%M)" "$AG/tasks/b1.output"
check "agent: task output dated in the future (clock was wrong) -> no" "" "$(agent_path)"
rm "$AG/tasks/b1.output"
fresh; run; agent_seen=$(( $(date +%s) + 7200 )); say assistant 30 > "$AG/s.jsonl"
run; check "agent: remembered activity in the future (clock was corrected) -> forgotten" "-a disablesleep 0" "$out"
fresh; : > "$AG/s.jsonl"; mkdir -p "$FAKE/outside" "$AG/x"$'\n'"$FAKE/outside"; say assistant 1 > "$FAKE/outside/s.jsonl"
say assistant 30 > "$AG/x"$'\n'"$FAKE/outside/s.jsonl"
check "agent: a line break in a folder name cannot point elsewhere" "" "$(agent_path)"
mkdir -p "$HOME_DIR/elsewhere/p" "$HOME_DIR/.claude" "$HOME_DIR/.codex/sessions/2026"; ln -s "$HOME_DIR/elsewhere" "$HOME_DIR/.claude/projects"
check "default places: nothing there yet" "" "$(active_agent_file "$DEFAULT_SOURCES" 10)"
say assistant 1 > "$HOME_DIR/elsewhere/p/a.jsonl"
check "default places: Claude Code, even if the folder is a link" "$HOME_DIR/.claude/projects/p/a.jsonl" "$(active_agent_file "$DEFAULT_SOURCES" 10 | cut -d' ' -f2-)"
rm "$HOME_DIR/elsewhere/p/a.jsonl"; say response_item 1 > "$HOME_DIR/.codex/sessions/2026/b.jsonl"
check "default places: Codex" "$HOME_DIR/.codex/sessions/2026/b.jsonl" "$(active_agent_file "$DEFAULT_SOURCES" 10 | cut -d' ' -f2-)"
rm "$HOME_DIR/.codex/sessions/2026/b.jsonl"; TASKS="/private/tmp/claude-oeo-test-$$"; mkdir "$TASKS"; echo hi > "$TASKS/t.output"
check "default places: Claude Code background tasks" "$TASKS/t.output" "$(active_agent_file "$DEFAULT_SOURCES" 10 | cut -d' ' -f2-)"
rm "$TASKS/t.output"; rmdir "$TASKS"

# A: on battery with an agent working -> close lid -> agent goes quiet -> sleep
fresh
run; check "A open: block sleep in advance" "-a disablesleep 1" "$out"
lid Yes
run; check "A closed: low power + screen off" "$(printf -- '-b powermode 1\ndisplaysleepnow')" "$out"
run; check "A nothing changed: do nothing" "" "$out"
quiet
run; check "A quiet for 10 minutes: restore the energy mode, then sleep" "$(printf -- '-a disablesleep 0\n-b powermode 0\nsleepnow')" "$out"
say user 0 > "$AG/s.jsonl"
run; check "A new message during sleep (DarkWake): stay asleep" "" "$out"
lid No
run; check "A lid opened: block sleep again" "-a disablesleep 1" "$out"

fresh; say assistant 30 > "$AG/s.jsonl"; run; lid Yes; run
say user 0 > "$AG/s.jsonl"
run; check "B closed while idle, then a message arrives: stay asleep" "" "$out"

SLEEP3=$(printf -- '-a disablesleep 0\n-b powermode 0\nsleepnow')
fresh; run; lid Yes; run; power Battery 19
run; check "C battery drops to 19%: sleep" "$SLEEP3" "$out"
power Battery 21
run; check "C reading jumps back to 21%: stay asleep" "" "$out"
fresh; run; lid Yes; run; echo 2 > "$FAKE/therm"
run; check "D serious heat: sleep" "$SLEEP3" "$out"
fresh; run; lid Yes; run; : > "$PAUSE_FLAG"
run; check "E paused while awake on battery: sleep" "$SLEEP3" "$out"
fresh; run; lid Yes; run; power AC 50
run; check "F plugged in: stay awake, low power off" "$(printf -- '-a disablesleep 1\n-b powermode 0')" "$out"
fresh; power AC 80; lid Yes; run; power Battery 80
run; check "G unplugged while closed, agent working: stay awake, low power" "$(printf -- '-a disablesleep 1\n-b powermode 1')" "$out"
fresh; power AC 80; lid Yes; say assistant 30 > "$AG/s.jsonl"; run; power Battery 80
run; check "H unplugged while closed, agent idle: sleep at once" "$(printf -- '-a disablesleep 0\nsleepnow')" "$out"

# Settings
fresh; echo "min_battery=50" > "$SETTINGS"; power Battery 49
run; check "settings: battery limit 50, at 49% -> not awake" "-a disablesleep 0" "$out"
fresh; echo "min_battery=50" > "$SETTINGS"; power Battery 50
run; check "settings: battery limit 50, at 50% -> awake" "-a disablesleep 1" "$out"
fresh; echo "battery_mode=0" > "$SETTINGS"
run; check "settings: battery mode off -> never awake on battery" "-a disablesleep 0" "$out"
power AC 80
run; check "settings: battery mode off -> still awake on AC" "-a disablesleep 1" "$out"
fresh; say assistant 20 > "$AG/s.jsonl"; run
check "settings: 20 minutes quiet with the default 10 -> not awake" "-a disablesleep 0" "$out"
echo "quiet_minutes=30" > "$SETTINGS"
run; check "settings: changed to 30 -> takes effect without a restart" "-a disablesleep 1" "$out"
echo "quiet_minutes=5" > "$SETTINGS"
run; check "settings: shortened to 5 -> takes effect too" "-a disablesleep 0" "$out"
fresh; ln -s /dev/zero "$SETTINGS"
run; check "settings: not a regular file -> defaults" "-a disablesleep 1" "$out"
fresh; mkfifo "$SETTINGS"; t0=$SECONDS
run; check "settings: a pipe cannot hang the helper" "-a disablesleep 1" "$out"
check "settings: ... and returns quickly" Yes "$([ $((SECONDS - t0)) -le 2 ] && echo Yes || echo "$((SECONDS - t0))s")"

# Pause flag and a deleted app
fresh; power AC 80; ln -s /nonexistent/target "$PAUSE_FLAG"
run; check "pause flag that is a broken link still means paused" "-a disablesleep 0" "$out"
fresh; power AC 80
run; check "app is where it said -> works" "-a disablesleep 1" "$out"
echo "$OEO_HOME/Applications/Gone.app" > "$APP_PATH_FILE"
run; check "app was deleted -> normal Mac" "-a disablesleep 0" "$out"
check "app was deleted -> the log says so" Yes "$(tail -2 "$FAKE/log" | grep -q 'awake=0 (app removed)' && echo Yes)"
fresh; power AC 80; rm "$APP_PATH_FILE"
run; check "app and its files were deleted -> normal Mac" "-a disablesleep 0" "$out"
for odd in garbage /etc/hosts "$OEO_HOME/Applications/../Applications/My App.app"; do
  fresh; power AC 80; echo "$odd" > "$APP_PATH_FILE"
  run; check "app path outside the Applications folders ($odd) -> normal Mac" "-a disablesleep 0" "$out"
done
fresh; power AC 80; run; eval "$(declare -f bounded | sed '1s/bounded/real_bounded/')"
bounded() { if [ "$1" = /bin/test ]; then return 124; else real_bounded "$@"; fi; }
run; check "checking for the app timed out -> not the same as deleted" "" "$out"
eval "$(declare -f real_bounded | sed '1s/real_bounded/bounded/')"

# The lid closes in the instant between reading it and allowing sleep. The kernel still saw "blocked" and stays awake,
# and nothing changes afterwards. Without a check the Mac would stay on in the bag with no protection at all
fresh; quiet; power AC 80; run; power Battery 80; run; lid Yes; skip 5; run
check "race: unplug, then close the lid at once -> give macOS a moment" "" "$out"
for _ in 1 2 3 4 5; do skip 5; run; done; skip 6; run
check "race: still running 30 s later -> put it to sleep" "sleepnow" "$out"
fresh; power AC 80; run; : > "$PAUSE_FLAG"; run; lid Yes; skip 5; run; skip 16; run; skip 16; run
check "race: pause, then close the lid at once -> put it to sleep" "sleepnow" "$out"
fresh; power AC 80; : > "$PAUSE_FLAG"; run; skip 25; run; skip 25; run; lid Yes; skip 5; run; skip 16; run; skip 16; run
check "race: paused long ago -> hands off, another tool may want it awake" "" "$out"
fresh; quiet; run; lid Yes; skip 900; run; skip 16; run; skip 16; run
check "race: it slept normally, now a long DarkWake -> leave it alone" "" "$out"

fresh; quiet; run; lid Yes; skip 3; run; skip 900; run; skip 16; run; skip 16; run
check "race: seen closing, then it slept normally, now a long DarkWake -> leave it alone" "" "$out"
fresh; quiet; run; lid Yes; skip 5; run; skip 5; lid No; run; skip 16; run; skip 16; run
check "race: lid closed and opened again -> stays on" "" "$out"
fresh; quiet; run; lid Yes; skip 5; run; skip 5; power AC 80; run; skip 16; run; skip 16; run
check "race: plugged in again before it slept -> stays on" "" "$out"

# Somebody else changed the setting behind our back
fresh; power AC 80; run; echo 0 > "$FAKE/sd"
run; check "changed by another program on AC -> block sleep again" "-a disablesleep 1" "$out"
fresh; quiet; run; echo 1 > "$FAKE/sd"
run; check "blocked by another program on battery -> allow sleep" "-a disablesleep 0" "$out"
fresh; quiet; run; lid Yes; run; echo 1 > "$FAKE/sd"
run; check "blocked by another program, lid closed on battery -> allow and sleep" "$(printf -- '-a disablesleep 0\nsleepnow')" "$out"
fresh; power AC 80; : > "$PAUSE_FLAG"; run; echo 1 > "$FAKE/sd"
run; check "blocked by another program while paused -> not our business" "" "$out"

# Commands that fail must be retried, or the Mac stays awake in a bag
fresh; run; lid Yes; run; quiet; echo 'disablesleep 0' > "$FAKE/fail"; run
check "retry: flag 0 fails -> SleepDisabled is still 1" 1 "$(cat "$FAKE/sd")"
: > "$FAKE/fail"
run; check "retry: flag 0 failed -> do it all again" "$(printf -- '-a disablesleep 0\nsleepnow')" "$out"
run; check "retry: no repeat after success" "" "$out"
fresh; run; lid Yes; run; quiet; echo 'disablesleep 0' > "$FAKE/ignore"; run; : > "$FAKE/ignore"
run; check "retry: flag 0 silently had no effect -> again" "$(printf -- '-a disablesleep 0\nsleepnow')" "$out"
fresh; run; lid Yes; run; quiet; run
skip 16; run; check "retry: awake 16 s after sleepnow -> wait" "" "$out"
skip 16; run; check "retry: awake 32 s after sleepnow -> ask again" "sleepnow" "$out"
fresh; run; lid Yes; run; quiet; run
skip 900; run; check "retry: 15 minute gap = it did sleep, leave DarkWake alone" "" "$out"
skip 16; run; skip 16; run; check "retry: a long DarkWake is left alone too" "" "$out"
fresh; run; lid Yes; run; quiet; run; lid No; run; skip 16; run; skip 16
run; check "retry: never ask for sleep with the lid open" "" "$out"
fresh; run; lid Yes; run; lid No; echo 'powermode 0' > "$FAKE/fail"; run; : > "$FAKE/fail"
run; check "retry: restoring the energy mode failed -> again" "-b powermode 0" "$out"
fresh; run; lid Yes; run; lid No; echo 'powermode 0' > "$FAKE/ignore"; run; : > "$FAKE/ignore"
run; check "retry: restoring the energy mode had no effect -> again" "-b powermode 0" "$out"
fresh; quiet; run; power AC 80; echo 2 > "$FAKE/therm"; echo 'disablesleep 1' > "$FAKE/fail"; run; : > "$FAKE/fail"
run; check "retry: flag 1 failed on AC while warm -> still blocks next round" "-a disablesleep 1" "$out"

# One huge line (a screenshot) pushes the last message out of the part that is read
big_line() { say assistant "$1"; printf '{"type":"api-request-blob","x":"'; head -c "$2" /dev/zero | tr '\0' x; printf '"}\n'; }
fresh; big_line 1 1200000 > "$AG/s.jsonl"
check "big line: no message in the last 1 MB -> read further back" "$AG/s.jsonl" "$(agent_path)"
big_line 30 1200000 > "$AG/s.jsonl"
check "big line: the message further back is 30 minutes old -> no" "" "$(agent_path)"
fresh; run; lid Yes; run; big_line 1 13000000 > "$AG/s.jsonl"
check "big line: too big even for that" "" "$(agent_path)"
run; check "big line: but it was seen working within 10 minutes -> stay awake" "" "$out"

# Lid state unreadable
fresh; run; lid Yes; run; quiet; run; say user 0 > "$AG/s.jsonl"; : > "$FAKE/rootdomain"
run; check "lid unreadable after release -> not mistaken for an open lid" "" "$out"
fresh; run; lid Yes; run; : > "$FAKE/rootdomain"
run; check "lid unreadable on battery -> release" "$SLEEP3" "$out"
fresh; power AC 80; lid Yes; run; : > "$FAKE/rootdomain"
run; check "lid unreadable on AC -> stay awake" "" "$out"

# Restarts and power changes must not get around the latch
fresh; lid Yes; echo 1 > "$FAKE/sd"; echo 1 > "$FAKE/pm"; mkdir -p "$STATE_DIR"; echo "powermode 0" > "$ORIG"; startup >/dev/null; calls >/dev/null
run; check "helper killed while awake on battery, then restarted -> sleep" "$(printf -- '-a disablesleep 0\nsleepnow')" "$out"
fresh; power AC 80; lid Yes; run; echo 3 > "$FAKE/therm"; run; echo 0 > "$FAKE/therm"; power Battery 80
run; check "overheated on AC, asleep, then unplugged -> stay asleep" "-a disablesleep 0" "$out"

# A hung program must not freeze the protections
printf '#!/bin/bash\nexec sleep 30\n' > "$FAKE/hang"; chmod +x "$FAKE/hang"; HELPER_TIMEOUT=1
fresh; quiet; power AC 80; lid Yes; run; THERMAL="$FAKE/hang"; power Battery 80; t0=$SECONDS
run; check "thermal probe hangs while unplugging -> still sleeps" "$(printf -- '-a disablesleep 0\nsleepnow')" "$out"
check "the hung program is stopped within seconds" Yes "$([ $((SECONDS - t0)) -le 5 ] && echo Yes || echo "$((SECONDS - t0))s")"
THERMAL="$FAKE/thermal"

# The real main loop, stopped with TERM (what launchctl bootout does)
fresh; lid Yes; power AC 80; mkdir -p "$STATE_DIR"; echo "powermode 0" > "$ORIG"; echo 1 > "$FAKE/pm"
INTERVAL=1; main >> "$FAKE/log" 2>&1 & pid=$!
for _ in $(seq 50); do [ "$(cat "$FAKE/sd")" = 1 ] && break; sleep 0.1; done
check "main: first restores the energy mode, then blocks sleep" "$(printf -- '-b powermode 0\n-a disablesleep 1')" "$(calls | head -2)"
kill -TERM "$pid"; wait "$pid"
check "main: allows sleep when stopped" "-a disablesleep 0" "$(calls | tail -1)"

# Thermal probe missing
fresh; THERMAL=/nonexistent; power AC 80
run; check "no thermal probe on AC -> stay awake" "-a disablesleep 1" "$out"
fresh
run; check "no thermal probe on battery -> never awake" "-a disablesleep 0" "$out"
THERMAL="$FAKE/thermal"

# Saving and restoring the energy mode
fresh; echo 2 > "$FAKE/pm"; lowpower_on; lowpower_off
check "energy mode: 2 is restored to 2" "$(printf -- '-b powermode 1\n-b powermode 2')" "$(calls)"
fresh; echo lowpowermode > "$FAKE/key"; lowpower_on; lowpower_off
check "energy mode: Macs that call it lowpowermode" "$(printf -- '-b lowpowermode 1\n-b lowpowermode 0')" "$(calls)"
fresh; echo lowpowermode > "$FAKE/key"; echo 1 > "$FAKE/pm"; lowpower_on; calls >/dev/null; lowpower_off
check "energy mode: was already low -> stays low" "" "$(calls)"
fresh; lowpower_on; echo 2 > "$FAKE/pm"; calls >/dev/null; lowpower_off
check "energy mode: changed by the user meanwhile -> left alone" "" "$(calls)"
check "energy mode: record is gone after restoring" No "$([ -e "$ORIG" ] && echo Yes || echo No)"
fresh; echo 'powermode 0' > "$FAKE/fail"; lowpower_on; lowpower_off
check "energy mode: restore failed -> record is kept" "powermode 0" "$(cat "$ORIG")"
fresh; mkdir -p "$STATE_DIR"; echo "powermode 2" > "$ORIG"; echo 1 > "$FAKE/pm"; lowpower_on
check "energy mode: an existing record is not overwritten" "powermode 2" "$(cat "$ORIG")"
fresh; good_dir="$STATE_DIR"; STATE_DIR=/dev/null/nope; lowpower_on 2>/dev/null; STATE_DIR="$good_dir"
check "energy mode: original cannot be saved -> not turned on" "" "$(calls)"
fresh; echo "?" > "$FAKE/pm"; lowpower_on
check "energy mode: original unreadable -> not turned on" "" "$(calls)"
fresh; mkdir -p "$STATE_DIR"; echo "powermode 0" > "$ORIG"; echo 1 > "$FAKE/pm"
startup >/dev/null
check "energy mode: left over from last time -> restored at start" "-b powermode 0" "$(calls)"
fresh; mkdir -p "$STATE_DIR"; echo "powermode 0" > "$ORIG"; echo 1 > "$FAKE/pm"; echo 'powermode 0' > "$FAKE/fail"; startup >/dev/null; : > "$FAKE/fail"; calls >/dev/null
run; check "energy mode: restoring at start failed -> the next round tries again" "$(printf -- '-a disablesleep 1\n-b powermode 0')" "$out"
fresh; mkdir -p "$STATE_DIR"; : > "$ORIG"; echo 1 > "$FAKE/pm"
startup >/dev/null
check "energy mode: empty record (power loss) -> default 0" "-b powermode 0" "$(calls)"
fresh; lowpower_on; calls >/dev/null; shutdown_cleanup >/dev/null
check "stopping: restores the energy mode and allows sleep" "$(printf -- '-b powermode 0\n-a disablesleep 0')" "$(calls)"

# The log says why
check "reason: agent quiet"   "agent quiet"  "$(awake_reason BATT 0 80 No 0)"
check "reason: battery"       "battery 18%"  "$(awake_reason BATT 0 18 Yes 0)"
check "reason: heat"          "thermal 2"    "$(awake_reason BATT 2 80 Yes 0)"
check "reason: heat on AC"    "thermal 3"    "$(awake_reason AC 3 80 No 0)"
check "reason: paused"        "paused"       "$(awake_reason OFF 0 80 Yes 0)"
check "reason: on AC"         "on AC"        "$(awake_reason AC 0 80 No 0)"
check "reason: agent active"  "agent active" "$(awake_reason BATT 0 80 Yes 0)"
check "reason: lid unreadable" "lid unreadable" "$(awake_reason BATT 0 80 Yes 0 '?')"
BATTERY_MODE=0
check "reason: battery mode off" "battery mode off" "$(awake_reason BATT 0 80 Yes 0)"
BATTERY_MODE=1

# Most macOS versions have no /usr/bin/timeout. The real probe lives in a folder with spaces in its name
mkdir -p "$FAKE/One Eye Open"; printf '#!/bin/bash\necho "2$*"\n' > "$FAKE/One Eye Open/thermal"; chmod +x "$FAKE/One Eye Open/thermal"
for tool in /usr/bin/timeout /no/such/timeout; do
  TIMEOUT="$tool"
  check "time limit ($tool): runs a program whose path has spaces" 2 "$(bounded "$FAKE/One Eye Open/thermal")"
  check "time limit ($tool): passes arguments on unchanged" "2a b" "$(bounded "$FAKE/One Eye Open/thermal" "a b")"
  check "time limit ($tool): stops a hung command" Yes "$(HELPER_TIMEOUT=1; t0=$SECONDS; bounded sleep 20 2>/dev/null; [ $((SECONDS - t0)) -le 3 ] && echo Yes)"
  check "time limit ($tool): a missing program is an error" 1 "$(bounded "$FAKE/no such program" >/dev/null 2>&1; [ $? != 0 ] && echo 1)"
done
TIMEOUT=/usr/bin/timeout

# A Mac without Low Power Mode must not fill the log
fresh; run; echo nothing > "$FAKE/key"; lid Yes; n0=$(grep -c "lowpower on FAILED" "$FAKE/log"); run; run; run
check "same failure again and again -> one line in the log" 1 "$(( $(grep -c "lowpower on FAILED" "$FAKE/log") - n0 ))"
check "... and it still stays awake" 1 "$(cat "$FAKE/sd")"

# Heartbeat: how the app can tell that the helper is really running
BEAT="$STATE_DIR/heartbeat"
beat() { [ -e "$BEAT" ] && echo Yes; }
fresh; rm -f "$BEAT"; last_beat=0; run; check "heartbeat: written after a round" Yes "$(beat)"
rm -f "$BEAT"; skip 5; run; check "heartbeat: not every round" "" "$(beat)"
skip 30; run; check "heartbeat: every 30 s" Yes "$(beat)"
rm -f "$BEAT"; last_beat=$(( $(date +%s) + 90000 )); run; check "heartbeat: goes on after the clock was set back" Yes "$(beat)"
shutdown_cleanup >/dev/null; check "heartbeat: gone when the helper stops" "" "$(beat)"

# One empty reading is not a power cut
fresh; power AC 80; run; cp "$FAKE/pmset" "$FAKE/pmset.good"
sed -i '' 's|"-g batt") |"-g batt") if [ ! -e "$F/hiccup" ]; then touch "$F/hiccup"; exit; fi; |' "$FAKE/pmset"
run; check "one empty battery reading -> read again, stay awake" "" "$out"
check "... and the hiccup really happened" Yes "$([ -e "$FAKE/hiccup" ] && echo Yes)"
mv "$FAKE/pmset.good" "$FAKE/pmset"
# bash 3.2 writes here-strings to a temporary file, so with a full disk every reading would come back empty
check "no here-strings in the helper" 0 "$(grep -c '<<<' helper/helper.sh)"

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
