#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
ui_module="$repo_root/hosted-web/static/artificer-app-modules/03-ui-and-rendering.js"
runtime_tail_module="$repo_root/hosted-web/static/artificer-app-modules/02b-runtime-core-tail.js"
boot_tail_module="$repo_root/hosted-web/static/artificer-app-modules/08b-event-bindings-and-boot-tail.js"

[ -f "$ui_module" ] || {
  printf '%s\n' "missing UI module: $ui_module" >&2
  exit 1
}
[ -f "$runtime_tail_module" ] || {
  printf '%s\n' "missing runtime tail module: $runtime_tail_module" >&2
  exit 1
}
[ -f "$boot_tail_module" ] || {
  printf '%s\n' "missing boot tail module: $boot_tail_module" >&2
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

heal_block=$(sed -n '/function chatLogShowsLiveWorkPlaceholder/,/runEventHealBusy = true/p' "$runtime_tail_module")
printf '%s' "$heal_block" | grep -F '.msg-pending-line' >/dev/null || {
  printf '%s\n' "run reconciliation must treat visible pending chat placeholders as live work" >&2
  exit 1
}
printf '%s' "$heal_block" | grep -F 'queueStatus === "queued"' >/dev/null || {
  printf '%s\n' "run reconciliation must poll while the active thread is queued" >&2
  exit 1
}
printf '%s' "$heal_block" | grep -F 'queueStatus === "running"' >/dev/null || {
  printf '%s\n' "run reconciliation must poll while the active thread is running" >&2
  exit 1
}
printf '%s' "$heal_block" | grep -F 'activeQueueStats.pending > 0' >/dev/null || {
  printf '%s\n' "run reconciliation must poll while active queue stats show pending work" >&2
  exit 1
}
printf '%s' "$heal_block" | grep -F 'activeQueueStats.running' >/dev/null || {
  printf '%s\n' "run reconciliation must poll while active queue stats show running work" >&2
  exit 1
}

active_sync_block=$(sed -n '/function startActiveSessionStateSyncLoop/,/^  }/p' "$runtime_tail_module")
printf '%s' "$active_sync_block" | grep -F 'loadConversation({' >/dev/null || {
  printf '%s\n' "active selected thread sync must poll the active conversation endpoint directly" >&2
  exit 1
}
printf '%s' "$active_sync_block" | grep -F 'markSeen: false' >/dev/null || {
  printf '%s\n' "active selected thread sync must not mutate seen state during passive polling" >&2
  exit 1
}
if printf '%s' "$active_sync_block" | grep -F 'state.busy ||' >/dev/null; then
  printf '%s\n' "active selected thread sync must not let local busy state suppress backend truth" >&2
  exit 1
fi
if printf '%s' "$active_sync_block" | grep -F 'runEventHealBusy' >/dev/null || printf '%s' "$active_sync_block" | grep -F 'runReconcileBusy' >/dev/null; then
  printf '%s\n' "active selected thread sync must not let other reconcile loops suppress backend truth" >&2
  exit 1
fi
if printf '%s' "$active_sync_block" | grep -F 'loadState({' >/dev/null; then
  printf '%s\n' "active selected thread sync must not depend on broader cached state polling" >&2
  exit 1
fi
grep -F 'startActiveSessionStateSyncLoop();' "$boot_tail_module" >/dev/null || {
  printf '%s\n' "active selected thread sync loop must start after boot" >&2
  exit 1
}

printf '%s\n' "ok running Thinking surface: one live status label with separate Live steps details"
