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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-control-plane-decision-resume.XXXXXX")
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
  ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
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
    ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
    ARTIFICER_STATE_ROOT="$state_home/artificer" \
    REQUEST_METHOD=POST \
    CONTENT_TYPE='application/x-www-form-urlencoded' \
    CONTENT_LENGTH="$content_length" \
    "$api_path" | awk 'BEGIN { body = 0 } { line = $0; sub(/\r$/, "", line); if (body == 1) { print line; next } if (line == "") { body = 1 } }'
}

project_json=$(run_client project add --path "$workspace_root" --name "Decision Resume Demo")
[ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed"
workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
[ -n "$workspace_id" ] || fail "missing workspace id"

session_json=$(run_client session create --workspace-id "$workspace_id" --title "Decision Resume" --model "qwen3.5:9b")
[ "$(json_query "$session_json" 'data.get("success")')" = "true" ] || fail "session create failed"
conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$conversation_id" ] || fail "missing conversation id"

invoke_post "action=assay_inject_decision_request&workspace_id=$workspace_id&conversation_id=$conversation_id&question=Required%20inputs%20appear%20missing.%20How%20should%20I%20continue%3F&options=Proceed%20with%20sensible%20defaults%20and%20clearly%20label%20assumptions|Stop%20and%20ask%20for%20the%20missing%20inputs" >/dev/null

attention_json=$(run_client attention list)
[ "$(json_query "$attention_json" 'len(data.get("items") or [])')" = "1" ] || fail "attention list should expose one pending decision"
[ "$(json_query "$attention_json" '((data.get("items") or [{}])[0]).get("kind", "")')" = "decision" ] || fail "attention item kind should be decision"

decision_json=$(run_client attention decision-answer \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --answer "Proceed with sensible defaults and clearly label assumptions")
[ "$(json_query "$decision_json" 'data.get("success")')" = "true" ] || fail "decision answer failed"
[ "$(json_query "$decision_json" '((data.get("session") or {}).get("queue") or {}).get("pending")')" = "1" ] || fail "decision answer should queue exactly one continuation item"
[ "$(json_query "$decision_json" '(((data.get("session") or {}).get("decision_request")) is None)')" = "true" ] || fail "decision answer should clear decision request"

run_json=$(run_client session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --stream-session "decision-step-1")
[ "$(json_query "$run_json" 'data.get("success")')" = "true" ] || fail "run-next failed after decision answer"
[ "$(json_query "$run_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "done" ] || fail "run-next should complete the resumed decision continuation"
[ "$(json_query "$run_json" 'len(((data.get("session") or {}).get("messages") or [])) >= 2')" = "true" ] || fail "decision continuation should leave decision and assistant messages"
[ "$(json_query "$run_json" '"Proceed with sensible defaults and clearly label assumptions" in ((((data.get("session") or {}).get("messages") or [{}])[0]).get("content") or "") or "Proceed with sensible defaults and clearly label assumptions" in ((((data.get("session") or {}).get("messages") or [{},{}])[-2]).get("content") or "")')" = "true" ] || fail "decision choice should be preserved in conversation messages"

events_json=$(run_client session events --workspace-id "$workspace_id" --conversation-id "$conversation_id")
[ "$(json_query "$events_json" 'len(((data.get("trace") or {}).get("events") or [])) >= 1')" = "true" ] || fail "events trace should exist after resumed decision run"
[ "$(json_query "$events_json" '(((data.get("trace") or {}).get("events") or [{}])[-1]).get("status", "")')" = "done" ] || fail "last run event should finish done after resumed decision"

printf '%s\n' "ok control-plane decision resume runtime: answered decisions queue continuation work and resume to completion through run-next"
