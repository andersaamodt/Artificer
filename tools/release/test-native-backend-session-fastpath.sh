#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-session-fastpath.XXXXXX")
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

workspace_id=ws-fast
conversation_id=conv-fast
conversation_dir="$tmp_root/workspaces/$workspace_id/conversations/$conversation_id"
mkdir -p "$conversation_dir/messages" "$conversation_dir/queue"

printf '%s\n' "Fast Workspace" > "$tmp_root/workspaces/$workspace_id/name"
printf '%s\n' "/tmp/fast-workspace" > "$tmp_root/workspaces/$workspace_id/path"
printf '%s\n' "Fast Conversation" > "$conversation_dir/title"
printf '%s\n' "qwen3.5:9b" > "$conversation_dir/model"
printf '%s\n' "100" > "$conversation_dir/created"
printf '%s\n' "200" > "$conversation_dir/updated"
printf '%s\n' "done" > "$conversation_dir/queue/last_status"
printf '%s\n' "hello from user" > "$conversation_dir/messages/0001-user.txt"
printf '%s\n' "hello from artificer" > "$conversation_dir/messages/0002-assistant.txt"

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
assert queue.get("done") in ("1", 1), queue
assert queue.get("last_status") == "done", queue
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
messages = session.get("messages") or []
assert [message.get("role") for message in messages] == ["user", "assistant"], messages
assert len((session.get("trace") or {}).get("events") or []) == 0, session
PY

printf '%s\n' "ok native backend session fast path projects local conversation state without control-plane round trips"
