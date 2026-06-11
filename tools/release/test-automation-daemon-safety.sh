#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
daemon_script="$repo_root/scripts/artificer-automations.sh"
state_runtime="$repo_root/hosted-web/cgi/lib/runtime/40g-state-ui.sh"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

sh -n "$daemon_script"

grep -q 'artificer-api timed out after' "$daemon_script" ||
  fail "automation daemon API calls must be timeout bounded"
grep -q 'os.killpg(proc.pid, signal.SIGKILL)' "$daemon_script" ||
  fail "automation daemon timeout must kill the subprocess group"
grep -q 'ARTIFICER_AUTOMATION_TICK_DEADLINE_SEC' "$daemon_script" ||
  fail "automation daemon ticks must have an overall deadline"
grep -q 'resident_agents_tick_kv' "$daemon_script" ||
  fail "automation daemon must tick resident background agents through the compiled core"
grep -q 'background-agents tick' "$daemon_script" ||
  fail "automation daemon resident-agent tick must use the compiled core background-agents command"
grep -q 'newest_executable' "$daemon_script" ||
  fail "automation daemon compiled core resolver must choose the newest local binary"
grep -q 'trap - EXIT HUP INT TERM' "$daemon_script" ||
  fail "automation daemon ticks must clear the per-tick lock trap in long-lived loops"
grep -q '<key>KeepAlive</key>' "$daemon_script" ||
  fail "launchd automation daemon must use a long-lived loop"
if grep -q '<key>StartInterval</key>' "$daemon_script"; then
  fail "launchd automation daemon must not spawn a fresh shell on StartInterval"
fi
if awk '/emit_state\\(\\)/,/^}/ { print }' "$state_runtime" | grep -q 'automations_tick_due_runs'; then
  fail "state emission must be read-only and must not run due automations"
fi
grep -q 'pause)' "$daemon_script" ||
  fail "automation daemon must implement pause command"
grep -q 'resume)' "$daemon_script" ||
  fail "automation daemon must implement resume command"
if grep -q 'open -gj -a' "$daemon_script"; then
  fail "automation daemon must not relaunch the desktop app"
fi
if grep -q 'ensure_background_app_host' "$daemon_script"; then
  fail "automation daemon must not manage desktop app lifecycle"
fi

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-automation-daemon-safety.XXXXXX")
cleanup() {
  rm -rf "$tmp_root" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT HUP TERM

pause_output=$(ARTIFICER_STATE_ROOT="$tmp_root/state" sh "$daemon_script" pause)
printf '%s\n' "$pause_output" | grep -q '^paused=1$' ||
  fail "pause command must report paused=1"

tick_output=$(ARTIFICER_STATE_ROOT="$tmp_root/state" sh "$daemon_script" tick)
printf '%s\n' "$tick_output" | grep -q '^paused=1$' ||
  fail "paused tick must report paused=1"
printf '%s\n' "$tick_output" | grep -q '^message=automation daemon paused$' ||
  fail "paused tick must not run API work"

resume_output=$(ARTIFICER_STATE_ROOT="$tmp_root/state" sh "$daemon_script" resume)
printf '%s\n' "$resume_output" | grep -q '^paused=0$' ||
  fail "resume command must report paused=0"

first_tick=$(ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_API_TIMEOUT_SEC=2 ARTIFICER_AUTOMATION_TICK_DEADLINE_SEC=5 sh "$daemon_script" tick)
printf '%s\n' "$first_tick" | grep -q '^busy=0$' ||
  fail "first unpaused tick must release its worker lock"

second_tick=$(ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_API_TIMEOUT_SEC=2 ARTIFICER_AUTOMATION_TICK_DEADLINE_SEC=5 sh "$daemon_script" tick)
printf '%s\n' "$second_tick" | grep -q '^busy=0$' ||
  fail "second unpaused tick must not be blocked by stale loop lock"

printf '%s\n' "ok automation daemon safety"
