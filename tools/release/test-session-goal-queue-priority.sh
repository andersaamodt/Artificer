#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
api_path="$repo_root/hosted-web/cgi/artificer-api"
client="$repo_root/hosted-web/scripts/artificer-runtime-client"
wizardry_dir_real=${WIZARDRY_DIR:-$HOME/.wizardry}

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

json_query() {
  payload=$1
  query=$2
  JSON_PAYLOAD=$payload JSON_QUERY=$query python3 - <<'PY'
import json
import os

payload = json.loads(os.environ.get("JSON_PAYLOAD", ""))
query = os.environ.get("JSON_QUERY", "")
value = eval(query, {"__builtins__": {"len": len}}, {"data": payload})
if isinstance(value, bool):
    print("true" if value else "false")
elif isinstance(value, (dict, list)):
    print(json.dumps(value, ensure_ascii=False, separators=(",", ":")))
elif value is None:
    print("")
else:
    print(str(value))
PY
}

urlenc() {
  python3 - "$1" <<'PY'
import sys
import urllib.parse
print(urllib.parse.quote(sys.argv[1], safe=""))
PY
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-session-goal-queue-priority.XXXXXX")
isolated_home="$tmp_root/home"
data_home="$tmp_root/data"
state_home="$tmp_root/state"
workspace_root="$tmp_root/workspace"
mkdir -p "$isolated_home" "$data_home" "$state_home" "$workspace_root"

cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

run_client() {
  ARTIFICER_API_SCRIPT="$api_path" \
  WIZARDRY_DIR="$wizardry_dir_real" \
  HOME="$isolated_home" \
  XDG_DATA_HOME="$data_home" \
  XDG_STATE_HOME="$state_home" \
  ARTIFICER_STATE_ROOT="$state_home/artificer" \
  sh "$client" "$@"
}

invoke_post() {
  body=$1
  content_length=$(printf '%s' "$body" | wc -c | tr -d ' ')
  printf '%s' "$body" | \
    ARTIFICER_API_SCRIPT="$api_path" \
    WIZARDRY_DIR="$wizardry_dir_real" \
    HOME="$isolated_home" \
    XDG_DATA_HOME="$data_home" \
    XDG_STATE_HOME="$state_home" \
    ARTIFICER_STATE_ROOT="$state_home/artificer" \
    REQUEST_METHOD=POST \
    CONTENT_TYPE='application/x-www-form-urlencoded' \
    CONTENT_LENGTH="$content_length" \
    "$api_path" | awk 'BEGIN { body = 0 } { line = $0; sub(/\r$/, "", line); if (body == 1) { print line; next } if (line == "") { body = 1 } }'
}

project_json=$(run_client project add --path "$workspace_root" --name "Goal Queue Priority")
[ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed"
workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
[ -n "$workspace_id" ] || fail "missing workspace id"

session_json=$(run_client session create --workspace-id "$workspace_id" --title "Goal Priority")
[ "$(json_query "$session_json" 'data.get("success")')" = "true" ] || fail "session create failed"
conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$conversation_id" ] || fail "missing conversation id"

goal_text="Fully finish the project before doing queued follow-up work."
goal_json=$(invoke_post "action=session_goal&workspace_id=$workspace_id&conversation_id=$conversation_id&op=set&goal=$(urlenc "$goal_text")")
[ "$(json_query "$goal_json" 'data.get("success")')" = "true" ] || fail "session_goal set failed"
[ "$(json_query "$goal_json" '((data.get("goal") or {}).get("active"))')" = "true" ] || fail "goal should be active"

message_json=$(run_client session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "Do this ordinary queued follow-up after the goal." \
  --run-mode chat \
  --compute-budget quick \
  --command-exec-mode none \
  --permission-mode read-only)
[ "$(json_query "$message_json" 'data.get("success")')" = "true" ] || fail "session message failed"

take_goal_json=$(invoke_post "action=queue_take&workspace_id=$workspace_id&conversation_id=$conversation_id")
[ "$(json_query "$take_goal_json" 'data.get("success")')" = "true" ] || fail "queue_take goal failed"
[ "$(json_query "$take_goal_json" 'data.get("has_item")')" = "true" ] || fail "active goal should create a run item"
[ "$(json_query "$take_goal_json" '((data.get("item") or {}).get("internal_kind") or "")')" = "goal" ] || fail "active goal should preempt ordinary queued work"
[ "$(json_query "$take_goal_json" 'data.get("queue_last_status")')" = "running" ] || fail "goal take should set visible queue status to running"
[ "$(json_query "$take_goal_json" 'data.get("queue_pending")')" = "1" ] || fail "ordinary queued item should remain pending behind the goal"
printf '%s\n' "$(json_query "$take_goal_json" '((data.get("item") or {}).get("prompt") or "")')" | grep -Fq "Pursue this active Artificer goal:" || fail "goal run prompt should self-prompt from the active goal"

goal_item_id=$(json_query "$take_goal_json" '((data.get("item") or {}).get("id") or "")')
[ -n "$goal_item_id" ] || fail "goal queue item id missing"
conv_dir=$(find "$tmp_root" -type d -path "*/workspaces/$workspace_id/conversations/$conversation_id" | sed -n '1p')
[ -n "$conv_dir" ] || fail "conversation dir not found"
grep '"work_owner":"goal"' "$conv_dir/run-ledger/current.json" >/dev/null || fail "goal run should record goal ownership in run ledger"
finish_goal_json=$(invoke_post "action=queue_finish&workspace_id=$workspace_id&conversation_id=$conversation_id&item_id=$goal_item_id&status=done")
[ "$(json_query "$finish_goal_json" 'data.get("success")')" = "true" ] || fail "queue_finish goal failed"
[ "$(json_query "$finish_goal_json" '((data.get("goal") or {}).get("active"))')" = "true" ] || fail "unfinished goal should remain active after a round"
grep '"work_owner":"goal"' "$conv_dir/run-ledger/current.json" >/dev/null || fail "finished goal run should preserve goal ownership in run ledger"

take_pause_goal_json=$(invoke_post "action=queue_take&workspace_id=$workspace_id&conversation_id=$conversation_id")
[ "$(json_query "$take_pause_goal_json" 'data.get("success")')" = "true" ] || fail "queue_take pause goal failed"
[ "$(json_query "$take_pause_goal_json" 'data.get("has_item")')" = "true" ] || fail "active goal should create a pause-test run item"
[ "$(json_query "$take_pause_goal_json" '((data.get("item") or {}).get("internal_kind") or "")')" = "goal" ] || fail "pause-test item should be a goal"
pause_goal_item_id=$(json_query "$take_pause_goal_json" '((data.get("item") or {}).get("id") or "")')
[ -n "$pause_goal_item_id" ] || fail "pause goal queue item id missing"

mkdir -p "$conv_dir/messages"
printf '%s\n' "The next proof requires external simulator access that is unavailable here.
Goal paused." > "$conv_dir/messages/9999-assistant.txt"

pause_goal_json=$(invoke_post "action=queue_finish&workspace_id=$workspace_id&conversation_id=$conversation_id&item_id=$pause_goal_item_id&status=done")
[ "$(json_query "$pause_goal_json" 'data.get("success")')" = "true" ] || fail "queue_finish paused goal failed"
[ "$(json_query "$pause_goal_json" '((data.get("goal") or {}).get("status") or "")')" = "paused" ] || fail "goal should pause on Goal paused marker"
[ "$(json_query "$pause_goal_json" '((data.get("goal") or {}).get("active"))')" = "false" ] || fail "paused goal should not remain active"

take_paused_queue_json=$(invoke_post "action=queue_take&workspace_id=$workspace_id&conversation_id=$conversation_id")
[ "$(json_query "$take_paused_queue_json" 'data.get("success")')" = "true" ] || fail "queue_take after paused goal failed"
[ "$(json_query "$take_paused_queue_json" 'data.get("has_item")')" = "true" ] || fail "queued item should run after goal pause"
[ "$(json_query "$take_paused_queue_json" '((data.get("item") or {}).get("internal_kind") or "")')" != "goal" ] || fail "paused goal should not keep preempting the queue"
printf '%s\n' "$(json_query "$take_paused_queue_json" '((data.get("item") or {}).get("prompt") or "")')" | grep -Fq "ordinary queued follow-up" || fail "queued prompt should be preserved after goal pause"
paused_queue_item_id=$(json_query "$take_paused_queue_json" '((data.get("item") or {}).get("id") or "")')
[ -n "$paused_queue_item_id" ] || fail "paused queue item id missing"
finish_paused_queue_json=$(invoke_post "action=queue_finish&workspace_id=$workspace_id&conversation_id=$conversation_id&item_id=$paused_queue_item_id&status=done")
[ "$(json_query "$finish_paused_queue_json" 'data.get("success")')" = "true" ] || fail "queue_finish paused queued item failed"

resume_json=$(invoke_post "action=session_goal&workspace_id=$workspace_id&conversation_id=$conversation_id&op=resume")
[ "$(json_query "$resume_json" 'data.get("success")')" = "true" ] || fail "session_goal resume failed"
[ "$(json_query "$resume_json" '((data.get("goal") or {}).get("active"))')" = "true" ] || fail "resumed goal should be active"
[ -z "$(json_query "$resume_json" '((data.get("goal") or {}).get("pause_reason") or "")')" ] || fail "resumed goal should clear pause reason"

complete_json=$(invoke_post "action=session_goal&workspace_id=$workspace_id&conversation_id=$conversation_id&op=complete")
[ "$(json_query "$complete_json" 'data.get("success")')" = "true" ] || fail "session_goal complete failed"
[ "$(json_query "$complete_json" '((data.get("goal") or {}).get("status") or "")')" = "complete" ] || fail "goal should be complete"

message_after_complete_json=$(run_client session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "Do this ordinary queued follow-up after the completed goal." \
  --run-mode chat \
  --compute-budget quick \
  --command-exec-mode none \
  --permission-mode read-only)
[ "$(json_query "$message_after_complete_json" 'data.get("success")')" = "true" ] || fail "post-complete session message failed"

take_queued_json=$(invoke_post "action=queue_take&workspace_id=$workspace_id&conversation_id=$conversation_id")
[ "$(json_query "$take_queued_json" 'data.get("success")')" = "true" ] || fail "queue_take queued failed"
[ "$(json_query "$take_queued_json" 'data.get("has_item")')" = "true" ] || fail "queued item should run after goal completion"
[ "$(json_query "$take_queued_json" '((data.get("item") or {}).get("internal_kind") or "")')" != "goal" ] || fail "completed goal should not keep preempting the queue"
[ "$(json_query "$take_queued_json" 'data.get("queue_last_status")')" = "running" ] || fail "queued take should set visible queue status to running"
printf '%s\n' "$(json_query "$take_queued_json" '((data.get("item") or {}).get("prompt") or "")')" | grep -Fq "ordinary queued follow-up after the completed goal" || fail "queued prompt should be preserved after goal"

printf '%s\n' "ok session goal queue priority: active goals self-prompt before queued messages and release the queue when paused or complete"
