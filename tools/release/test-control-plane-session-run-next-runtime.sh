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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-control-plane-run-next.XXXXXX")
isolated_home="$tmp_root/home"
data_home="$tmp_root/data"
state_home="$tmp_root/state"
workspace_root="$tmp_root/workspace"
bin_dir="$tmp_root/bin"
kernel_source="$tmp_root/governed-kernel-source"
ollama_log="$tmp_root/mock-ollama.log"
mock_ollama="$repo_root/hosted-web/tests/fixtures/mock-ollama-server.py"
mkdir -p "$isolated_home" "$data_home" "$state_home" "$workspace_root" "$bin_dir" "$kernel_source"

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

ollama_port=$(python3 - <<'PY'
import socket
s = socket.socket()
s.bind(("127.0.0.1", 0))
print(s.getsockname()[1])
s.close()
PY
)
python3 "$mock_ollama" "$ollama_port" >"$ollama_log" 2>&1 &
ollama_pid=$!
ollama_host="http://127.0.0.1:$ollama_port"

cleanup() {
  kill "$ollama_pid" 2>/dev/null || true
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

ollama_ready=0
for _attempt in 1 2 3 4 5 6 7 8 9 10; do
  if curl -fsS "$ollama_host/api/tags" >/dev/null 2>&1; then
    ollama_ready=1
    break
  fi
  sleep 0.2
done
[ "$ollama_ready" = "1" ] || fail "mock ollama server did not start"

run_client() {
  PATH="$bin_dir:$PATH" \
  OLLAMA_HOST="$ollama_host" \
  ARTIFICER_API_SCRIPT="$api_path" \
  WIZARDRY_DIR="$wizardry_dir_real" \
  HOME="$isolated_home" \
  XDG_DATA_HOME="$data_home" \
  XDG_STATE_HOME="$state_home" \
  ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
  ARTIFICER_STATE_ROOT="$state_home/artificer" \
  sh "$client" "$@"
}

project_json=$(run_client project add --path "$workspace_root" --name "Run Next Demo")
[ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed"
workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
[ -n "$workspace_id" ] || fail "missing workspace id"

session_json=$(run_client session create --workspace-id "$workspace_id" --title "Headless Run Next" --model "stub-model:latest")
[ "$(json_query "$session_json" 'data.get("success")')" = "true" ] || fail "session create failed"
conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$conversation_id" ] || fail "missing conversation id"

message_json=$(run_client session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "Create hello.sh that prints Hello, world! and run it." \
  --run-mode programming \
  --compute-budget quick \
  --command-exec-mode all \
  --permission-mode workspace-write)
[ "$(json_query "$message_json" 'data.get("success")')" = "true" ] || fail "session message failed"
[ "$(json_query "$message_json" '((data.get("session") or {}).get("queue") or {}).get("pending")')" = "1" ] || fail "message should queue one pending item"

run_next_json=$(run_client session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --stream-session "headless-smoke")
[ "$(json_query "$run_next_json" 'data.get("success")')" = "true" ] || fail "session run-next failed"
[ "$(json_query "$run_next_json" 'data.get("has_item")')" = "true" ] || fail "session run-next should report dequeued item"
[ "$(json_query "$run_next_json" 'data.get("stream_session")')" = "headless-smoke" ] || fail "session run-next should preserve requested stream session"
[ "$(json_query "$run_next_json" '((data.get("run") or {}).get("success"))')" = "true" ] || fail "nested run payload should succeed"
[ "$(json_query "$run_next_json" '((data.get("session") or {}).get("queue") or {}).get("pending")')" = "0" ] || fail "queue should be drained after run-next"
[ "$(json_query "$run_next_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "done" ] || fail "queue last_status should be done after deterministic run"
[ "$(json_query "$run_next_json" 'len(((data.get("session") or {}).get("messages") or [])) >= 2')" = "true" ] || fail "run-next should append assistant output"
[ "$(json_query "$run_next_json" '"hello.sh" in ((((data.get("session") or {}).get("messages") or [{}])[-1]).get("content") or "") and "Hello, world!" in ((((data.get("session") or {}).get("messages") or [{}])[-1]).get("content") or "")')" = "true" ] || fail "assistant output should summarize hello.sh creation and verified output"
[ -f "$workspace_root/hello.sh" ] || fail "run-next should create hello.sh in workspace"

events_json=$(run_client session events --workspace-id "$workspace_id" --conversation-id "$conversation_id")
[ "$(json_query "$events_json" 'len(((data.get("trace") or {}).get("events") or [])) >= 1')" = "true" ] || fail "run-next should append at least one run event"
[ "$(json_query "$events_json" '"Governed Work Kernel preflight passed." in ((((data.get("trace") or {}).get("events") or [{}])[-1]).get("stream_text") or "")')" = "true" ] || fail "run event trace should retain governed runtime preflight"

stream_json=$(run_client session stream --workspace-id "$workspace_id" --conversation-id "$conversation_id" --stream-session "headless-smoke" --offset 0)
[ "$(json_query "$stream_json" 'data.get("success")')" = "true" ] || fail "stream poll should succeed after run-next"
[ "$(json_query "$stream_json" '"Governed Work Kernel preflight passed." in ((data.get("delta") or ""))')" = "true" ] || fail "stream poll should expose governed preflight output"
[ "$(json_query "$stream_json" '"Run finished." in ((data.get("delta") or ""))')" = "true" ] || fail "stream poll should expose final completion line"

governed_root="$state_home/artificer/governed-work"
[ -d "$governed_root" ] || fail "governed work root should be created during programming run"
record_dir=$(find "$governed_root" -type f -name final-state.json -print | sed -n '1p' | xargs dirname)
[ -n "$record_dir" ] || fail "programming run should finalize a governed work record"
[ -f "$record_dir/markers/phase-design" ] || fail "governed work record should mark design phase"
[ -f "$record_dir/markers/phase-implement" ] || fail "governed work record should mark implement phase"
[ -f "$record_dir/markers/phase-verify" ] || fail "governed work record should mark verify phase"
[ "$(python3 - <<'PY' "$record_dir/final-state.json"
import json, sys
with open(sys.argv[1], 'r', encoding='utf-8') as fh:
    payload = json.load(fh)
print(payload.get("status", ""))
PY
)" = "done" ] || fail "governed work record should finalize with done status"

override_session_json=$(run_client session create --workspace-id "$workspace_id" --title "Run Next Overrides" --model "stub-model:latest")
[ "$(json_query "$override_session_json" 'data.get("success")')" = "true" ] || fail "override session create failed"
override_conversation_id=$(json_query "$override_session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$override_conversation_id" ] || fail "missing override conversation id"
rm -f "$workspace_root/hello.sh"

override_message_json=$(run_client session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$override_conversation_id" \
  --prompt "Create hello.sh that prints Hello, world! and run it.")
[ "$(json_query "$override_message_json" 'data.get("success")')" = "true" ] || fail "override session message failed"

override_run_next_json=$(run_client session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$override_conversation_id" \
  --run-mode programming \
  --compute-budget quick \
  --command-exec-mode all \
  --permission-mode workspace-write \
  --stream-session "headless-override")
[ "$(json_query "$override_run_next_json" 'data.get("success")')" = "true" ] || fail "override run-next failed"
[ "$(json_query "$override_run_next_json" 'data.get("has_item")')" = "true" ] || fail "override run-next should dequeue item"
[ "$(json_query "$override_run_next_json" '((data.get("run") or {}).get("success"))')" = "true" ] || fail "override run payload should succeed"
[ "$(json_query "$override_run_next_json" '"Queue mode lock applied: programming" in ((((((data.get("session") or {}).get("trace") or {}).get("events") or [{}])[-1]).get("stream_text") or ""))')" = "true" ] || fail "run-next override should force programming mode for queued default-mode items"
[ -f "$workspace_root/hello.sh" ] || fail "run-next override should create hello.sh in workspace"

direct_session_json=$(run_client session create --workspace-id "$workspace_id" --title "Run Next Direct Prompt" --model "stub-model:latest")
[ "$(json_query "$direct_session_json" 'data.get("success")')" = "true" ] || fail "direct session create failed"
direct_conversation_id=$(json_query "$direct_session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$direct_conversation_id" ] || fail "missing direct conversation id"
rm -f "$workspace_root/hello.sh"

direct_run_next_json=$(run_client session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$direct_conversation_id" \
  --prompt "Create hello.sh that prints Hello, world! and run it." \
  --run-mode programming \
  --compute-budget quick \
  --command-exec-mode all \
  --permission-mode workspace-write \
  --stream-session "headless-direct")
[ "$(json_query "$direct_run_next_json" 'data.get("success")')" = "true" ] || fail "direct prompt run-next failed"
[ "$(json_query "$direct_run_next_json" 'data.get("has_item")')" = "true" ] || fail "direct prompt run-next should enqueue and dequeue one item"
[ "$(json_query "$direct_run_next_json" '((data.get("run") or {}).get("success"))')" = "true" ] || fail "direct prompt run payload should succeed"
[ "$(json_query "$direct_run_next_json" 'len(((data.get("session") or {}).get("messages") or [])) >= 2')" = "true" ] || fail "direct prompt run-next should append user and assistant messages"
[ -f "$workspace_root/hello.sh" ] || fail "direct prompt run-next should create hello.sh in workspace"

printf '%s\n' "ok control-plane session run-next runtime: headless clients can dequeue, execute, trace, and stream a queued run through the shared backend path"
