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

if grep -Eq '"Outcome: (Recorded the active goal|Confirmed the existing active-goal|Updated the active goal blocker|Confirmed the active goal is at its external evidence frontier)' "$fallback_file"; then
  printf '%s\n' "active-goal blocker finals must use humane prose instead of audit-style Outcome headings" >&2
  exit 1
fi

if grep -Eq '"Verification Evidence: Artificer (observed|verified)' "$fallback_file"; then
  printf '%s\n' "active-goal blocker finals must not expose Verification Evidence headings to the chat surface" >&2
  exit 1
fi

printf '%s\n' "ok active-goal blocker fallback: normalized reports avoid timestamp-only churn and preserve accurate finals"
