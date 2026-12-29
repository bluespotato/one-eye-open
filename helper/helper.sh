#!/bin/bash
# One Eye Open helper: decides whether a MacBook may sleep when its lid is closed.
#
# Runs as a root LaunchDaemon. Every INTERVAL seconds it looks at the Mac and works out one answer:
#   - plugged in:  never sleep (so you can still reach the Mac remotely), unless it is critically hot
#   - on battery:  stay awake only while a coding agent is working AND the battery is above the limit AND
#                  the Mac is not hot. With the lid closed the screen is off and Low Power Mode is on.
#                  Once the agent goes quiet it sleeps, and it does not wake itself again until you open
#                  the lid or plug it in
#   - paused:      behave like any other Mac
# On battery, anything unreadable or unexpected means "allow sleep": a Mac must never cook in a bag.
#
# It makes no network requests. The only things it changes are `pmset disablesleep` and Low Power Mode, and
# it puts both back when it stops.
# This file is copied to a root-owned folder at install time; editing your copy changes nothing until reinstalled.

set -u
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
INTERVAL="${OEO_INTERVAL:-5}"
OEO_HOME="${OEO_HOME:-}"            # home folder and uid of the person who installed this, set in the LaunchDaemon plist
OEO_UID="${OEO_UID:-}"
SYSTEM_DIR="/Library/Application Support/One Eye Open"   # root-owned
STATE_DIR="$SYSTEM_DIR"             # remembers the original Low Power Mode setting across crashes and restarts

BATT_HOT=2          # on battery: allow sleep at "serious"
AC_HOT=3            # plugged in: allow sleep at "critical"
AC_COOL=1           # plugged in, after overheating: block sleep again once back to "fair"
HELPER_TIMEOUT=3    # seconds any outside command may take: one hung command must not freeze the heat and battery checks
SLEEP_RETRY=30      # still awake this many seconds after asking for sleep: ask again
PMSET=pmset; IOREG=ioreg; TIMEOUT=/usr/bin/timeout; THERMAL="$SYSTEM_DIR/thermal"   # replaced by fakes in the tests

# Files the user (or the app, which runs as the user) can write. Treated as untrusted input:
# only checked for existence, or parsed for known keys with numbers in a fixed range. Never executed.
USER_DIR="$OEO_HOME/.one-eye-open"
PAUSE_FLAG="$USER_DIR/paused"
SETTINGS="$USER_DIR/settings"
APP_PATH_FILE="$USER_DIR/app-path"   # where the app is; the app writes this down itself

# Where agents keep their logs: "folder|file name;folder|file name"
# *.jsonl = conversation logs, judged by the time of the last message
# others  = output of background tasks, judged by when the file was last written
AGENT_SOURCES=""
if [ -n "$OEO_HOME" ]; then
  AGENT_SOURCES="$OEO_HOME/.claude/projects|*.jsonl;/private/tmp/claude-$OEO_UID|*.output;$OEO_HOME/.codex/sessions|*.jsonl"
fi

# ---------- settings ----------

# stdin = settings file. Prints the number for a key, or the default if it is missing, not a number or out of range
# args: key default min max
setting() {
  local value
  value=$(awk -F= -v k="$1" '$1 == k { v = $2 } END { print v }')
  case "$value" in ''|*[!0-9]*|????*) echo "$2"; return ;; esac
  value=$((10#$value))
  if [ "$value" -ge "$3" ] && [ "$value" -le "$4" ]; then echo "$value"; else echo "$2"; fi
}

BATTERY_MODE=1; MIN_BATTERY=20; QUIET_MIN=10
load_settings() {
  local text=""
  if [ -f "$SETTINGS" ]; then text=$(bounded head -c 4096 "$SETTINGS" 2>/dev/null | tr -d '\0'); fi
  BATTERY_MODE=$(printf '%s\n' "$text" | setting battery_mode 1 0 1)     # 0 = never stay awake on battery
  MIN_BATTERY=$(printf '%s\n' "$text" | setting min_battery 20 10 90)    # percent
  QUIET_MIN=$(printf '%s\n' "$text" | setting quiet_minutes 10 1 120)    # minutes without activity before an agent counts as finished
}

# ---------- reading the Mac ----------

# stdin = `pmset -g batt` -> AC / BATT. Anything unrecognised is BATT (the side that allows sleep)
power_source() {
  if head -1 | grep -q "'AC Power'"; then echo AC; else echo BATT; fi
}

# stdin = `pmset -g batt` -> charge as a whole number. Unreadable = 0 (the side that allows sleep)
battery_percent() {
  local pct
  pct=$(sed -nE 's/.*InternalBattery.*[^0-9]([0-9]{1,3})%.*/\1/p' | head -1)
  echo "${pct:-0}"
}

# stdin = `ioreg -r -k AppleClamshellState -d 1` -> Yes (closed) / No / ? unreadable
lid_state() {
  local out; out=$(cat)
  case "$out" in
    *'"AppleClamshellState" = Yes'*) echo Yes ;;
    *'"AppleClamshellState" = No'*) echo No ;;
    *) echo "?" ;;
  esac
}

