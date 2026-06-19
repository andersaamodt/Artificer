control_plane_api_version() {
  printf '%s' 'v1'
}

control_plane_url_encode() {
  input=$1
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$input" <<'PY'
import sys
import urllib.parse
print(urllib.parse.quote(sys.argv[1], safe=""))
PY
    return 0
  fi
  printf '%s' "$input" | sed 's/%/%25/g;s/ /%20/g;s/\t/%09/g;s/\n/%0A/g;s/\r/%0D/g;s/&/%26/g;s/=/%3D/g;s/?/%3F/g;s/#/%23/g'
}

control_plane_strip_headers() {
  awk '
    BEGIN { body = 0 }
    {
      line = $0
      sub(/\r$/, "", line)
      if (body == 1) {
        print line
        next
      }
      if (line == "") {
        body = 1
      }
    }
  '
}

control_plane_invoke_api() {
  control_plane_method=$1
  shift
  case "$control_plane_method" in
    GET)
      REQUEST_METHOD=GET \
      QUERY_STRING=$1 \
      OLLAMA_HOST=${OLLAMA_HOST:-} \
      sh "$ARTIFICER_API_SCRIPT"
      ;;
    POST)
      control_plane_body=$1
      control_plane_length=$2
      printf '%s' "$control_plane_body" | REQUEST_METHOD=POST \
        CONTENT_TYPE='application/x-www-form-urlencoded' \
        CONTENT_LENGTH="$control_plane_length" \
        OLLAMA_HOST=${OLLAMA_HOST:-} \
        sh "$ARTIFICER_API_SCRIPT"
      ;;
  esac
}

control_plane_call_action_get_json() {
  action_name=$1
  shift
  query="action=$(control_plane_url_encode "$action_name")"
  while [ "$#" -gt 0 ]; do
    key=$1
    value=$2
    shift 2
    query="${query}&$(control_plane_url_encode "$key")=$(control_plane_url_encode "$value")"
  done
  response_file=$(mktemp)
  control_plane_invoke_api GET "$query" >"$response_file" 2>&1 || true
  json_payload=$(control_plane_strip_headers < "$response_file")
  if [ -n "$(trim "$json_payload")" ]; then
    rm -f "$response_file"
    printf '%s\n' "$json_payload"
    return 0
  fi
  cat "$response_file"
  rm -f "$response_file"
}

control_plane_call_action_post_json() {
  action_name=$1
  shift
  body="action=$(control_plane_url_encode "$action_name")"
  while [ "$#" -gt 0 ]; do
    key=$1
    value=$2
    shift 2
    body="${body}&$(control_plane_url_encode "$key")=$(control_plane_url_encode "$value")"
  done
  content_length=$(printf '%s' "$body" | wc -c | tr -d ' ')
  response_file=$(mktemp)
  control_plane_invoke_api POST "$body" "$content_length" >"$response_file" 2>&1 || true
  json_payload=$(control_plane_strip_headers < "$response_file")
  if [ -n "$(trim "$json_payload")" ]; then
    rm -f "$response_file"
    printf '%s\n' "$json_payload"
    return 0
  fi
  cat "$response_file"
  rm -f "$response_file"
}

control_plane_json_success() {
  payload=$1
  case "$payload" in
    *'"success":true'*)
      return 0
      ;;
  esac
  return 1
}

control_plane_json_extract_scalar() {
  payload=$1
  expression=$2
  if command -v python3 >/dev/null 2>&1; then
    JSON_PAYLOAD=$payload JSON_EXPR=$expression python3 - <<'PY'
import json
import os
payload = os.environ.get("JSON_PAYLOAD", "")
expr = os.environ.get("JSON_EXPR", "")
try:
    data = json.loads(payload)
except Exception:
    print("")
    raise SystemExit(0)
try:
    value = eval(expr, {"__builtins__": {"len": len}}, {"data": data})
except Exception:
    print("")
    raise SystemExit(0)
if value is None:
    print("")
elif isinstance(value, bool):
    print("true" if value else "false")
elif isinstance(value, (dict, list)):
    print(json.dumps(value, ensure_ascii=False, separators=(",", ":")))
else:
    print(str(value))
PY
    return 0
  fi
  printf '%s' "$payload" | sed -n 's/.*"'"$expression"'":"\([^"]*\)".*/\1/p' | sed -n '1p'
}

