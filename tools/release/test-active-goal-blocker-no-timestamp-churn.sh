#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
fallback_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"

grep -q '__ARTIFICER_GOAL_BLOCKER_UPDATED__' "$fallback_file" || {
  printf '%s\n' "active-goal blocker fallback should normalize Updated before comparison" >&2
  exit 1
}

grep -q 'existing blocker report still current; no timestamp-only commit was created' "$fallback_file" || {
  printf '%s\n' "active-goal blocker fallback should report no timestamp-only commit" >&2
  exit 1
}

grep -q 'goal_blocker_committed=1' "$fallback_file" || {
  printf '%s\n' "active-goal blocker fallback should track committed blocker reports for final output" >&2
  exit 1
}

grep -q 'No workspace file changes were needed' "$fallback_file" || {
  printf '%s\n' "active-goal blocker fallback should distinguish current blocker reports from changed files" >&2
  exit 1
}

grep -q 'Goal paused\.' "$fallback_file" || {
  printf '%s\n' "active-goal blocker fallback should pause the goal at an external evidence frontier" >&2
  exit 1
}

printf '%s\n' "ok active-goal blocker fallback: normalized reports avoid timestamp-only churn and preserve accurate finals"
