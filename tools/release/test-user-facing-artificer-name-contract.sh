#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

check_no_literal() {
  literal=$1
  shift
  if grep -R -F "$literal" "$@" >/dev/null 2>&1; then
    printf '%s\n' "user-facing copy must say Artificer, not: $literal" >&2
    exit 1
  fi
}

check_no_literal \
  "Assistant paused the goal" \
  "$repo_root/hosted-web/cgi/actions" \
  "$repo_root/hosted-web/cgi/lib/runtime"

check_no_literal \
  "Assistant-mode project appears" \
  "$repo_root/hosted-web/cgi/actions/run_parts"

grep -R -F "Artificer paused the goal at a verified external blocker." \
  "$repo_root/hosted-web/cgi/actions" \
  "$repo_root/hosted-web/cgi/lib/runtime" >/dev/null || {
  printf '%s\n' "goal pause copy should name Artificer" >&2
  exit 1
}

grep -R -F "Artificer project mode appears to involve real-world business operations." \
  "$repo_root/hosted-web/cgi/actions/run_parts" >/dev/null || {
  printf '%s\n' "compliance caution copy should name Artificer" >&2
  exit 1
}

printf '%s\n' "ok user-facing Artificer name contract: visible status copy does not say Assistant"