# stdin = same ioreg output -> Yes (closing the lid sleeps) / No (external display + power: real clamshell mode)
# Unrecognised = Yes (the side that allows sleep)
clamshell_causes_sleep() {
  if grep -q '"AppleClamshellCausesSleep" = No'; then echo No; else echo Yes; fi
}

# arg: raw output of the thermal probe -> 0 to 3, or ? unreadable
thermal_value() {
  case "$1" in [0-3]) echo "$1" ;; *) echo "?" ;; esac
}

# stdin = `pmset -g` -> 1 / 0 / ? unreadable (output without that line means 0)
sleep_disabled() {
  awk 'NF { any = 1 } $1 == "SleepDisabled" { v = $2 } END { if (v != "") print v; else print any ? 0 : "?" }'
}

# stdin = `pmset -g custom` -> the energy mode used on battery as "key value", or ? if this Mac has none.
# Some Macs call it `powermode` (0 automatic / 1 low / 2 high), others `lowpowermode` (0 / 1)
battery_energy_mode() {
  awk '/^Battery Power:/ { b = 1; next } /^[^ ]/ { b = 0 }
       b && ($1 == "powermode" || $1 == "lowpowermode") && $2 ~ /^[0-2]$/ { print $1, $2; found = 1; exit }
       END { if (!found) print "?" }'
}