control_plane_json_array_csv() {
  payload=$1
  expression=$2
  if command -v python3 >/dev/null 2>&1; then
    JSON_PAYLOAD=$payload JSON_EXPR=$expression python3 - <<'PY'
import json
import os

payload = os.environ.get("JSON_PAYLOAD", "")
expr = os.environ.get("JSON_EXPR", "")
try:
    data = json.loads(payload)
except Exception:
    print("")
    raise SystemExit(0)
try:
    value = eval(expr, {"__builtins__": {"len": len}}, {"data": data})
except Exception:
    print("")
    raise SystemExit(0)
if value is None:
    print("")
elif isinstance(value, list):
    print(",".join(str(item).strip() for item in value if str(item).strip()))
else:
    print(str(value))
PY
    return 0
  fi
  printf '%s' ''
}

control_plane_stream_session_id() {
  now_epoch=$(date +%s 2>/dev/null || printf '0')
  nanos=$(date +%N 2>/dev/null || printf '0')
  case "$now_epoch" in
    ""|*[!0-9]*)
      now_epoch=0
      ;;
  esac
  case "$nanos" in
    ""|*[!0-9]*)
      nanos=0
      ;;
  esac
  printf '%s-%s-%s' "$now_epoch" "$$" "$nanos"
}

control_plane_session_run_finalize_if_stuck() {
  workspace_id=$1
  conversation_id=$2
  item_id=$3
  error_text=$4

  if ! valid_workspace_id "$workspace_id" || ! valid_id "$conversation_id"; then
    return 0
  fi

  conv_dir=$(conversation_dir_for "$workspace_id" "$conversation_id")
  if [ ! -d "$conv_dir" ]; then
    return 0
  fi

  queue_info=$(queue_state_for_conversation "$conv_dir")
  queue_running=$(kv_get "running" "$queue_info")
  queue_last_status=$(kv_get "last_status" "$queue_info")
  [ -n "$queue_running" ] || queue_running=0
  case "$queue_last_status" in
    done|error|cancelled|awaiting_decision|awaiting_approval)
      return 0
      ;;
  esac
  if [ "$queue_running" != "1" ]; then
    return 0
  fi
  if [ -z "$(trim "$error_text")" ]; then
    error_text="headless control-plane run-next failed before queue finalization"
  fi
  control_plane_call_action_post_json "queue_finish" \
    "workspace_id" "$workspace_id" \
    "conversation_id" "$conversation_id" \
    "item_id" "$item_id" \
    "status" "error" \
    "error" "$error_text" >/dev/null
}

control_plane_queue_json_for_conversation() {
  conv_dir=$1
  queue_info=$(queue_state_for_conversation "$conv_dir")
  ledger_info=$(run_ledger_projection_kv_for_conversation "$conv_dir" 2>/dev/null || true)
  if [ -n "$ledger_info" ]; then
    queue_info=$ledger_info
  fi
  queue_pending=$(kv_get "pending" "$queue_info")
  queue_running=$(kv_get "running" "$queue_info")
  queue_done=$(kv_get "done" "$queue_info")
  queue_first_id=$(kv_get "first_id" "$queue_info")
  queue_last_status=$(kv_get "last_status" "$queue_info")
  queue_legacy_last_status=$(kv_get "legacy_last_status" "$queue_info")
  queue_work_owner=$(kv_get "work_owner" "$queue_info")
  queue_progress_label=$(kv_get "progress_label" "$queue_info")
  [ -n "$queue_legacy_last_status" ] && queue_last_status=$queue_legacy_last_status
  [ -n "$queue_work_owner" ] || queue_work_owner="queue"
  [ -n "$queue_progress_label" ] || queue_progress_label=$(run_ledger_semantic_progress_label "$queue_last_status" "$queue_work_owner")
  goal_json=$(conversation_goal_json_for "$conv_dir")
  [ -n "$queue_pending" ] || queue_pending=0
  [ -n "$queue_running" ] || queue_running=0
  [ -n "$queue_done" ] || queue_done=0
  printf '{"pending":%s,"running":%s,"done":%s,"first_id":"%s","last_status":"%s","work_owner":"%s","progress_label":"%s","goal":%s}' \
    "$queue_pending" "$queue_running" "$queue_done" "$(json_escape "$queue_first_id")" "$(json_escape "$queue_last_status")" "$(json_escape "$queue_work_owner")" "$(json_escape "$queue_progress_label")" "$goal_json"
}

