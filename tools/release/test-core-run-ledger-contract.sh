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

iso_conversation_id="conversation-iso-running"
iso_conversation_dir="$tmp_root/state/workspaces/$workspace_id/conversations/$iso_conversation_id"
mkdir -p "$iso_conversation_dir/queue" "$iso_conversation_dir/run-ledger"
printf '%s\n' "ISO Running Ledger Thread" > "$iso_conversation_dir/title"
printf '%s\n' "222" > "$iso_conversation_dir/created"
printf '%s\n' "333" > "$iso_conversation_dir/updated"
printf '%s\n' "running" > "$iso_conversation_dir/queue/last_status"
cat > "$iso_conversation_dir/run-ledger/current.json" <<'EOF_JSON'
{"schema":"artificer.run-ledger/v1","run_id":"run-iso","workspace_id":"workspace-one","conversation_id":"conversation-iso-running","queue_item_id":"queue-iso","work_owner":"queue","prompt_message_id":"","final_message_id":"","status":"running","live_phase_label":"Thinking","failure_kind":"","controller_pid":"","created_at":"2026-06-19T00:00:00Z","updated_at":"2026-06-19T00:00:00Z"}
EOF_JSON

ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_RUN_LEDGER_STALE_TIMEOUT_SEC=60 "$core" run-ledger projection \
  --workspace-id "$workspace_id" \
  --conversation-id "$iso_conversation_id" > "$tmp_root/projection-iso-running.json"

