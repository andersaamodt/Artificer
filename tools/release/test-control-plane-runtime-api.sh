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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-control-plane-runtime.XXXXXX")
isolated_home="$tmp_root/home"
data_home="$tmp_root/data"
state_home="$tmp_root/state"
bin_dir="$tmp_root/bin"
kernel_source="$tmp_root/governed-kernel-source"
mkdir -p "$isolated_home" "$data_home" "$state_home" "$bin_dir" "$kernel_source"

cat > "$bin_dir/governed-work-kernel" <<EOF
#!/bin/sh
set -eu
case "\${1-}" in
  status)
    printf 'status=installed\n'
    printf 'source_dir=%s\n' "$kernel_source"
    printf 'license=AGPL-3.0-or-later\n'
    ;;
  source)
    printf '%s\n' "$kernel_source"
    ;;
  license)
    printf '%s\n' 'Upstream kernel is dual-licensed under:'
    printf '%s\n' 'AGPL-3.0-or-later'
    ;;
  check|test)
    exit 0
    ;;
  cargo)
    exit 0
    ;;
  *)
    exit 0
    ;;
esac
EOF
chmod +x "$bin_dir/governed-work-kernel"

cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

run_client() {
  PATH="$bin_dir:$PATH" \
  ARTIFICER_API_SCRIPT="$api_path" \
  WIZARDRY_DIR="$wizardry_dir_real" \
  HOME="$isolated_home" \
  XDG_DATA_HOME="$data_home" \
  XDG_STATE_HOME="$state_home" \
  ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
  ARTIFICER_STATE_ROOT="$state_home/artificer" \
  sh "$client" "$@"
}

run_api_get() {
  query=$1
  PATH="$bin_dir:$PATH" \
  WIZARDRY_DIR="$wizardry_dir_real" \
  HOME="$isolated_home" \
  XDG_DATA_HOME="$data_home" \
  XDG_STATE_HOME="$state_home" \
  ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
  ARTIFICER_STATE_ROOT="$state_home/artificer" \
  REQUEST_METHOD=GET \
  QUERY_STRING="$query" \
  sh "$api_path" | awk 'BEGIN{body=0} {line=$0; sub(/\r$/, "", line); if (body) {print line; next} if (line == "") {body=1}}'
}

describe_json=$(run_client describe)
[ "$(json_query "$describe_json" 'data.get("api_version")')" = "v1" ] || fail "control-plane describe should expose api_version v1"
[ "$(json_query "$describe_json" 'len(data.get("resources") or []) >= 7')" = "true" ] || fail "control-plane describe should expose resource catalog"
[ "$(json_query "$describe_json" 'len([item for item in (data.get("resources") or []) if item.get("name") == "sessions"])')" = "1" ] || fail "control-plane describe missing sessions resource"
[ "$(json_query "$describe_json" 'len([item for item in (data.get("resources") or []) if item.get("name") == "sessions" and "run-next" in (item.get("operations") or [])])')" = "1" ] || fail "control-plane describe should advertise headless session run-next"

health_json=$(run_client health)
[ "$(json_query "$health_json" 'data.get("runtime", {}).get("runtime_client_exists")')" = "1" ] || fail "control-plane health should expose runtime client availability"
[ "$(json_query "$health_json" 'data.get("runtime", {}).get("governed_work", {}).get("installed")')" = "true" ] || fail "control-plane health should expose governed kernel availability"
[ "$(json_query "$health_json" 'data.get("runtime", {}).get("governed_work", {}).get("license")')" = "AGPL-3.0-or-later" ] || fail "control-plane health should expose governed kernel license"
printf '%s' "$health_json" | grep 'Upstream kernel' >/dev/null && fail "control-plane health should not expose governed kernel license prose"