control_plane_queue_summary_json_for_conversation() {
  conv_dir=$1
  ledger_info=$(run_ledger_projection_kv_for_conversation "$conv_dir" 2>/dev/null || true)
  if [ -n "$ledger_info" ]; then
    queue_pending=$(kv_get "pending" "$ledger_info")
    queue_running=$(kv_get "running" "$ledger_info")
    queue_done=$(kv_get "done" "$ledger_info")
    queue_first_id=$(kv_get "first_id" "$ledger_info")
    queue_last_status=$(kv_get "last_status" "$ledger_info")
    queue_legacy_last_status=$(kv_get "legacy_last_status" "$ledger_info")
    queue_work_owner=$(kv_get "work_owner" "$ledger_info")
    queue_progress_label=$(kv_get "progress_label" "$ledger_info")
    [ -n "$queue_legacy_last_status" ] && queue_last_status=$queue_legacy_last_status
    [ -n "$queue_work_owner" ] || queue_work_owner="queue"
    [ -n "$queue_progress_label" ] || queue_progress_label=$(run_ledger_semantic_progress_label "$queue_last_status" "$queue_work_owner")
    [ -n "$queue_pending" ] || queue_pending=0
    [ -n "$queue_running" ] || queue_running=0
    [ -n "$queue_done" ] || queue_done=0
    printf '{"pending":%s,"running":%s,"done":%s,"first_id":"%s","last_status":"%s","work_owner":"%s","progress_label":"%s"}' \
      "$queue_pending" "$queue_running" "$queue_done" "$(json_escape "$queue_first_id")" "$(json_escape "$queue_last_status")" "$(json_escape "$queue_work_owner")" "$(json_escape "$queue_progress_label")"
    return 0
  fi
  queue_dir=$(conversation_queue_dir_for "$conv_dir")
  queue_last_status=$(read_file_line "$queue_dir/last_status" "")
  queue_first_id=$(read_file_line "$queue_dir/running.id" "")
  queue_running=0
  if [ -n "$queue_first_id" ] || [ -s "$queue_dir/running.txt" ]; then
    queue_running=1
  fi
  queue_done=0
  if [ "$queue_running" -eq 0 ] && [ "$queue_last_status" = "done" ]; then
    queue_done=1
  fi
  queue_progress_label=$(run_ledger_semantic_progress_label "$queue_last_status" "queue")
  printf '{"pending":0,"running":%s,"done":%s,"first_id":"%s","last_status":"%s","work_owner":"queue","progress_label":"%s"}' \
    "$queue_running" "$queue_done" "$(json_escape "$queue_first_id")" "$(json_escape "$queue_last_status")" "$(json_escape "$queue_progress_label")"
}

control_plane_trace_liveness_kv_for_conversation() {
  conv_dir=$1
  ledger_info=$(run_ledger_projection_kv_for_conversation "$conv_dir" 2>/dev/null || true)
  if [ -n "$ledger_info" ]; then
    trace_running=$(kv_get "running" "$ledger_info")
    trace_status=$(kv_get "last_status" "$ledger_info")
    [ -n "$trace_running" ] || trace_running=0
    printf 'running=%s\n' "$trace_running"
    printf 'status=%s\n' "$trace_status"
    return 0
  fi

  queue_info=$(queue_state_for_conversation "$conv_dir")
  trace_running=$(kv_get "running" "$queue_info")
  trace_status=$(kv_get "last_status" "$queue_info")
  [ -n "$trace_running" ] || trace_running=0
  printf 'running=%s\n' "$trace_running"
  printf 'status=%s\n' "$trace_status"
}

