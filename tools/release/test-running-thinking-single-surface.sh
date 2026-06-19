#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
ui_module="$repo_root/hosted-web/static/artificer-app-modules/03-ui-and-rendering.js"

[ -f "$ui_module" ] || {
  printf '%s\n' "missing UI module: $ui_module" >&2
  exit 1
}

format_trace_block=$(sed -n '/function formatRunTrace(event, options)/,/^  }/p' "$ui_module")
printf '%s' "$format_trace_block" | grep -F 'var summaryLabel = isRunning ? "Live steps" : "Thinking";' >/dev/null || {
  printf '%s\n' "running trace details should use Live steps, leaving Thinking as the single live status label" >&2
  exit 1
}
if printf '%s' "$format_trace_block" | grep -F 'runTraceSummaryLabel(event, true)' >/dev/null; then
  printf '%s\n' "running trace details must not add a second dynamic Thinking summary" >&2
  exit 1
fi
if printf '%s' "$format_trace_block" | grep -F "run-summary-label meta-glimmer" >/dev/null; then
  printf '%s\n' "running trace details must not shimmer a second Thinking-style label" >&2
  exit 1
fi

refresh_block=$(sed -n '/function refreshThinkingSummaryLabelText/,/^  }/p' "$ui_module")
printf '%s' "$refresh_block" | grep -F '/^Live steps\b/.test(existing)' >/dev/null || {
  printf '%s\n' "elapsed timer must preserve Live steps details summaries" >&2
  exit 1
}

printf '%s\n' "ok running Thinking surface: one live status label with separate Live steps details"