# Has the user paused us, or deleted the app? Then the Mac should behave normally.
# If the app is gone, nobody is left to turn this helper off. Only the two Applications folders are looked at
is_off() {
  local app="" status
  if [ -e "$PAUSE_FLAG" ] || [ -L "$PAUSE_FLAG" ]; then echo paused; return; fi
  if [ -f "$APP_PATH_FILE" ]; then app=$(bounded head -c 1024 "$APP_PATH_FILE" 2>/dev/null | head -1); fi
  case "$app" in
    *..*) ;;
    /Applications/*|"$OEO_HOME"/Applications/*)
      bounded /bin/test -e "$app"; status=$?
      [ "$status" = 1 ] || return   # 1 = not there. Anything else (0 = there, or the check itself failed): carry on
      ;;
  esac
  echo "app removed"
}

# ---------- decisions (pure functions, no side effects) ----------

# Should sleep be blocked right now?
# args: src thermal pct agent latch
# The battery row applies with the lid open too: the kernel looks at SleepDisabled only at the moment the lid
# closes, so it has to be set beforehand
want_awake() {
  local src="$1" thermal="$2" pct="$3" agent="$4" latch="$5"
  if [ "$latch" = 1 ]; then echo 0; return; fi
  case "$src" in
    AC)   # unreadable temperature = cool: a broken probe must not cut off remote access
      [ "$thermal" = "?" ] && thermal=0
      if [ "$thermal" -lt "$AC_HOT" ]; then echo 1; else echo 0; fi ;;
    BATT) # unreadable temperature = hot: in a bag, better asleep
      [ "$thermal" = "?" ] && thermal=3
      if [ "$agent" = Yes ] && [ "$pct" -ge "$MIN_BATTERY" ] && [ "$thermal" -lt "$BATT_HOT" ]; then echo 1; else echo 0; fi ;;
    *) echo 0 ;;
  esac
}

# Latch: is going from "may sleep" back to "blocked" forbidden right now?
# args: src prev_src lid thermal prev_awake
# On battery with the lid closed only awake -> asleep is allowed. macOS wakes briefly now and then during sleep
# (DarkWake); without this rule one new message arriving then would bring the Mac back to life inside a bag.
# Only "was awake a moment ago" may stay awake. A restarted helper (prev_awake empty) and unplugging after an
# overheat do not get around it
latched() {
  local src="$1" prev_src="$2" lid="$3" thermal="$4" prev_awake="$5"
  case "$src" in
    BATT) if [ "$lid" = Yes ] && [ "$prev_awake" != 1 ]; then echo 1; else echo 0; fi ;;
    AC)   # plugged in, sleep is only ever allowed because of heat; wait until it has cooled to "fair"
      if [ "$prev_src" != AC ] || [ "$prev_awake" != 0 ]; then echo 0
      elif [ "$thermal" != "?" ] && [ "$thermal" -le "$AC_COOL" ]; then echo 0
      else echo 1; fi ;;
    *) echo 0 ;;
  esac
}

# Should we be holding Low Power Mode on? args: src lid awake
want_lowpower() {
  if [ "$1" = BATT ] && [ "$2" = Yes ] && [ "$3" = 1 ]; then echo 1; else echo 0; fi
}

# Compares the previous round with this one and prints the actions to take, one per line, in a fixed order
# args: prev_src src prev_lid lid causes prev_awake awake prev_lp lp actual
# (prev_src and prev_awake are empty after a start; actual = SleepDisabled as it is right now: 1, 0 or ? unreadable)
# actions: flag 1|0 / lowpower on|off / displayoff / sleepnow
plan() {
  local prev_src="$1" src="$2" prev_lid="$3" lid="$4" causes="$5"
  local prev_awake="$6" awake="$7" prev_lp="$8" lp="$9" actual="${10:-?}" foreign=0
  # Another program changed the setting: put it right. Not while paused, so other tools can be used then
  if [ "$src" != OFF ] && [ "$actual" != "?" ] && [ "$actual" != "$awake" ]; then foreign=1; fi
  if [ "$awake" != "$prev_awake" ] || [ "$src" != "$prev_src" ] || [ "$foreign" = 1 ]; then echo "flag $awake"; fi
  if [ "$lp" != "$prev_lp" ]; then
    if [ "$lp" = 1 ]; then echo "lowpower on"; else echo "lowpower off"; fi
  fi
  # causes=No means an external display is in use with the lid closed: turning displays off would blank that one too
  if [ "$prev_lid" = No ] && [ "$lid" = Yes ] && [ "$awake" = 1 ] && [ "$causes" = Yes ]; then echo "displayoff"; fi
  # The lid is already closed and we just stopped blocking sleep. The kernel checked SleepDisabled when the lid
  # closed and will not check again, so ask for sleep ourselves. With an external display (causes=No) the Mac is
  # meant to stay on. After a start on battery (prev_awake empty) ask too: the last helper may have been killed
  # while it was holding the Mac awake
  if [ "$awake" = 0 ] && [ "$lid" = Yes ] && [ "$causes" = Yes ]; then
    if [ "$prev_awake" = 1 ] || [ "$foreign" = 1 ] || { [ -z "$prev_awake" ] && [ "$src" = BATT ]; }; then echo "sleepnow"; fi
  fi
}

# The reason, for the log. args: same as want_awake, then the raw lid reading and why we are off
awake_reason() {
  local src="$1" thermal="$2" pct="$3" agent="$4" latch="$5" lid_raw="${6:-}" off="${7:-paused}"
  if [ "$src" = OFF ]; then echo "$off"
  elif [ "$src" = BATT ] && [ "$lid_raw" = "?" ]; then echo "lid unreadable"
  elif [ "$latch" = 1 ]; then echo "latched, thermal $thermal"
  elif [ "$src" = AC ]; then
    if [ "$(want_awake "$1" "$2" "$3" "$4" "$5")" = 1 ]; then echo "on AC"; else echo "thermal $thermal"; fi
  elif [ "$BATTERY_MODE" = 0 ]; then echo "battery mode off"
  elif [ "$agent" != Yes ]; then echo "agent quiet"
  elif [ "$pct" -lt "$MIN_BATTERY" ]; then echo "battery $pct%"
  elif [ "$(want_awake "$1" "$2" "$3" "$4" "$5")" = 0 ]; then echo "thermal $thermal"
  else echo "agent active"
  fi
}

# ---------- running things ----------

# Run a command with a time limit. macOS versions without `timeout` use perl's alarm
bounded() {
  if [ -x "$TIMEOUT" ]; then "$TIMEOUT" -k 1 "$HELPER_TIMEOUT" "$@"
  elif [ -x /usr/bin/perl ]; then /usr/bin/perl -e 'alarm shift; exec { $ARGV[0] } @ARGV or exit 127' "$HELPER_TIMEOUT" "$@"
  else "$@"; fi
}
pm() { bounded "$PMSET" "$@"; }
# An occasional empty read is retried once, so a hiccup does not put the Mac to sleep
read_twice() {
  local out; out=$("$@" 2>/dev/null)
  if [ -z "$out" ]; then out=$("$@" 2>/dev/null); fi
  printf '%s\n' "$out"
}
clock() { date +%s; }   # replaced by a fake clock in the tests

# Time of the newest message between LO and HI at the end of a conversation log; prints nothing if there is none
# args: file lo hi (UTC, ISO format)
# The file's own modification time is not enough: Claude Code appends bookkeeping lines to sessions that have been
# idle for days, which would keep a Mac awake in a bag. assistant/user are Claude Code, the other two are Codex.
# Reads 1 MB first; only if that holds no message at all (one screenshot can be a single line that big) reads 12 MB
newest_talk() {
  local bytes found
  for bytes in 1000000 12000000; do
    found=$(bounded tail -c "$bytes" "$1" 2>/dev/null \
      | LC_ALL=C grep -aE '"type":"(assistant|user|response_item|event_msg)"' \
      | LC_ALL=C grep -aoE '"timestamp":"[^"]+"' \
      | awk -F'"' -v lo="$2" -v hi="$3" '$4 > lo && $4 <= hi && $4 > max { max = $4 } END { if (NR) print (max ? max : "old") }')
    if [ -n "$found" ]; then break; fi
  done
  if [ "$found" != old ]; then echo "$found"; fi
}

# args: sources minutes -> the first log with recent activity as "epoch-seconds path"; prints nothing if there is none
# find -H: the folder itself may be a link (people keep these folders elsewhere). -print0: names may contain line breaks
active_agent_file() {
  local dir glob file lo hi talk seen latest
  lo=$(date -u -v-"$2"M +%Y-%m-%dT%H:%M:%S); hi=$(date -u -v+1M +%Y-%m-%dT%H:%M:%S)
  latest=$(( $(date +%s) + 60 ))   # times in the future come from a clock that was wrong
  while IFS='|' read -r dir glob; do
    [ -n "$glob" ] && [ -d "$dir" ] || continue
    while IFS= read -r -d '' file; do
      case "$glob" in
        *.jsonl) talk=$(newest_talk "$file" "$lo" "$hi"); [ -n "$talk" ] || continue
                 seen=$(date -j -u -f %Y-%m-%dT%H:%M:%S "${talk:0:19}" +%s) || continue ;;
        *) seen=$(stat -f %m "$file") || continue
           [ "$seen" -le "$latest" ] || continue ;;
      esac
      echo "$seen $file"
      return
    done < <(bounded find -H "$dir" -type f -name "$glob" -mmin "-$2" -print0 2>/dev/null)
  done < <(printf '%s\n' "$1" | tr ';' '\n')
}

# The original mode goes to disk before Low Power Mode is turned on: a restart does not undo this setting,
# so it must be recoverable after a crash or an empty battery
lowpower_on() {
  local orig="$STATE_DIR/energy-mode.orig" now
  now=$(pm -g custom | battery_energy_mode)
  [ "$now" = "?" ] && return 1        # original unknown: do not touch it, we could not restore it
  if [ ! -e "$orig" ]; then
    mkdir -p "$STATE_DIR" && echo "$now" > "$orig.tmp" && mv "$orig.tmp" "$orig" || return 1
  fi
  pm -b "${now% *}" 1
}

# Restore the original. If the mode is no longer the 1 we set, the user changed it: leave theirs alone.
# If it did not work (returns 1) the record stays, and the next round tries again
lowpower_off() {
  local orig="$STATE_DIR/energy-mode.orig" was now
  [ -e "$orig" ] || return 0
  was=$(cat "$orig"); was="${was##* }"
  case "$was" in [0-2]) ;; *) was=0 ;; esac   # damaged record: system default
  now=$(pm -g custom | battery_energy_mode)
  [ "$now" = "?" ] && return 1
  if [ "${now#* }" = 1 ] && [ "$was" != 1 ]; then
    pm -b "${now% *}" "$was"
    now=$(pm -g custom | battery_energy_mode)
    case "$now" in "?"|*" 1") return 1 ;; esac
  fi
  rm -f "$orig"
}

# pmset exits with 0 even when it fails, so read the value back
set_flag() {
  pm -a disablesleep "$1"
  [ "$(pm -g | sleep_disabled)" = "$1" ]
}

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }

run_action() { # returns 1 if it had no effect
  local ok=0
  case "$1" in
    "flag 1")       set_flag 1 ;;
    "flag 0")       set_flag 0 ;;
    "lowpower on")  lowpower_on ;;
    "lowpower off") lowpower_off ;;
    "sleepnow")     pm sleepnow; sleep_asked=$(clock) ;;
    "displayoff")   pm displaysleepnow ;;
  esac || ok=1
  if [ "$ok" = 0 ]; then log "$1"; else log "$1 FAILED"; fi
  return "$ok"
}

# State of the previous round (empty = just started)
prev_src=""; prev_lid=No; prev_awake=""; prev_lp=0
agent_seen=0; agent_file=""    # last agent activity we know of, and the log it came from
sleep_asked=0; last_tick=0     # when we asked for sleep (0 = nothing pending); when the previous round ran
released=0                     # when we last stopped blocking sleep
last_beat=0                    # when we last touched the heartbeat file

# The app looks at the time of this file to see that the helper is alive (it cannot look at root processes itself)
heartbeat() { # arg: now
  if [ $(($1 - last_beat)) -ge 30 ] || [ "$1" -lt "$last_beat" ]; then
    touch "$STATE_DIR/heartbeat" 2>/dev/null; last_beat="$1"
  fi
}


# Is an agent working right now? The last activity is remembered instead of being worked out from scratch each time:
# one screenshot is a line of over 1 MB that can push the last message out of the part newest_talk reads
agent_working() {
  local now="$1" hit seen
  if [ "$agent_seen" -gt $((now + 60)) ]; then agent_seen=0; fi   # the clock was corrected
  if [ "$agent_seen" -le $((now - 60)) ]; then   # seen within the last minute: no need to scan again
    hit=$(active_agent_file "$AGENT_SOURCES" "$QUIET_MIN")
    seen="${hit%% *}"
    if [ -n "$hit" ] && [ "$seen" -gt "$agent_seen" ]; then agent_seen="$seen"; agent_file="${hit#* }"; fi
  fi
  [ $((agent_seen + QUIET_MIN * 60)) -gt "$now" ]
}

tick() {
  local now batt rootdomain src off lid lid_raw causes thermal pct agent=No latch awake actual lp action ok_awake=1 ok_lp=1
  now=$(clock)
  load_settings
  batt=$(read_twice pm -g batt)
  src=$(printf '%s\n' "$batt" | power_source)
  off=$(is_off); if [ -n "$off" ]; then src=OFF; fi
  pct=$(printf '%s\n' "$batt" | battery_percent)
  rootdomain=$(read_twice bounded "$IOREG" -r -k AppleClamshellState -d 1)  # holds both lid values, so read it once
  lid_raw=$(printf '%s\n' "$rootdomain" | lid_state)
  lid="$lid_raw"; if [ "$lid" = "?" ]; then lid="$prev_lid"; fi
  causes=$(printf '%s\n' "$rootdomain" | clamshell_causes_sleep)
  thermal=$(thermal_value "$(bounded "$THERMAL" 2>/dev/null)")
  if [ "$src" = BATT ] && [ "$BATTERY_MODE" = 1 ] && agent_working "$now"; then agent=Yes; fi  # not needed when plugged in

  latch=$(latched "$src" "$prev_src" "$lid" "$thermal" "$prev_awake")
  awake=$(want_awake "$src" "$thermal" "$pct" "$agent" "$latch")
  if [ "$src" = BATT ] && [ "$lid_raw" = "?" ]; then awake=0; fi    # on battery and unsure about the lid: allow sleep
  lp=$(want_lowpower "$src" "$lid" "$awake")
  actual=$(pm -g 2>/dev/null | sleep_disabled)

  if [ "$src" != "$prev_src" ]; then log "power=$src"; fi
  if [ "$awake" != "$prev_awake" ]; then
    log "awake=$awake ($(awake_reason "$src" "$thermal" "$pct" "$agent" "$latch" "$lid_raw" "$off")) battery=$pct% thermal=$thermal"
    if [ "$agent" = Yes ]; then log "agent: ${agent_file//[$'\n\r']/?}"; fi
  elif [ "$src" = "$prev_src" ] && [ "$src" != OFF ] && [ "$actual" != "?" ] && [ "$actual" != "$awake" ]; then
    log "another program set SleepDisabled to $actual"
  fi
  while IFS= read -r action; do
    [ -n "$action" ] || continue
    if ! run_action "$action"; then
      case "$action" in flag*) ok_awake=0 ;; "lowpower off") ok_lp=0 ;; esac
    fi
  done < <(plan "$prev_src" "$src" "$prev_lid" "$lid" "$causes" "$prev_awake" "$awake" "$prev_lp" "$lp" "$actual")
  if [ "$awake" = 0 ] && [ "$prev_awake" = 1 ] && [ "$ok_awake" = 1 ]; then released="$now"; fi

  # The lid just closed and macOS should put the Mac to sleep by itself. But if it closed in the instant before our
  # "flag 0", the kernel still saw sleep blocked, and it never looks again. So treat it as a pending request: if we are
  # still running half a minute from now, ask for sleep. While paused only right after our own release
  if [ "$awake" = 0 ] && [ "$lid" = Yes ] && [ "$prev_lid" = No ] && [ "$causes" = Yes ] && [ "$sleep_asked" = 0 ] \
     && [ $((now - last_tick)) -le "$SLEEP_RETRY" ] && { [ "$src" != OFF ] || [ $((now - released)) -le 15 ]; }; then
    sleep_asked="$now"
  fi

  # Asked for sleep but still running round after round = it did not sleep, so ask again. A long gap = it did sleep
  if [ "$awake" = 1 ] || [ "$lid" = No ] || [ "$causes" = No ] || [ $((now - last_tick)) -gt "$SLEEP_RETRY" ]; then
    [ "$sleep_asked" -lt "$now" ] && sleep_asked=0
  fi
  if [ "$sleep_asked" != 0 ] && [ $((now - sleep_asked)) -ge "$SLEEP_RETRY" ]; then
    log "still awake after sleepnow"; run_action "sleepnow"
  fi

  # What failed does not move forward: the next round sees the same change and does all of it again
  last_tick="$now"; prev_lid="$lid"
  if [ "$ok_awake" = 1 ]; then prev_src="$src"; prev_awake="$awake"; fi
  if [ "$ok_lp" = 1 ]; then prev_lp="$lp"; fi
  heartbeat "$now"
}

# If the last run could not restore the energy mode (killed, empty battery), restore it first
startup() {
  log "started"
  if [ -e "$STATE_DIR/energy-mode.orig" ]; then
    run_action "lowpower off" || prev_lp=1   # as if it were still on, so the next round tries again
  fi
}

# When launchd stops us, put everything back: never leave a Mac that cannot sleep or is stuck in Low Power Mode
shutdown_cleanup() {
  run_action "lowpower off" || run_action "lowpower off"
  run_action "flag 0" || run_action "flag 0"
  rm -f "$STATE_DIR/heartbeat"
  log "stopped"
}

main() {
  trap 'shutdown_cleanup; exit 0' TERM INT
  startup
  while true; do
    tick
    sleep "$INTERVAL" &
    wait $!   # waiting (instead of sleeping directly) lets TERM interrupt right away
  done
}

# With OEO_LIB=1 this file only defines its functions, for the tests and for setup.sh
if [ "${OEO_LIB:-0}" != 1 ]; then main; fi