project_json=$(run_client project add --path "$repo_root" --name "Artificer Repo")
[ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed"
workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
[ -n "$workspace_id" ] || fail "project add missing workspace id"

session_json=$(run_client session create --workspace-id "$workspace_id" --title "Headless Smoke")
conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$conversation_id" ] || fail "session create missing conversation id"
[ "$(json_query "$session_json" '((data.get("session") or {}).get("queue") or {}).get("pending")')" = "0" ] || fail "fresh session should not have queued items"

message_json=$(run_client session message --workspace-id "$workspace_id" --conversation-id "$conversation_id" --prompt "Inspect README.md and summarize it later." --run-mode programming --compute-budget quick)
[ "$(json_query "$message_json" 'data.get("success")')" = "true" ] || fail "session message failed"
item_id=$(json_query "$message_json" '(data.get("item_id") or "")')
[ -n "$item_id" ] || fail "session message should return queued item id"
[ "$(json_query "$message_json" 'len(((data.get("session") or {}).get("messages") or []))')" = "1" ] || fail "session message should persist user message immediately"
[ "$(json_query "$message_json" '((data.get("session") or {}).get("queue") or {}).get("pending")')" = "1" ] || fail "session message should queue exactly one pending item"
[ "$(json_query "$message_json" '((data.get("session") or {}).get("run") or {}).get("present")')" = "true" ] || fail "session message should expose run ledger projection"
[ "$(json_query "$message_json" '((data.get("session") or {}).get("run") or {}).get("queue_pending")')" = "1" ] || fail "session message run projection should be queued"
[ "$(json_query "$message_json" '((data.get("session") or {}).get("run") or {}).get("active_run_id")')" = "$item_id" ] || fail "session message run projection should expose active run id"
[ "$(json_query "$message_json" '((data.get("session") or {}).get("run") or {}).get("work_owner")')" = "queue" ] || fail "session message run projection should expose queue ownership"
[ "$(json_query "$message_json" '((data.get("session") or {}).get("run") or {}).get("progress_label")')" = "Queued" ] || fail "session message run projection should expose semantic progress label"

ledger_current_file="$data_home/artificer-site/workspaces/$workspace_id/conversations/$conversation_id/run-ledger/current.json"
[ -f "$ledger_current_file" ] || fail "session message should create run ledger current record"
grep '"schema":"artificer.run-ledger/v1"' "$ledger_current_file" >/dev/null || fail "run ledger current record should declare schema"
grep '"status":"queued"' "$ledger_current_file" >/dev/null || fail "run ledger current record should start queued"
grep "\"run_id\":\"$item_id\"" "$ledger_current_file" >/dev/null || fail "run ledger current record should use queue item id as run id"
grep '"work_owner":"queue"' "$ledger_current_file" >/dev/null || fail "run ledger current record should mark ordinary queue ownership"

list_json=$(run_client session list --workspace-id "$workspace_id")
[ "$(json_query "$list_json" 'len(data.get("sessions") or [])')" = "1" ] || fail "session list should include created session"
[ "$(json_query "$list_json" '(((data.get("sessions") or [{}])[0]).get("queue") or {}).get("pending")')" = "1" ] || fail "session list should use ledger-backed queued state"
[ "$(json_query "$list_json" '(((data.get("sessions") or [{}])[0]).get("queue") or {}).get("work_owner")')" = "queue" ] || fail "session list should expose ledger ownership"
[ "$(json_query "$list_json" '(((data.get("sessions") or [{}])[0]).get("queue") or {}).get("progress_label")')" = "Queued" ] || fail "session list should expose semantic progress label"

get_json=$(run_client session get --workspace-id "$workspace_id" --conversation-id "$conversation_id")
[ "$(json_query "$get_json" '((data.get("session") or {}).get("title") or "")')" = "Headless Smoke" ] || fail "session get should preserve title"
[ "$(json_query "$get_json" '((data.get("session") or {}).get("run") or {}).get("active_run_id")')" = "$item_id" ] || fail "session get should expose ledger active run id"
[ "$(json_query "$get_json" '((data.get("session") or {}).get("queue") or {}).get("progress_label")')" = "Queued" ] || fail "session get queue summary should expose semantic progress label"
[ "$(json_query "$get_json" 'len((((data.get("session") or {}).get("trace") or {}).get("events") or []))')" = "0" ] || fail "new queued session should not fabricate run events"
[ "$(json_query "$get_json" 'len((((data.get("session") or {}).get("trace") or {}).get("tool_hooks") or []))')" = "0" ] || fail "new queued session should expose an empty tool hook trace"

legacy_get_json=$(run_api_get "action=get_conversation&workspace_id=$workspace_id&conversation_id=$conversation_id")
[ "$(json_query "$legacy_get_json" '((data.get("conversation") or {}).get("run") or {}).get("active_run_id")')" = "$item_id" ] || fail "legacy get_conversation should expose ledger active run id"

events_json=$(run_client session events --workspace-id "$workspace_id" --conversation-id "$conversation_id")
[ "$(json_query "$events_json" 'data.get("session_id")')" = "$conversation_id" ] || fail "session events should preserve session id"
[ "$(json_query "$events_json" 'len(((data.get("trace") or {}).get("events") or []))')" = "0" ] || fail "fresh queued session events should be empty"

cancel_session_json=$(run_client session create --workspace-id "$workspace_id" --title "Cancel Smoke")
cancel_conversation_id=$(json_query "$cancel_session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$cancel_conversation_id" ] || fail "cancel session create missing conversation id"
cancel_message_json=$(run_client session message --workspace-id "$workspace_id" --conversation-id "$cancel_conversation_id" --prompt "Queue this and cancel it." --run-mode programming --compute-budget quick)
cancel_item_id=$(json_query "$cancel_message_json" '(data.get("item_id") or "")')
[ -n "$cancel_item_id" ] || fail "cancel session message missing item id"
cancel_json=$(run_api_get "action=queue_cancel&workspace_id=$workspace_id&conversation_id=$cancel_conversation_id&item_id=$cancel_item_id")
[ "$(json_query "$cancel_json" 'data.get("cancelled")')" = "true" ] || fail "queue_cancel should cancel the queued item"
[ "$(json_query "$cancel_json" 'data.get("queue_work_owner")')" = "queue" ] || fail "queue_cancel response should expose queue ownership"
[ "$(json_query "$cancel_json" 'data.get("queue_progress_label")')" = "Cancelled" ] || fail "queue_cancel response should expose semantic cancelled progress"
cancel_get_json=$(run_client session get --workspace-id "$workspace_id" --conversation-id "$cancel_conversation_id")
[ "$(json_query "$cancel_get_json" '((data.get("session") or {}).get("queue") or {}).get("pending")')" = "0" ] || fail "cancelled session should have no pending queue item"
[ "$(json_query "$cancel_get_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "cancelled" ] || fail "cancelled session queue should expose cancelled last_status"
[ "$(json_query "$cancel_get_json" '((data.get("session") or {}).get("run") or {}).get("status")')" = "cancelled" ] || fail "cancelled session run projection should preserve typed cancelled status"
[ "$(json_query "$cancel_get_json" '((data.get("session") or {}).get("run") or {}).get("active_run_id")')" = "" ] || fail "cancelled session run projection should not remain active"
grep '"status":"cancelled"' "$data_home/artificer-site/workspaces/$workspace_id/conversations/$cancel_conversation_id/run-ledger/current.json" >/dev/null || fail "queue_cancel should cancel the run ledger record"
python3 - "$data_home/artificer-site/workspaces/$workspace_id/conversations/$cancel_conversation_id/run-ledger/current.json" <<'PY'
import json
import sys

path = sys.argv[1]
record = json.load(open(path, encoding="utf-8"))
record["live_phase_label"] = "Thinking"
open(path, "w", encoding="utf-8").write(json.dumps(record, separators=(",", ":")) + "\n")
PY
cancel_get_after_stale_live_json=$(run_client session get --workspace-id "$workspace_id" --conversation-id "$cancel_conversation_id")
[ "$(json_query "$cancel_get_after_stale_live_json" '((data.get("session") or {}).get("run") or {}).get("live_phase_label")')" = "" ] || fail "terminal control-plane projection should suppress stale live phase labels"

cancel_queue_dir="$data_home/artificer-site/workspaces/$workspace_id/conversations/$cancel_conversation_id/queue"
mkdir -p "$cancel_queue_dir"
printf '%s\n' "stale-stream-session" > "$cancel_queue_dir/running.stream_session"
printf '%s\n' "stale-running-event" > "$cancel_queue_dir/running.event_id"
printf '%s\n' "2026-01-01T00:00:00Z" > "$cancel_queue_dir/running.started_iso"
stale_trace_json=$(run_client session events --workspace-id "$workspace_id" --conversation-id "$cancel_conversation_id")
[ "$(json_query "$stale_trace_json" '((data.get("trace") or {}).get("active_stream_session") or "")')" = "" ] || fail "terminal ledger state must suppress stale active stream session"
[ "$(json_query "$stale_trace_json" '((data.get("trace") or {}).get("running_event_id") or "")')" = "" ] || fail "terminal ledger state must suppress stale running event id"
[ "$(json_query "$stale_trace_json" 'len([event for event in (((data.get("trace") or {}).get("events") or [])) if event.get("status") == "running"])')" = "0" ] || fail "terminal ledger state must not synthesize stale running events"
stale_get_json=$(run_client session get --workspace-id "$workspace_id" --conversation-id "$cancel_conversation_id")
[ "$(json_query "$stale_get_json" '(((data.get("session") or {}).get("trace") or {}).get("active_stream_session") or "")')" = "" ] || fail "session get must suppress stale active stream session after terminal ledger state"

printf '%s\n' "ok control-plane runtime api: describe/health/project/session create-message-get-list all succeed in isolated runtime"