grep '"status":"running"' "$tmp_root/projection-iso-running.json" >/dev/null || {
  printf '%s\n' "fresh ISO timestamp run ledger should remain running" >&2
  exit 1
}
grep '"queue_running":1' "$tmp_root/projection-iso-running.json" >/dev/null || {
  printf '%s\n' "fresh ISO timestamp run ledger did not project running" >&2
  exit 1
}
grep '"failure_kind":""' "$tmp_root/projection-iso-running.json" >/dev/null || {
  printf '%s\n' "fresh ISO timestamp run ledger was incorrectly marked failed" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger transition \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --run-id "run-one" \
  --status succeeded \
  --final-message-id "message-final" > "$tmp_root/succeeded.json"

python3 - "$conversation_dir/run-ledger/current.json" <<'PY'
import json
import sys

path = sys.argv[1]
record = json.load(open(path, encoding="utf-8"))
record["live_phase_label"] = "Thinking"
open(path, "w", encoding="utf-8").write(json.dumps(record, separators=(",", ":")) + "\n")
PY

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
grep '"live_phase_label":""' "$tmp_root/projection-succeeded.json" >/dev/null || {
  printf '%s\n' "succeeded run should clear stale live phase labels" >&2
  exit 1
}
grep '"queue_first_id":""' "$tmp_root/sidebar-succeeded.json" >/dev/null || {
  printf '%s\n' "succeeded startup sidebar should clear active queue item id" >&2
  exit 1
}

stale_conversation_id="conversation-stale"
stale_conversation_dir="$tmp_root/state/workspaces/$workspace_id/conversations/$stale_conversation_id"
mkdir -p "$stale_conversation_dir/queue"
printf '%s\n' "Stale Ledger Thread" > "$stale_conversation_dir/title"
printf '%s\n' "333" > "$stale_conversation_dir/created"
printf '%s\n' "444" > "$stale_conversation_dir/updated"
printf '%s\n' "running" > "$stale_conversation_dir/queue/last_status"

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger create \
  --workspace-id "$workspace_id" \
  --conversation-id "$stale_conversation_id" \
  --queue-item-id "queue-stale" \
  --work-owner "queue" \
  --run-id "run-stale" \
  --status running > "$tmp_root/stale-create.json"

python3 - "$stale_conversation_dir/run-ledger/current.json" <<'PY'
import json
import sys

path = sys.argv[1]
record = json.load(open(path, encoding="utf-8"))
record["updated_at"] = "1"
open(path, "w", encoding="utf-8").write(json.dumps(record, separators=(",", ":")) + "\n")
PY

ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_RUN_LEDGER_STALE_TIMEOUT_SEC=1 "$core" run-ledger projection \
  --workspace-id "$workspace_id" \
  --conversation-id "$stale_conversation_id" > "$tmp_root/projection-stale.json"

grep '"status":"failed"' "$tmp_root/projection-stale.json" >/dev/null || {
  printf '%s\n' "stale running run ledger did not recover to failed status" >&2
  exit 1
}
grep '"queue_running":0' "$tmp_root/projection-stale.json" >/dev/null || {
  printf '%s\n' "stale recovered run still projected running" >&2
  exit 1
}
grep '"queue_last_status":"error"' "$tmp_root/projection-stale.json" >/dev/null || {
  printf '%s\n' "stale recovered run did not expose legacy error status" >&2
  exit 1
}
grep '"progress_label":"Error"' "$tmp_root/projection-stale.json" >/dev/null || {
  printf '%s\n' "stale recovered run did not expose semantic error progress" >&2
  exit 1
}
grep '"failure_kind":"stale-state"' "$tmp_root/projection-stale.json" >/dev/null || {
  printf '%s\n' "stale recovered run did not record stale-state failure kind" >&2
  exit 1
}
grep '"live_phase_label":""' "$tmp_root/projection-stale.json" >/dev/null || {
  printf '%s\n' "stale recovered run should clear stale live phase labels" >&2
  exit 1
}

startup_stale_conversation_id="conversation-startup-stale"
startup_stale_conversation_dir="$tmp_root/state/workspaces/$workspace_id/conversations/$startup_stale_conversation_id"
mkdir -p "$startup_stale_conversation_dir/queue"
printf '%s\n' "Startup Stale Ledger Thread" > "$startup_stale_conversation_dir/title"
printf '%s\n' "334" > "$startup_stale_conversation_dir/created"
printf '%s\n' "445" > "$startup_stale_conversation_dir/updated"
printf '%s\n' "running" > "$startup_stale_conversation_dir/queue/last_status"

ARTIFICER_STATE_ROOT="$tmp_root/state" "$core" run-ledger create \
  --workspace-id "$workspace_id" \
  --conversation-id "$startup_stale_conversation_id" \
  --queue-item-id "queue-startup-stale" \
  --work-owner "goal" \
  --run-id "run-startup-stale" \
  --status running > "$tmp_root/startup-stale-create.json"

python3 - "$startup_stale_conversation_dir/run-ledger/current.json" <<'PY'
import json
import sys

path = sys.argv[1]
record = json.load(open(path, encoding="utf-8"))
record["updated_at"] = "1"
open(path, "w", encoding="utf-8").write(json.dumps(record, separators=(",", ":")) + "\n")
PY

ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_RUN_LEDGER_STALE_TIMEOUT_SEC=1 "$core" startup-sidebar > "$tmp_root/sidebar-stale.json"
python3 - "$tmp_root/sidebar-stale.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1], encoding="utf-8"))
for workspace in payload.get("workspaces", []):
    for conversation in workspace.get("conversations", []):
        if conversation.get("id") == "conversation-stale":
            assert conversation.get("queue_running") in (0, "0"), conversation
            assert conversation.get("queue_pending") in (0, "0"), conversation
            assert conversation.get("queue_last_status") == "error", conversation
            assert conversation.get("queue_progress_label") == "Error", conversation
            break
    else:
        continue
    break
else:
    raise SystemExit("startup sidebar omitted stale recovery conversation")
PY
python3 - "$tmp_root/sidebar-stale.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1], encoding="utf-8"))
for workspace in payload.get("workspaces", []):
    for conversation in workspace.get("conversations", []):
        if conversation.get("id") == "conversation-startup-stale":
            assert conversation.get("queue_running") in (0, "0"), conversation
            assert conversation.get("queue_pending") in (0, "0"), conversation
            assert conversation.get("queue_last_status") == "error", conversation
            assert conversation.get("queue_progress_label") == "Error", conversation
            assert conversation.get("work_owner") == "goal", conversation
            break
    else:
        continue
    break
else:
    raise SystemExit("startup sidebar omitted cold stale recovery conversation")
PY
grep '"event":"recovered-stale"' "$stale_conversation_dir/run-ledger/events.jsonl" >/dev/null || {
  printf '%s\n' "stale recovery did not append a run ledger event" >&2
  exit 1
}
grep '"event":"recovered-stale"' "$startup_stale_conversation_dir/run-ledger/events.jsonl" >/dev/null || {
  printf '%s\n' "startup stale recovery did not append a run ledger event" >&2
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
