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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-governed-general-chat.XXXXXX")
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

run_client_capture() {
  output_file=$1
  shift
  PATH="$bin_dir:$PATH" \
  OLLAMA_HOST="$ollama_host" \
  ARTIFICER_API_SCRIPT="$api_path" \
  WIZARDRY_DIR="$wizardry_dir_real" \
  HOME="$isolated_home" \
  XDG_DATA_HOME="$data_home" \
  XDG_STATE_HOME="$state_home" \
  ARTIFICER_DATA_ROOT="$data_home/artificer-site" \
  ARTIFICER_STATE_ROOT="$state_home/artificer" \
  python3 - "$output_file" "$client" "$@" <<'PY'
import os
import signal
import subprocess
import sys

output_file = sys.argv[1]
client = sys.argv[2]
args = sys.argv[3:]
timeout = int(os.environ.get("ARTIFICER_TEST_COMMAND_TIMEOUT_SEC", "75"))

with open(output_file, "wb") as out:
    proc = subprocess.Popen(
        ["sh", client, *args],
        stdout=out,
        stderr=subprocess.PIPE,
        start_new_session=True,
        env=os.environ.copy(),
    )
    try:
        _, stderr = proc.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(proc.pid, signal.SIGTERM)
        try:
            _, stderr = proc.communicate(timeout=3)
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid, signal.SIGKILL)
            _, stderr = proc.communicate()
        sys.stderr.write(
            "runtime client timed out after "
            + str(timeout)
            + " seconds: "
            + " ".join(args)
            + "\n"
        )
        if stderr:
            sys.stderr.buffer.write(stderr)
        sys.exit(124)
    if stderr:
        sys.stderr.buffer.write(stderr)
    sys.exit(proc.returncode)
PY
}

