#!/bin/sh
set -eu

repo_root=$(cd "$(dirname "$0")/../.." && pwd)
. "$repo_root/scripts/artificer-paths.sh"

core=${ARTIFICER_CORE_BIN:-}
if [ -z "$core" ]; then
  sh "$repo_root/scripts/artificer-cargo" build --bin artificer-core >/dev/null
  core=$(artificer_core_binary_path debug)
fi

if [ ! -x "$core" ]; then
  printf '%s\n' "artificer-core binary not found: $core" >&2
  exit 1
fi

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-run-ledger-test.XXXXXX")
trap 'rm -rf "$tmp_root"' EXIT INT TERM

workspace_id="workspace-one"
conversation_id="conversation-one"
conversation_dir="$tmp_root/state/workspaces/$workspace_id/conversations/$conversation_id"
mkdir -p "$conversation_dir/queue"
printf '%s\n' "Ledger Test Thread" > "$conversation_dir/title"
printf '%s\n' "123" > "$conversation_dir/created"
printf '%s\n' "456" > "$conversation_dir/updated"
printf '%s\n' "done" > "$conversation_dir/queue/last_status"

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger create \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --queue-item-id "queue-one" \
  --work-owner "goal" \
  --prompt-message-id "message-one" \
  --run-id "run-one" > "$tmp_root/create.json"

grep '"status":"queued"' "$tmp_root/create.json" >/dev/null || {
  printf '%s\n' "run ledger create did not start queued" >&2
  exit 1
}
grep '"work_owner":"goal"' "$tmp_root/create.json" >/dev/null || {
  printf '%s\n' "run ledger create did not preserve work owner" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger projection \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" > "$tmp_root/projection-queued.json"

grep '"queue_pending":1' "$tmp_root/projection-queued.json" >/dev/null || {
  printf '%s\n' "queued run did not project pending" >&2
  exit 1
}
grep '"work_owner":"goal"' "$tmp_root/projection-queued.json" >/dev/null || {
  printf '%s\n' "queued run projection did not preserve work owner" >&2
  exit 1
}
grep '"progress_label":"Goal queued"' "$tmp_root/projection-queued.json" >/dev/null || {
  printf '%s\n' "queued goal projection did not expose semantic progress label" >&2
  exit 1
}
grep '"queue_running":0' "$tmp_root/projection-queued.json" >/dev/null || {
  printf '%s\n' "queued run also projected running" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" startup-sidebar > "$tmp_root/sidebar-queued.json"
grep '"queue_pending":1' "$tmp_root/sidebar-queued.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not prefer run ledger pending projection" >&2
  exit 1
}
grep '"queue_first_id":"queue-one"' "$tmp_root/sidebar-queued.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not expose active ledger queue item id" >&2
  exit 1
}
grep '"work_owner":"goal"' "$tmp_root/sidebar-queued.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not preserve ledger work owner" >&2
  exit 1
}
grep '"queue_progress_label":"Goal queued"' "$tmp_root/sidebar-queued.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not expose semantic goal progress label" >&2
  exit 1
}
grep '"progress_label":"Goal queued"' "$tmp_root/sidebar-queued.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not expose canonical progress label alias" >&2
  exit 1
}
if grep '"queue_done":1' "$tmp_root/sidebar-queued.json" >/dev/null; then
  printf '%s\n' "startup sidebar preserved stale queue done status over active ledger" >&2
  exit 1
fi

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger transition \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --run-id "run-one" \
  --status running > "$tmp_root/running.json"

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger projection \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" > "$tmp_root/projection-running.json"

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" startup-sidebar > "$tmp_root/sidebar-running.json"

grep '"queue_running":1' "$tmp_root/projection-running.json" >/dev/null || {
  printf '%s\n' "running run did not project running" >&2
  exit 1
}
grep '"queue_running":1' "$tmp_root/sidebar-running.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not prefer run ledger running projection" >&2
  exit 1
}
grep '"progress_label":"Pursuing goal"' "$tmp_root/projection-running.json" >/dev/null || {
  printf '%s\n' "running goal projection did not expose semantic progress label" >&2
  exit 1
}
grep '"queue_progress_label":"Pursuing goal"' "$tmp_root/sidebar-running.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not expose running goal progress label" >&2
  exit 1
}
if grep '"queue_pending":1' "$tmp_root/projection-running.json" >/dev/null; then
  printf '%s\n' "running run still projected pending" >&2
  exit 1
fi

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger transition \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --run-id "run-one" \
  --status succeeded \
  --final-message-id "message-final" > "$tmp_root/succeeded.json"

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger projection \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" > "$tmp_root/projection-succeeded.json"

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" startup-sidebar > "$tmp_root/sidebar-succeeded.json"

grep '"queue_done":1' "$tmp_root/projection-succeeded.json" >/dev/null || {
  printf '%s\n' "succeeded run did not project done" >&2
  exit 1
}
grep '"queue_done":1' "$tmp_root/sidebar-succeeded.json" >/dev/null || {
  printf '%s\n' "startup sidebar did not project succeeded ledger as done" >&2
  exit 1
}
grep '"status":"succeeded"' "$tmp_root/projection-succeeded.json" >/dev/null || {
  printf '%s\n' "succeeded run projection should preserve typed status" >&2
  exit 1
}
grep '"queue_last_status":"done"' "$tmp_root/projection-succeeded.json" >/dev/null || {
  printf '%s\n' "succeeded run projection should expose legacy queue status done" >&2
  exit 1
}
grep '"active_run_id":""' "$tmp_root/projection-succeeded.json" >/dev/null || {
  printf '%s\n' "succeeded run should not remain active" >&2
  exit 1
}
grep '"queue_first_id":""' "$tmp_root/sidebar-succeeded.json" >/dev/null || {
  printf '%s\n' "succeeded startup sidebar should clear active queue item id" >&2
  exit 1
}

if ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger transition \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --run-id "run-one" \
  --status running > "$tmp_root/invalid-transition.json"; then
  printf '%s\n' "terminal run ledger transition unexpectedly succeeded" >&2
  exit 1
fi

grep 'invalid run ledger transition' "$tmp_root/invalid-transition.json" >/dev/null || {
  printf '%s\n' "terminal transition failure was not explicit" >&2
  exit 1
}

events_file="$conversation_dir/run-ledger/events.jsonl"
events_count=$(wc -l < "$events_file" | tr -d ' ')
[ "$events_count" = "3" ] || {
  printf '%s\n' "run ledger did not append exactly three lifecycle events" >&2
  exit 1
}

printf '%s\n' "ok core run ledger contract"
