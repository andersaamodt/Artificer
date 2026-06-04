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
value = eval(query, {"__builtins__": {"int": int, "len": len}}, {"data": payload})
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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-governed-general-reasoning.XXXXXX")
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
  check|test|cargo)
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

project_json=$(run_client project add --path "$workspace_root" --name "Governed General Reasoning")
[ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed"
workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
[ -n "$workspace_id" ] || fail "missing workspace id"

session_json=$(run_client session create --workspace-id "$workspace_id" --title "Governed General Reasoning" --model "stub-model:latest")
[ "$(json_query "$session_json" 'data.get("success")')" = "true" ] || fail "session create failed"
conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$conversation_id" ] || fail "missing conversation id"

message_json=$(run_client session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "Compare the options and recommend the lower-risk reversible step." \
  --run-mode chat \
  --compute-budget quick \
  --reasoning-effort medium \
  --command-exec-mode all \
  --permission-mode workspace-write)
[ "$(json_query "$message_json" 'data.get("success")')" = "true" ] || fail "session message failed"

run_next_json=$(run_client session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --stream-session "governed-general")
[ "$(json_query "$run_next_json" 'data.get("success")')" = "true" ] || fail "session run-next failed"
[ "$(json_query "$run_next_json" '((data.get("run") or {}).get("success"))')" = "true" ] || fail "nested run payload should succeed"
[ "$(json_query "$run_next_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "done" ] || fail "general reasoning run should complete"
[ "$(json_query "$run_next_json" '"lower-risk reversible step" in ((((data.get("session") or {}).get("messages") or [{}])[-1]).get("content") or "")')" = "true" ] || fail "assistant output should come from general reasoning branch"

stream_json=$(run_client session stream --workspace-id "$workspace_id" --conversation-id "$conversation_id" --stream-session "governed-general" --offset 0)
[ "$(json_query "$stream_json" '"Governed Work Kernel preflight passed." in ((data.get("delta") or ""))')" = "true" ] || fail "general reasoning stream should expose governed preflight"

governed_root="$state_home/artificer/governed-work"
[ -d "$governed_root" ] || fail "governed work root should be created during general reasoning run"
record_dir=$(find "$governed_root" -type f -name final-state.json -print | sed -n '1p' | xargs dirname)
[ -n "$record_dir" ] || fail "general reasoning run should finalize a governed record"
[ -f "$record_dir/markers/phase-understand" ] || fail "governed record should mark reasoning intake"
[ -f "$record_dir/markers/phase-transform" ] || fail "governed record should mark reasoning transform"
[ -f "$record_dir/markers/phase-validate" ] || fail "governed record should mark reasoning validation"
[ -f "$record_dir/reasoning.ndjson" ] || fail "governed record should persist reasoning transform data"
[ "$(sed -n '1p' "$record_dir/run-mode.txt")" = "chat" ] || fail "governed record should preserve general run mode"
[ "$(python3 - <<'PY' "$record_dir/final-state.json"
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as fh:
    payload = json.load(fh)
print(payload.get("status", ""))
print(int(payload.get("reasoning_ok", "0") or 0) >= 1)
print((payload.get("kernel") or {}).get("required_for_reasoning") is True)
PY
)" = "done
True
True" ] || fail "governed final state should prove done reasoning through required kernel path"

printf '%s\n' "ok control-plane governed general reasoning runtime: non-programming reasoning runs require, record, validate, and finalize through governed work"
