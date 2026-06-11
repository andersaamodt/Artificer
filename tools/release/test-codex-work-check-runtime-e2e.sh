#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
api_path="$repo_root/hosted-web/cgi/artificer-api"
client="$repo_root/hosted-web/scripts/artificer-runtime-client"
wizardry_dir_real=${WIZARDRY_DIR:-$HOME/.wizardry}
mock_ollama="$repo_root/hosted-web/tests/fixtures/mock-ollama-server.py"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

json_get() {
  payload=$1
  query=$2
  printf '%s' "$payload" | jq -r "$query"
}

json_has() {
  payload=$1
  query=$2
  if printf '%s' "$payload" | jq -e "$query" >/dev/null; then
    return 0
  fi
  return 1
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-codex-work-check-runtime.XXXXXX")
isolated_home="$tmp_root/home"
data_home="$tmp_root/data"
state_home="$tmp_root/state"
workspace_root="$tmp_root/workspace"
bin_dir="$tmp_root/bin"
kernel_source="$tmp_root/governed-kernel-source"
ollama_log="$tmp_root/mock-ollama.log"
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

codex_work_check_command="/usr/bin/printf %s {\"status\":\"failed\",\"summary\":\"stub-runtime-review\",\"findings\":[\"runtime-checker\"],\"upgrade\":{\"title\":\"Strengthen_output_acceptance_gating\",\"rationale\":\"runtime_backstop\",\"proposed_change\":\"Add_general_acceptance_gate\",\"scope\":\"verification\",\"risk_level\":\"medium\"}}"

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

client_capture() {
  output_file=$1
  shift
  timeout_bin=""
  if command -v gtimeout >/dev/null 2>&1; then
    timeout_bin=$(command -v gtimeout)
  elif command -v timeout >/dev/null 2>&1; then
    timeout_bin=$(command -v timeout)
  fi
  if [ -n "$timeout_bin" ]; then
    PATH="$bin_dir:$PATH" \
    OLLAMA_HOST="$ollama_host" \
    ARTIFICER_API_SCRIPT="$api_path" \
    ARTIFICER_CODEX_WORK_CHECK_COMMAND="$codex_work_check_command" \
    WIZARDRY_DIR="$wizardry_dir_real" \
    HOME="$isolated_home" \
    XDG_DATA_HOME="$data_home" \
    XDG_STATE_HOME="$state_home" \
    ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
    ARTIFICER_STATE_ROOT="$state_home/artificer" \
    "$timeout_bin" 75s sh "$client" "$@" >"$output_file"
    return $?
  fi
  PATH="$bin_dir:$PATH" \
  OLLAMA_HOST="$ollama_host" \
  ARTIFICER_API_SCRIPT="$api_path" \
  ARTIFICER_CODEX_WORK_CHECK_COMMAND="$codex_work_check_command" \
  WIZARDRY_DIR="$wizardry_dir_real" \
  HOME="$isolated_home" \
  XDG_DATA_HOME="$data_home" \
  XDG_STATE_HOME="$state_home" \
  ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
  ARTIFICER_STATE_ROOT="$state_home/artificer" \
  sh "$client" "$@" >"$output_file"
}

call_action_post() {
  action_name=$1
  shift
  body="action=$action_name"
  while [ "$#" -gt 0 ]; do
    key=$1
    value=$2
    shift 2
    body="${body}&${key}=${value}"
  done
  content_length=$(printf '%s' "$body" | wc -c | tr -d ' ')
  response_file=$(mktemp)
  printf '%s' "$body" | \
    REQUEST_METHOD=POST \
    CONTENT_TYPE='application/x-www-form-urlencoded' \
    CONTENT_LENGTH="$content_length" \
    PATH="$bin_dir:$PATH" \
    OLLAMA_HOST="$ollama_host" \
    ARTIFICER_CODEX_WORK_CHECK_COMMAND="$codex_work_check_command" \
    WIZARDRY_DIR="$wizardry_dir_real" \
    HOME="$isolated_home" \
    XDG_DATA_HOME="$data_home" \
    XDG_STATE_HOME="$state_home" \
    ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
    ARTIFICER_STATE_ROOT="$state_home/artificer" \
    sh "$api_path" >"$response_file" 2>&1 || true
  payload=$(awk '
    BEGIN { body = 0 }
    {
      line = $0
      sub(/\r$/, "", line)
      if (body == 1) { print line; next }
      if (line == "") body = 1
    }
  ' < "$response_file")
  rm -f "$response_file"
  printf '%s\n' "$payload"
}

settings_json=$(call_action_post self_improve_run_options_set codex_work_check_enabled 1 source_papers 0 source_web 0 source_runtime 1 source_repo 1 source_platform 0)
[ "$(json_get "$settings_json" '.success')" = "true" ] || fail "failed to enable codex work check"
[ "$(json_get "$settings_json" '.run_options.codex_work_check_enabled')" = "true" ] || fail "codex work check should persist as enabled"

project_json_file=$(mktemp)
client_capture "$project_json_file" project add --path "$workspace_root" --name "Codex Work Check Runtime"
project_json=$(cat "$project_json_file")
rm -f "$project_json_file"
[ "$(json_get "$project_json" '.success')" = "true" ] || fail "project add failed"
workspace_id=$(json_get "$project_json" '.workspace.id // ""')
[ -n "$workspace_id" ] || fail "missing workspace id"

session_json_file=$(mktemp)
client_capture "$session_json_file" session create --workspace-id "$workspace_id" --title "Runtime Codex Work Check" --model "stub-model:latest"
session_json=$(cat "$session_json_file")
rm -f "$session_json_file"
[ "$(json_get "$session_json" '.success')" = "true" ] || fail "session create failed"
conversation_id=$(json_get "$session_json" '.session.id // ""')
[ -n "$conversation_id" ] || fail "missing conversation id"

message_json_file=$(mktemp)
client_capture "$message_json_file" session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "Give me five names for a tiny moonlit bookstore." \
  --run-mode auto \
  --compute-budget quick \
  --reasoning-effort medium \
  --command-exec-mode all \
  --permission-mode workspace-write
message_json=$(cat "$message_json_file")
rm -f "$message_json_file"
[ "$(json_get "$message_json" '.success')" = "true" ] || fail "session message failed"

run_next_json_file=$(mktemp)
client_capture "$run_next_json_file" session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --stream-session "codex-work-check-runtime"
run_next_json=$(cat "$run_next_json_file")
rm -f "$run_next_json_file"
[ "$(json_get "$run_next_json" '.success')" = "true" ] || fail "session run-next failed"
[ "$(json_get "$run_next_json" '.session.queue.last_status // ""')" = "done" ] || fail "runtime codex work check run should complete"

events_json_file=$(mktemp)
client_capture "$events_json_file" session events --workspace-id "$workspace_id" --conversation-id "$conversation_id"
events_json=$(cat "$events_json_file")
rm -f "$events_json_file"
json_has "$events_json" '.trace.events | length >= 1' || fail "run event missing"
[ "$(json_get "$events_json" '.trace.events[-1].codex_work_check.status // ""')" = "failed" ] || fail "codex work check status should persist on latest run event"
[ "$(json_get "$events_json" '.trace.events[-1].codex_work_check.reviewer // ""')" = "codex" ] || fail "codex reviewer should persist on latest run event"
[ "$(json_get "$events_json" '.trace.events[-1].codex_work_check.upgrade.title // ""')" = "Strengthen_output_acceptance_gating" ] || fail "upgrade title should persist on latest run event"
report_path=$(json_get "$events_json" '.trace.events[-1].codex_work_check.report_path // ""')
[ -n "$report_path" ] || fail "report path should persist on latest run event"
[ -f "$report_path" ] || fail "codex work check report file should exist"

stream_json_file=$(mktemp)
client_capture "$stream_json_file" session stream --workspace-id "$workspace_id" --conversation-id "$conversation_id" --stream-session "codex-work-check-runtime" --offset 0
stream_json=$(cat "$stream_json_file")
rm -f "$stream_json_file"
json_has "$stream_json" '.delta | contains("Codex work check: preparing report.")' || fail "stream should show codex check preparation"
json_has "$stream_json" '.delta | contains("Codex work check: failed.")' || fail "stream should show codex check status"

printf '%s\n' "ok codex work check runtime e2e: run-next persists codex verdicts, report paths, upgrade proposals, and stream lifecycle text"
