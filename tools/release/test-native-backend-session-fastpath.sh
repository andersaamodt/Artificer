#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
backend_script="$repo_root/scripts/artificer-native-backend.sh"

count_fragment() {
  pattern=$1
  awk -v pattern="$pattern" 'index($0, pattern) { count += 1 } END { print count + 0 }' "$backend_script"
}

[ "$(count_fragment 'emit_light_state_python_prelude()')" = "1" ] || {
  printf '%s\n' "native backend should expose exactly one light-state projection prelude" >&2
  exit 1
}
[ "$(count_fragment 'def run_projection(conv_dir):')" = "1" ] || {
  printf '%s\n' "native backend light fast paths must share one run projection helper" >&2
  exit 1
}
[ "$(count_fragment 'def queue_state(conv_dir):')" = "1" ] || {
  printf '%s\n' "native backend light fast paths must share one queue state helper" >&2
  exit 1
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-session-fastpath.XXXXXX")
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

workspace_id=ws-fast
conversation_id=conv-fast
conversation_dir="$tmp_root/workspaces/$workspace_id/conversations/$conversation_id"
mkdir -p "$conversation_dir/messages" "$conversation_dir/queue/pending" "$conversation_dir/goal" "$conversation_dir/run-ledger"

printf '%s\n' "Fast Workspace" > "$tmp_root/workspaces/$workspace_id/name"
printf '%s\n' "/tmp/fast-workspace" > "$tmp_root/workspaces/$workspace_id/path"
printf '%s\n' "Fast Conversation" > "$conversation_dir/title"
printf '%s\n' "qwen3.5:9b" > "$conversation_dir/model"
printf '%s\n' "100" > "$conversation_dir/created"
printf '%s\n' "200" > "$conversation_dir/updated"
printf '%s\n' "done" > "$conversation_dir/queue/last_status"
printf '%s\n' "pending item one" > "$conversation_dir/queue/pending/0001"
printf '%s\n' "pending item two" > "$conversation_dir/queue/pending/0002"
printf '%s\n' "stale-running-item" > "$conversation_dir/queue/running.id"
printf '%s\n' "stale running transcript" > "$conversation_dir/queue/running.txt"
printf '%s\n' '{"schema":"artificer.run-ledger/v1","run_id":"run-complete","workspace_id":"ws-fast","conversation_id":"conv-fast","queue_item_id":"item-complete","work_owner":"goal","prompt_message_id":"message-user","final_message_id":"message-assistant","status":"succeeded","live_phase_label":"Thinking","failure_kind":"","controller_pid":"","created_at":"100","updated_at":"200"}' > "$conversation_dir/run-ledger/current.json"
printf '%s\n' "Finish Good Citizen device evidence honestly" > "$conversation_dir/goal/text"
printf '%s\n' "paused" > "$conversation_dir/goal/status"
printf '%s\n' "4" > "$conversation_dir/goal/rounds"
printf '%s\n' "250" > "$conversation_dir/goal/updated"
printf '%s\n' "0" > "$conversation_dir/goal/completed"
printf '%s\n' "waiting for simulator availability" > "$conversation_dir/goal/pause_reason"
printf '%s\n' "hello from user" > "$conversation_dir/messages/0001-user.txt"
printf '%s\n' "hello from artificer" > "$conversation_dir/messages/0002-assistant.txt"
printf '%s\n' "timed out while waiting for ollama /api/generate" > "$conversation_dir/messages/0003-assistant.txt"

ARTIFICER_DATA_ROOT="$tmp_root" "$repo_root/scripts/artificer-native-backend.sh" projects-state-light > "$tmp_root/projects-state-light.json"
python3 - "$tmp_root/projects-state-light.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
workspaces = payload.get("workspaces") or []
assert len(workspaces) == 1, workspaces
conversations = workspaces[0].get("conversations") or []
assert len(conversations) == 1, conversations
conversation = conversations[0]
assert conversation.get("queue_pending") in ("0", 0), conversation
assert conversation.get("queue_running") in ("0", 0), conversation
assert conversation.get("queue_done") in ("1", 1), conversation
assert conversation.get("queue_last_status") == "done", conversation
assert conversation.get("queue_progress_label") == "Done", conversation
assert conversation.get("work_owner") == "goal", conversation
PY

ARTIFICER_DATA_ROOT="$tmp_root" "$repo_root/scripts/artificer-native-backend.sh" sessions "$workspace_id" > "$tmp_root/sessions.json"
python3 - "$tmp_root/sessions.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
sessions = payload.get("sessions") or []
assert len(sessions) == 1, sessions
session = sessions[0]
assert session.get("id") == "conv-fast", session
assert session.get("workspace_id") == "ws-fast", session
assert session.get("title") == "Fast Conversation", session
queue = session.get("queue") or {}
assert queue.get("pending") in ("0", 0), queue
assert queue.get("running") in ("0", 0), queue
assert queue.get("done") in ("1", 1), queue
assert queue.get("last_status") == "done", queue
assert queue.get("progress_label") == "Done", queue
goal = session.get("goal") or {}
assert goal.get("text") == "Finish Good Citizen device evidence honestly", goal
assert goal.get("status") == "paused", goal
PY

ARTIFICER_DATA_ROOT="$tmp_root" "$repo_root/scripts/artificer-native-backend.sh" sessions "missing-workspace" > "$tmp_root/sessions-missing.json"
python3 - "$tmp_root/sessions-missing.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("sessions") == [], payload
PY

ARTIFICER_DATA_ROOT="$tmp_root" "$repo_root/scripts/artificer-native-backend.sh" session-light "$workspace_id" "missing-session" > "$tmp_root/session-light-missing.json"
python3 - "$tmp_root/session-light-missing.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is False, payload
assert payload.get("error") == "session not found", payload
PY

ARTIFICER_DATA_ROOT="$tmp_root" "$repo_root/scripts/artificer-native-backend.sh" session-light "$workspace_id" "$conversation_id" > "$tmp_root/session-light.json"
python3 - "$tmp_root/session-light.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
session = payload.get("session") or {}
assert session.get("workspace_name") == "Fast Workspace", session
assert session.get("workspace_path") == "/tmp/fast-workspace", session
assert session.get("title") == "Fast Conversation", session
queue = session.get("queue") or {}
assert queue.get("pending") in ("0", 0), queue
assert queue.get("running") in ("0", 0), queue
assert queue.get("done") in ("1", 1), queue
assert queue.get("progress_label") == "Done", queue
run = session.get("run") or {}
assert run.get("queue_pending") in ("0", 0), run
assert run.get("queue_running") in ("0", 0), run
assert run.get("queue_done") in ("1", 1), run
assert run.get("queue_last_status") == "done", run
assert run.get("status") == "succeeded", run
assert run.get("progress_label") == "Done", run
assert run.get("active_run_id") == "", run
assert run.get("live_phase_label") == "", run
goal = session.get("goal") or {}
assert goal.get("text") == "Finish Good Citizen device evidence honestly", goal
assert goal.get("status") == "paused", goal
assert goal.get("pause_reason") == "waiting for simulator availability", goal
messages = session.get("messages") or []
assert [message.get("role") for message in messages] == ["user", "assistant", "assistant"], messages
transport_message = messages[2]
assert transport_message.get("surface") == "model_transport_error", transport_message
assert transport_message.get("failure_kind") == "model_timeout", transport_message
assert "/api/generate" not in transport_message.get("content", ""), transport_message
assert "retry" in transport_message.get("content", "").lower(), transport_message
assert "timed out while waiting for ollama /api/generate" in transport_message.get("inspect_content", ""), transport_message
assert len((session.get("trace") or {}).get("events") or []) == 0, session
PY

printf '%s\n' "ok native backend session fast path projects local conversation state without control-plane round trips"