control_plane_trace_json_for_conversation() {
  conv_dir=$1
  include_events=${2:-1}
  trace_liveness_info=$(control_plane_trace_liveness_kv_for_conversation "$conv_dir")
  trace_running=$(kv_get "running" "$trace_liveness_info")
  trace_status=$(kv_get "status" "$trace_liveness_info")
  [ -n "$trace_running" ] || trace_running=0
  [ -n "$trace_status" ] || trace_status="done"
  active_stream_session=""
  running_event_id=""
  running_started_at=""
  if [ "$trace_running" = "1" ]; then
    active_stream_session=$(trim "$(read_file_line "$(queue_running_stream_session_file_for "$conv_dir")" "")")
    running_event_id=$(trim "$(read_file_line "$(queue_running_event_id_file_for "$conv_dir")" "")")
    running_started_at=$(trim "$(read_file_line "$(queue_running_started_iso_file_for "$conv_dir")" "")")
    trace_status="running"
  fi
  state_preview=$(sed -n '1,60p' "$conv_dir/agent/.state" 2>/dev/null || true)
  task_status_json=$(task_status_json_from_tasks_dir "$(tasks_dir_for_conversation "$conv_dir")" "$trace_status" "$state_preview")
  events_json='[]'
  tool_hooks_json='[]'
  if [ "$include_events" = "1" ]; then
    if [ "$trace_running" = "1" ]; then
      events_json=$(json_run_events_with_active "$conv_dir")
    else
      events_json=$(json_run_events "$conv_dir")
    fi
    tool_hook_log="$conv_dir/agent/.tool-hooks.jsonl"
    if [ -f "$tool_hook_log" ]; then
      tool_hooks_json=$(awk '
        BEGIN { first = 1; printf "[" }
        {
          line = $0
          sub(/\r$/, "", line)
          if (line == "") {
            next
          }
          if (first == 0) {
            printf ","
          }
          first = 0
          printf "%s", line
        }
        END { printf "]" }
      ' "$tool_hook_log")
    fi
  fi
  printf '{"active_stream_session":"%s","running_event_id":"%s","running_started_at":"%s","task_status":%s,"events":%s,"tool_hooks":%s}' \
    "$(json_escape "$active_stream_session")" "$(json_escape "$running_event_id")" "$(json_escape "$running_started_at")" "$task_status_json" "$events_json" "$tool_hooks_json"
}

control_plane_session_object_json() {
  workspace_id=$1
  conversation_id=$2
  include_messages=${3:-1}
  include_events=${4:-1}

  if ! valid_workspace_id "$workspace_id"; then
    printf '%s' ''
    return 1
  fi
  if ! valid_id "$conversation_id"; then
    printf '%s' ''
    return 1
  fi

  ws_dir=$(workspace_dir_for "$workspace_id")
  conv_dir=$(conversation_dir_for "$workspace_id" "$conversation_id")
  [ -d "$ws_dir" ] || return 1
  [ -d "$conv_dir" ] || return 1

  seed_missing_initial_message_if_needed "$conv_dir"

  workspace_name=$(read_file_line "$ws_dir/name" "$workspace_id")
  workspace_path=$(read_file_line "$ws_dir/path" "")
  title=$(read_file_line "$conv_dir/title" "Conversation")
  model=$(conversation_model_or_default "$conv_dir")
  created=$(read_file_line "$conv_dir/created" "0")
  updated=$(read_file_line "$conv_dir/updated" "0")
  draft_file=$(conversation_draft_file_for "$workspace_id" "$conversation_id")
  draft_text=$(cat "$draft_file" 2>/dev/null || true)
  queue_json=$(control_plane_queue_json_for_conversation "$conv_dir")
  goal_json=$(conversation_goal_json_for "$conv_dir")
  decision_request_json=$(decision_request_json_for_conversation "$conv_dir")
  approval_request_json=$(approval_request_json_for_conversation "$conv_dir")
  run_json=$(run_ledger_projection_json_for_conversation "$conv_dir")
  messages_json='[]'
  if [ "$include_messages" = "1" ]; then
    messages_json=$(json_messages "$conv_dir")
  fi
  trace_json=$(control_plane_trace_json_for_conversation "$conv_dir" "$include_events")

  printf '{"id":"%s","workspace_id":"%s","workspace_name":"%s","workspace_path":"%s","title":"%s","model":"%s","created":"%s","updated":"%s","draft":"%s","queue":%s,"run":%s,"goal":%s,"decision_request":%s,"approval_request":%s,"trace":%s,"messages":%s}' \
    "$(json_escape "$conversation_id")" \
    "$(json_escape "$workspace_id")" \
    "$(json_escape "$workspace_name")" \
    "$(json_escape "$workspace_path")" \
    "$(json_escape "$title")" \
    "$(json_escape "$model")" \
    "$(json_escape "$created")" \
    "$(json_escape "$updated")" \
    "$(json_escape "$draft_text")" \
    "$queue_json" \
    "$run_json" \
    "$goal_json" \
    "$decision_request_json" \
    "$approval_request_json" \
    "$trace_json" \
    "$messages_json"
}

control_plane_session_summary_json() {
  workspace_id=$1
  conversation_id=$2

  if ! valid_workspace_id "$workspace_id" || ! valid_id "$conversation_id"; then
    printf '%s' ''
    return 1
  fi

  ws_dir=$(workspace_dir_for "$workspace_id")
  conv_dir=$(conversation_dir_for "$workspace_id" "$conversation_id")
  [ -d "$ws_dir" ] || return 1
  [ -d "$conv_dir" ] || return 1

  title=$(read_file_line "$conv_dir/title" "Conversation")
  model=$(conversation_model_or_default "$conv_dir")
  created=$(read_file_line "$conv_dir/created" "0")
  updated=$(read_file_line "$conv_dir/updated" "0")
  queue_json=$(control_plane_queue_summary_json_for_conversation "$conv_dir")

  printf '{"id":"%s","workspace_id":"%s","title":"%s","model":"%s","created":"%s","updated":"%s","queue":%s}' \
    "$(json_escape "$conversation_id")" \
    "$(json_escape "$workspace_id")" \
    "$(json_escape "$title")" \
    "$(json_escape "$model")" \
    "$(json_escape "$created")" \
    "$(json_escape "$updated")" \
    "$queue_json"
}

control_plane_projects_list_json() {
  printf '{"success":true,"api_version":"%s","projects":[' "$(json_escape "$(control_plane_api_version)")"
  first=1
  for ws_dir in "$workspaces_dir"/*; do
    [ -d "$ws_dir" ] || continue
    workspace_id=$(basename "$ws_dir")
    workspace_name=$(read_file_line "$ws_dir/name" "$workspace_id")
    workspace_path=$(read_file_line "$ws_dir/path" "")
    path_exists=0
    if [ -n "$workspace_path" ] && [ -d "$workspace_path" ]; then
      path_exists=1
    fi
    session_count=0
    if [ -d "$ws_dir/conversations" ]; then
      session_count=$(find "$ws_dir/conversations" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
    fi
    if [ "$first" -eq 0 ]; then
      printf ','
    fi
    first=0
    printf '{"id":"%s","name":"%s","path":"%s","path_exists":%s,"session_count":%s}' \
      "$(json_escape "$workspace_id")" \
      "$(json_escape "$workspace_name")" \
      "$(json_escape "$workspace_path")" \
      "$path_exists" \
      "$session_count"
  done
  printf ']}'
}

control_plane_project_get_json() {
  workspace_id=$1
  if ! valid_workspace_id "$workspace_id"; then
    emit_error "invalid workspace_id"
    return 0
  fi
  ws_dir=$(workspace_dir_for "$workspace_id")
  if [ ! -d "$ws_dir" ]; then
    emit_error "workspace not found"
    return 0
  fi
  workspace_name=$(read_file_line "$ws_dir/name" "$workspace_id")
  workspace_path=$(read_file_line "$ws_dir/path" "")
  path_exists=0
  if [ -n "$workspace_path" ] && [ -d "$workspace_path" ]; then
    path_exists=1
  fi
  sessions_json=$(control_plane_sessions_list_array_json "$workspace_id")
  printf '{"success":true,"api_version":"%s","project":{"id":"%s","name":"%s","path":"%s","path_exists":%s,"sessions":%s}}' \
    "$(json_escape "$(control_plane_api_version)")" \
    "$(json_escape "$workspace_id")" \
    "$(json_escape "$workspace_name")" \
    "$(json_escape "$workspace_path")" \
    "$path_exists" \
    "$sessions_json"
}

control_plane_sessions_list_array_json() {
  workspace_filter=${1:-}
  limit_count=${2:-}
  case "$limit_count" in
    ""|*[!0-9]*)
      limit_count=0
      ;;
  esac
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$workspaces_dir" "$workspace_filter" "$limit_count" <<'PY'
import json
import os
import sys
import time

workspaces_dir = sys.argv[1]
workspace_filter = sys.argv[2] if len(sys.argv) > 2 else ""
try:
    limit_count = int(sys.argv[3]) if len(sys.argv) > 3 else 0
except ValueError:
    limit_count = 0

def read_line(path, default=""):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as handle:
            line = handle.readline()
    except OSError:
        return default
    line = line.rstrip("\r\n")
    return line if line != "" else default

def legacy_queue_status(status):
    return {
        "succeeded": "done",
        "failed": "error",
        "cancelled": "cancelled",
        "awaiting_approval": "awaiting_approval",
        "awaiting_decision": "awaiting_decision",
        "running": "running",
        "finalizing": "running",
        "queued": "queued",
        "dispatching": "queued",
    }.get(status, status)

def progress_label(status, work_owner="queue"):
    if status in ("queued", "dispatching"):
        return "Goal queued" if work_owner == "goal" else "Queued"
    if status in ("running", "finalizing"):
        return "Pursuing goal" if work_owner == "goal" else "Thinking"
    if status == "awaiting_approval":
        return "Waiting for approval"
    if status == "awaiting_decision":
        return "Waiting for decision"
    if status in ("succeeded", "done"):
        return "Done"
    if status in ("failed", "error", "timeout"):
        return "Error"
    if status == "cancelled":
        return "Cancelled"
    return ""

def live_phase_label(status, record):
    if status in ("succeeded", "failed", "cancelled"):
        return ""
    return str(record.get("live_phase_label") or "")

def stale_timeout_seconds():
    try:
        value = int(os.environ.get("ARTIFICER_RUN_LEDGER_STALE_TIMEOUT_SEC", "900"))
    except ValueError:
        value = 900
    return max(value, 1)

def ledger_updated_at_seconds(value):
    try:
        parsed = int(str(value or "").strip())
    except ValueError:
        return None
    if parsed <= 0:
        return 0
    if parsed < 10_000_000_000:
        return parsed
    return parsed / 1000.0

def ledger_file_is_stale(path):
    try:
        modified_at = os.path.getmtime(path)
    except OSError:
        return True
    return time.time() - modified_at > stale_timeout_seconds()

def ledger_record_is_stale(record, path):
    updated_at = ledger_updated_at_seconds(record.get("updated_at"))
    if updated_at is not None:
        return time.time() - updated_at > stale_timeout_seconds()
    return ledger_file_is_stale(path)

def recover_stale_ledger_if_needed(record, path):
    status = str(record.get("status") or "")
    if status not in ("running", "finalizing"):
        return record
    if not ledger_record_is_stale(record, path):
        return record
    recovered = dict(record)
    recovered["status"] = "failed"
    recovered["failure_kind"] = "stale-state"
    recovered["live_phase_label"] = ""
    recovered["updated_at"] = str(int(time.time() * 1000))
    try:
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(recovered, handle, separators=(",", ":"))
            handle.write("\n")
        events_path = os.path.join(os.path.dirname(path), "events.jsonl")
        event = dict(recovered)
        event["event"] = "recovered-stale"
        with open(events_path, "a", encoding="utf-8") as handle:
            json.dump(event, handle, separators=(",", ":"))
            handle.write("\n")
    except OSError:
        pass
    return recovered

def run_projection(conv_dir):
    current = os.path.join(conv_dir, "run-ledger", "current.json")
    try:
        with open(current, "r", encoding="utf-8") as handle:
            record = json.load(handle)
    except (OSError, ValueError, TypeError):
        return None
    status = str(record.get("status") or "")
    run_id = str(record.get("run_id") or "")
    queue_item_id = str(record.get("queue_item_id") or "")
    work_owner = str(record.get("work_owner") or "queue")
    if not run_id:
        return None
    record = recover_stale_ledger_if_needed(record, current)
    status = str(record.get("status") or "")
    work_owner = str(record.get("work_owner") or work_owner or "queue")
    pending = 1 if status in ("queued", "dispatching") else 0
    running = 1 if status in ("running", "finalizing") else 0
    done = 1 if status == "succeeded" else 0
    if status not in (
        "queued",
        "dispatching",
        "running",
        "finalizing",
        "succeeded",
        "failed",
        "cancelled",
        "awaiting_approval",
        "awaiting_decision",
    ):
        return None
    label = progress_label(status, work_owner)
    return {
        "pending": pending,
        "running": running,
        "done": done,
        "first_id": queue_item_id if pending or running else "",
        "last_status": legacy_queue_status(status),
        "status": status,
        "work_owner": work_owner,
        "progress_label": label,
        "live_phase_label": live_phase_label(status, record),
        "failure_kind": str(record.get("failure_kind") or ""),
        "active_run_id": run_id if pending or running else "",
        "present": True,
    }

def queue_summary(conv_dir):
    projection = run_projection(conv_dir)
    if projection:
        return projection
    queue_dir = os.path.join(conv_dir, "queue")
    last_status = read_line(os.path.join(queue_dir, "last_status"), "")
    first_id = read_line(os.path.join(queue_dir, "running.id"), "")
    running_file = os.path.join(queue_dir, "running.txt")
    running = 1 if first_id else 0
    if not running:
        try:
            running = 1 if os.path.getsize(running_file) > 0 else 0
        except OSError:
            running = 0
    done = 1 if running == 0 and last_status == "done" else 0
    return {
        "pending": 0,
        "running": running,
        "done": done,
        "first_id": first_id,
        "last_status": last_status,
        "work_owner": "queue",
        "progress_label": progress_label(last_status),
    }

sessions = []
try:
    workspace_names = sorted(os.listdir(workspaces_dir))
except OSError:
    workspace_names = []

for workspace_id in workspace_names:
    if workspace_filter and workspace_id != workspace_filter:
        continue
    ws_dir = os.path.join(workspaces_dir, workspace_id)
    if not os.path.isdir(ws_dir):
        continue
    conv_parent = os.path.join(ws_dir, "conversations")
    try:
        conversation_ids = sorted(os.listdir(conv_parent))
    except OSError:
        continue
    for conversation_id in conversation_ids:
        conv_dir = os.path.join(conv_parent, conversation_id)
        if not os.path.isdir(conv_dir):
            continue
        sessions.append({
            "id": conversation_id,
            "workspace_id": workspace_id,
            "title": read_line(os.path.join(conv_dir, "title"), "Conversation"),
            "model": read_line(os.path.join(conv_dir, "model"), ""),
            "created": read_line(os.path.join(conv_dir, "created"), "0"),
            "updated": read_line(os.path.join(conv_dir, "updated"), "0"),
            "queue": queue_summary(conv_dir),
        })
        if limit_count > 0 and len(sessions) >= limit_count:
            print(json.dumps(sessions, separators=(",", ":")))
            raise SystemExit(0)

print(json.dumps(sessions, separators=(",", ":")))
PY
    return 0
  fi

  printf '['
  first=1
  emitted_count=0
  for ws_dir in "$workspaces_dir"/*; do
    [ -d "$ws_dir" ] || continue
    workspace_id=$(basename "$ws_dir")
    if [ -n "$workspace_filter" ] && [ "$workspace_id" != "$workspace_filter" ]; then
      continue
    fi
    conv_parent="$ws_dir/conversations"
    [ -d "$conv_parent" ] || continue
    for conv_dir in "$conv_parent"/*; do
      [ -d "$conv_dir" ] || continue
      conversation_id=$(basename "$conv_dir")
      session_json=$(control_plane_session_summary_json "$workspace_id" "$conversation_id" || true)
      [ -n "$session_json" ] || continue
      if [ "$first" -eq 0 ]; then
        printf ','
      fi
      first=0
      printf '%s' "$session_json"
      emitted_count=$((emitted_count + 1))
      if [ "$limit_count" -gt 0 ] && [ "$emitted_count" -ge "$limit_count" ]; then
        break 2
      fi
    done
  done
  printf ']'
}

control_plane_sessions_list_json() {
  workspace_filter=${1:-}
  limit_count=${2:-}
  printf '{"success":true,"api_version":"%s","sessions":%s}' \
    "$(json_escape "$(control_plane_api_version)")" \
    "$(control_plane_sessions_list_array_json "$workspace_filter" "$limit_count")"
}

control_plane_attention_list_json() {
  printf '{"success":true,"api_version":"%s","items":[' "$(json_escape "$(control_plane_api_version)")"
  first=1
  for ws_dir in "$workspaces_dir"/*; do
    [ -d "$ws_dir" ] || continue
    workspace_id=$(basename "$ws_dir")
    workspace_name=$(read_file_line "$ws_dir/name" "$workspace_id")
    conv_parent="$ws_dir/conversations"
    [ -d "$conv_parent" ] || continue
    for conv_dir in "$conv_parent"/*; do
      [ -d "$conv_dir" ] || continue
      conversation_id=$(basename "$conv_dir")
      title=$(read_file_line "$conv_dir/title" "Conversation")
      decision_request_json=$(decision_request_json_for_conversation "$conv_dir")
      approval_request_json=$(approval_request_json_for_conversation "$conv_dir")
      case "$decision_request_json" in
        null|'')
          ;;
        *)
          if [ "$first" -eq 0 ]; then printf ','; fi
          first=0
          printf '{"kind":"decision","workspace_id":"%s","workspace_name":"%s","conversation_id":"%s","session_title":"%s","request":%s}' \
            "$(json_escape "$workspace_id")" "$(json_escape "$workspace_name")" "$(json_escape "$conversation_id")" "$(json_escape "$title")" "$decision_request_json"
          ;;
      esac
      case "$approval_request_json" in
        null|'')
          ;;
        *)
          if [ "$first" -eq 0 ]; then printf ','; fi
          first=0
          printf '{"kind":"approval","workspace_id":"%s","workspace_name":"%s","conversation_id":"%s","session_title":"%s","request":%s}' \
            "$(json_escape "$workspace_id")" "$(json_escape "$workspace_name")" "$(json_escape "$conversation_id")" "$(json_escape "$title")" "$approval_request_json"
          ;;
      esac
    done
  done
  printf ']}'
}

control_plane_health_json() {
  models_raw=$(list_models_raw)
  model_count=0
  if [ -n "$(trim "$models_raw")" ]; then
    model_count=$(printf '%s\n' "$models_raw" | sed '/^[[:space:]]*$/d' | wc -l | tr -d ' ')
  fi
  lsp_support=0
  if [ -x "$ARTIFICER_SCRIPT_DIR/../scripts/artificer-lsp-probe.py" ]; then
    lsp_support=1
  fi
  runtime_client_path="$ARTIFICER_SCRIPT_DIR/../scripts/artificer-runtime-client"
  runtime_client_exists=0
  if [ -x "$runtime_client_path" ]; then
    runtime_client_exists=1
  fi
  governed_work_json=$(governed_kernel_status_json)
  printf '{"success":true,"api_version":"%s","runtime":{"api_script":"%s","runtime_client":"%s","runtime_client_exists":%s,"default_model":"%s","installed_model_count":%s,"lsp_probe_available":%s,"governed_work":%s}}' \
    "$(json_escape "$(control_plane_api_version)")" \
    "$(json_escape "$ARTIFICER_API_SCRIPT")" \
    "$(json_escape "$runtime_client_path")" \
    "$runtime_client_exists" \
    "$(json_escape "$(default_model)")" \
    "$model_count" \
    "$lsp_support" \
    "$governed_work_json"
}

control_plane_describe_json() {
  printf '{"success":true,"api_version":"%s","resources":[' "$(json_escape "$(control_plane_api_version)")"
  printf '{"name":"projects","action":"control_plane_projects","operations":["list","get","add","rename","delete"]},'
  printf '{"name":"sessions","action":"control_plane_sessions","operations":["list","get","create","archive","message","run-next","events","stream"]},'
  printf '{"name":"attention","action":"control_plane_attention","operations":["list","approval-answer","decision-answer"]},'
  printf '{"name":"automations","action":"control_plane_automations","operations":["list","get","upsert","toggle","run-now","delete"]},'
  printf '{"name":"self_actuation","action":"control_plane_self_actuation","operations":["preview","apply","policy-get","policy-set","audit"]},'
  printf '{"name":"health","action":"control_plane_health","operations":["get"]},'
  printf '{"name":"code_context","action":"control_plane_code_context","operations":["file"]}'
  printf '],"embedding":{"client_script":"%s","transport":"local-cgi-json","streaming":"polling","approval_workflow":"durable-session-attention"}}' \
    "$(json_escape "$ARTIFICER_SCRIPT_DIR/../scripts/artificer-runtime-client")"
}
