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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-good-citizen-full-app.XXXXXX")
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

cat > "$workspace_root/SPEC.md" <<'EOF'
- Good Citizen is an obligation atlas.
- Good Citizen helps citizens see the obligations, permissions, deadlines, risks, burdens, and coercive pathways acting on them across jurisdictions, domains, and voluntary commitments.
- Good Citizen should support Android and iPhone native mobile output.
- Good Citizen should model entities, relationships, roles, obligations, realms, statuses, risk, burden, confidence, legibility, procedures, reports, deadlines, source inspection, challenge paths, privacy modes, and purge controls.
- The atlas stays on the user's device unless the user chooses otherwise.
EOF

(cd "$workspace_root" && git init >/dev/null && git config user.email artificer-test@example.invalid && git config user.name "Artificer Test" && git add SPEC.md && git commit -m "Add spec" >/dev/null)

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

project_json=$(run_client project add --path "$workspace_root" --name "Good Citizen Full App")
[ "$(json_query "$project_json" 'data.get("success")')" = "true" ] || fail "project add failed"
workspace_id=$(json_query "$project_json" '((data.get("workspace") or {}).get("id") or "")')
[ -n "$workspace_id" ] || fail "missing workspace id"

session_json=$(run_client session create --workspace-id "$workspace_id" --title "Good Citizen Full App" --model "stub-model:latest")
[ "$(json_query "$session_json" 'data.get("success")')" = "true" ] || fail "session create failed"
conversation_id=$(json_query "$session_json" '((data.get("session") or {}).get("id") or "")')
[ -n "$conversation_id" ] || fail "missing conversation id"

message_json=$(run_client session message \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --prompt "Build Good Citizen in this repo to the spec in SPEC.md as a wizardry native mobile app for Android and iPhone. Implement the real product, not just schema or scaffolding. Work through concrete product slices until you reach the deepest honestly verifiable completion, and make the remaining gaps precise." \
  --run-mode programming \
  --compute-budget until-complete \
  --command-exec-mode all \
  --permission-mode workspace-write)
[ "$(json_query "$message_json" 'data.get("success")')" = "true" ] || fail "session message failed"

run_next_json=$(run_client session run-next \
  --workspace-id "$workspace_id" \
  --conversation-id "$conversation_id" \
  --stream-session "good-citizen-full-app")
[ "$(json_query "$run_next_json" 'data.get("success")')" = "true" ] || fail "session run-next failed"
[ "$(json_query "$run_next_json" '((data.get("run") or {}).get("success"))')" = "true" ] || fail "run payload should succeed"
[ "$(json_query "$run_next_json" '((data.get("session") or {}).get("queue") or {}).get("last_status")')" = "done" ] || fail "run-next should finish done"
[ "$(json_query "$run_next_json" 'data.get("stream_session")')" = "good-citizen-full-app" ] || fail "run-next should preserve stream session id"

assistant_text=$(json_query "$run_next_json" '((((data.get("session") or {}).get("messages") or [{}])[-1]).get("content") or "")')
printf '%s' "$assistant_text" | grep -F 'Outcome: Verified a governed native mobile runtime-shell layer' >/dev/null 2>&1 || {
  printf '%s\n' "$assistant_text" >&2
  fail "assistant output should report the runtime-shell frontier for the broad full-app prompt"
}
if printf '%s' "$assistant_text" | grep -F 'Outcome: Verified the source-backed native mobile scaffold' >/dev/null 2>&1; then
  fail "assistant output should not stop at scaffold-only completion for the broad full-app prompt"
fi

for required_path in \
  data/app-depth-contract.json \
  data/runtime-state-contract.json \
  data/source-catalog-contract.json \
  data/build-evidence-contract.json \
  data/runtime-shell-contract.json \
  docs/spec-coverage.md \
  scripts/render-mobile.sh \
  scripts/validate.sh \
  scripts/verify-runtime-contract.sh \
  scripts/verify-source-catalogs.sh \
  scripts/verify-build-contract.sh \
  scripts/collect-build-smoke.sh \
  scripts/verify-build-smoke.sh \
  scripts/render-runtime-shell.sh \
  scripts/verify-runtime-shell.sh \
  generated/mobile/ios/Host/AtlasRuntimeStore.swift \
  generated/mobile/ios/Host/ContentView.swift
do
  [ -f "$workspace_root/$required_path" ] || fail "missing required full-app artifact: $required_path"
done

app_id=$(python3 - <<'PY' "$workspace_root/app-blueprint/mobile.ir.yaml"
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as fh:
    payload = json.load(fh)
print(payload["app"]["id"])
PY
)
android_pkg_dir=$(printf 'app.generated.%s' "$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')" | tr '.' '/')
for android_required in \
  "generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java" \
  "generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasActivity.kt" \
  "generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasRuntimeStore.java" \
  "generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasRuntimeSnapshot.java"
do
  [ -f "$workspace_root/$android_required" ] || fail "missing required Android artifact: $android_required"
done

(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/render-mobile.sh >/dev/null) || fail "render-mobile should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/verify-runtime-contract.sh >/dev/null) || fail "verify-runtime-contract should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/verify-source-catalogs.sh >/dev/null) || fail "verify-source-catalogs should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/verify-build-contract.sh >/dev/null) || fail "verify-build-contract should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/collect-build-smoke.sh >/dev/null) || fail "collect-build-smoke should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/verify-build-smoke.sh >/dev/null) || fail "verify-build-smoke should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/render-runtime-shell.sh >/dev/null) || fail "render-runtime-shell should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/verify-runtime-shell.sh >/dev/null) || fail "verify-runtime-shell should pass under restricted PATH"
(cd "$workspace_root" && env -i HOME="$HOME" PATH='' /bin/sh scripts/validate.sh >/dev/null) || fail "validate should pass under restricted PATH"

events_json=$(run_client session events --workspace-id "$workspace_id" --conversation-id "$conversation_id")
[ "$(json_query "$events_json" 'len(((data.get("trace") or {}).get("events") or [])) >= 1')" = "true" ] || fail "run event missing"
[ "$(json_query "$events_json" '"preparing governed native-mobile runtime shell." in ((((data.get("trace") or {}).get("events") or [{}])[-1]).get("stream_text") or "")')" = "true" ] || fail "run trace should include runtime-shell progression"

printf '%s\n' "ok control-plane Good Citizen full-app runtime: broad until-complete programming runs reach the governed runtime-shell frontier instead of stopping at scaffold"