run_prompt_case() {
  title=$1
  prompt=$2
  expected_text=$3
  banned_text=$4
  stream_id=$5

  case_workspace_root="$workspace_root/$(printf '%s' "$stream_id" | tr -c '[:alnum:]-' '-')"
  mkdir -p "$case_workspace_root"
  project_json_file=$(mktemp)
  run_client_capture "$project_json_file" project add --path "$case_workspace_root" --name "$title"
  project_json=$(cat "$project_json_file")
  rm -f "$project_json_file"
  [ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed for $title"
  workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
  [ -n "$workspace_id" ] || fail "missing workspace id for $title"

  session_json_file=$(mktemp)
  run_client_capture "$session_json_file" session create --workspace-id "$workspace_id" --title "$title" --model "stub-model:latest"
  session_json=$(cat "$session_json_file")
  rm -f "$session_json_file"
  [ "$(json_query "$session_json" 'data.get("success")')" = "true" ] || fail "session create failed for $title"
  conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
  [ -n "$conversation_id" ] || fail "missing conversation id for $title"

  message_json_file=$(mktemp)
  run_client_capture "$message_json_file" session message \
    --workspace-id "$workspace_id" \
    --conversation-id "$conversation_id" \
    --prompt "$prompt" \
    --run-mode auto \
    --compute-budget quick \
    --reasoning-effort medium \
    --command-exec-mode all \
    --permission-mode workspace-write
  message_json=$(cat "$message_json_file")
  rm -f "$message_json_file"
  [ "$(json_query "$message_json" 'data.get("success")')" = "true" ] || fail "session message failed for $title"

  run_next_json_file=$(mktemp)
  run_client_capture "$run_next_json_file" session run-next \
    --workspace-id "$workspace_id" \
    --conversation-id "$conversation_id" \
    --stream-session "$stream_id"
  run_next_json=$(cat "$run_next_json_file")
  rm -f "$run_next_json_file"
  [ "$(json_query "$run_next_json" 'data.get("success")')" = "true" ] || fail "session run-next failed for $title"
  [ "$(json_query "$run_next_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "done" ] || fail "general chat run should complete for $title"

  assistant_text=$(json_query "$run_next_json" '((((data.get("session") or {}).get("messages") or [{}])[-1]).get("content") or "")')
  printf '%s' "$assistant_text" | grep -F "$expected_text" >/dev/null 2>&1 || fail "assistant output missing expected text for $title"
  if [ -n "$banned_text" ] && printf '%s' "$assistant_text" | grep -F "$banned_text" >/dev/null 2>&1; then
    fail "assistant output leaked banned contract text for $title"
  fi

  stream_json_file=$(mktemp)
  run_client_capture "$stream_json_file" session stream --workspace-id "$workspace_id" --conversation-id "$conversation_id" --stream-session "$stream_id" --offset 0
  stream_json=$(cat "$stream_json_file")
  rm -f "$stream_json_file"
  [ "$(json_query "$stream_json" '"Governed Work Kernel preflight passed." in ((data.get("delta") or ""))')" = "true" ] || fail "governed preflight missing from stream for $title"

  events_json_file=$(mktemp)
  run_client_capture "$events_json_file" session events --workspace-id "$workspace_id" --conversation-id "$conversation_id"
  events_json=$(cat "$events_json_file")
  rm -f "$events_json_file"
  [ "$(json_query "$events_json" 'len(((data.get("trace") or {}).get("events") or [])) >= 1')" = "true" ] || fail "run event missing for $title"
  [ "$(json_query "$events_json" '(((data.get("trace") or {}).get("events") or [{}])[-1]).get("status", "")')" = "done" ] || fail "latest run event should finish done for $title"
}

run_prompt_case \
  "Story Prompt" \
  "Tell me a five-part story where each part takes a mysterious object and transforms it into the mysterious object which is featured in the next part." \
  "Part 1:" \
  "Outcome:" \
  "story-auto"

run_prompt_case \
  "Poem Prompt" \
  "Give me a six-line poem about a lighthouse at the end of summer." \
  "The lighthouse keeps one late gold eye on the bay." \
  "Verification Evidence:" \
  "poem-auto"

run_prompt_case \
  "Tides Prompt" \
  "Explain why tides happen in three sentences." \
  "Moon's gravity" \
  "Verification Evidence:" \
  "tides-auto"

run_prompt_case \
  "Bookstore Prompt" \
  "Give me five names for a tiny moonlit bookstore." \
  "Moonleaf Books" \
  "Next Improvement:" \
  "bookstore-auto"

run_prompt_case \
  "One Sentence Identity Prompt" \
  "Reply with one friendly sentence explaining what you are." \
  "Artificer" \
  "Decision:" \
  "identity-one-sentence-auto"

followup_workspace_root="$workspace_root/story-followup"
mkdir -p "$followup_workspace_root"
project_json_file=$(mktemp)
run_client_capture "$project_json_file" project add --path "$followup_workspace_root" --name "Story Followup"
project_json=$(cat "$project_json_file")
rm -f "$project_json_file"
[ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed for story followup"
workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
[ -n "$workspace_id" ] || fail "missing workspace id for story followup"

session_json_file=$(mktemp)
run_client_capture "$session_json_file" session create --workspace-id "$workspace_id" --title "Story Followup" --model "stub-model:latest"
session_json=$(cat "$session_json_file")
rm -f "$session_json_file"
[ "$(json_query "$session_json" 'data.get("success")')" = "true" ] || fail "session create failed for story followup"
conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$conversation_id" ] || fail "missing conversation id for story followup"

first_message_json_file=$(mktemp)
run_client_capture "$first_message_json_file" session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "Tell me a five-part story where each part takes a mysterious object and transforms it into the mysterious object which is featured in the next part." \
  --run-mode auto \
  --compute-budget quick \
  --reasoning-effort medium \
  --command-exec-mode all \
  --permission-mode workspace-write
first_message_json=$(cat "$first_message_json_file")
rm -f "$first_message_json_file"
[ "$(json_query "$first_message_json" 'data.get("success")')" = "true" ] || fail "first story message failed"

first_run_json_file=$(mktemp)
run_client_capture "$first_run_json_file" session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --stream-session "story-followup-1"
first_run_json=$(cat "$first_run_json_file")
rm -f "$first_run_json_file"
[ "$(json_query "$first_run_json" 'data.get("success")')" = "true" ] || fail "first story run failed"
[ "$(json_query "$first_run_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "done" ] || fail "first story run should complete"

second_message_json_file=$(mktemp)
run_client_capture "$second_message_json_file" session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "No, make it stranger and give each part a title." \
  --run-mode auto \
  --compute-budget quick \
  --reasoning-effort medium \
  --command-exec-mode all \
  --permission-mode workspace-write
second_message_json=$(cat "$second_message_json_file")
rm -f "$second_message_json_file"
[ "$(json_query "$second_message_json" 'data.get("success")')" = "true" ] || fail "story followup message failed"

second_run_json_file=$(mktemp)
run_client_capture "$second_run_json_file" session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --stream-session "story-followup-2"
second_run_json=$(cat "$second_run_json_file")
rm -f "$second_run_json_file"
[ "$(json_query "$second_run_json" 'data.get("success")')" = "true" ] || fail "story followup run failed"
[ "$(json_query "$second_run_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "done" ] || fail "story followup run should complete"
[ "$(json_query "$second_run_json" '"Part I: The Glass Key" in ((((data.get("session") or {}).get("messages") or [{}])[-1]).get("content") or "")')" = "true" ] || fail "story followup should preserve conversational creative continuity"
[ "$(json_query "$second_run_json" '"Outcome:" in ((((data.get("session") or {}).get("messages") or [{}])[-1]).get("content") or "")')" = "false" ] || fail "story followup should not leak contract headings"

record_count=$(find "$state_home/artificer/governed-work" -type f -name final-state.json | wc -l | tr -d '[:space:]')
case "$record_count" in
  ""|*[!0-9]*) record_count=0 ;;
esac
[ "$record_count" -ge 5 ] || fail "general chat panel should finalize governed records"

printf '%s\n' "ok control-plane governed general chat runtime: creative and general chat prompts stay on a governed path without leaking controller contracts"
