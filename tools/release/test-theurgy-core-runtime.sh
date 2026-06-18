#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
. "$repo_root/scripts/artificer-paths.sh"

if ! command -v cargo >/dev/null 2>&1; then
  printf '%s\n' "cargo is required for the theurgy core runtime test" >&2
  exit 1
fi

tmp_state=$(mktemp -d "${TMPDIR:-/tmp}/artificer-core-test.XXXXXX")
trap 'rm -rf "$tmp_state"' EXIT INT TERM
export XDG_STATE_HOME="$tmp_state/xdg-state"
export XDG_CONFIG_HOME="$tmp_state/xdg-config"

command_timeout_sec=${ARTIFICER_TEST_COMMAND_TIMEOUT_SEC:-15}
case "$command_timeout_sec" in
  ''|*[!0-9]*)
    command_timeout_sec=15
    ;;
esac
if [ "$command_timeout_sec" -lt 1 ]; then
  command_timeout_sec=15
fi

run_with_timeout() {
  timeout_seconds=$1
  shift
  python3 - "$timeout_seconds" "$@" <<'PY'
import subprocess
import sys

timeout_seconds = float(sys.argv[1])
argv = sys.argv[2:]
try:
    result = subprocess.run(argv, capture_output=True, text=True, timeout=timeout_seconds)
except subprocess.TimeoutExpired:
    sys.stderr.write(
        "timed out after "
        + str(int(timeout_seconds))
        + "s while running: "
        + " ".join(argv)
        + "\n"
    )
    raise SystemExit(124)

sys.stdout.write(result.stdout)
sys.stderr.write(result.stderr)
raise SystemExit(result.returncode)
PY
}

(
  cd "$repo_root"
  sh "$repo_root/scripts/artificer-cargo" build --bin artificer-core >/dev/null
)

core=$(artificer_core_binary_path debug)
[ -x "$core" ] || {
  printf '%s\n' "missing compiled artificer-core: $core" >&2
  exit 1
}

mkdir -p \
  "$tmp_state/workspaces/ws-1/conversations/conv-1/queue" \
  "$tmp_state/workspaces/ws-2/conversations/conv-2/queue"
printf '%s\n' "Workspace One" > "$tmp_state/workspaces/ws-1/name"
printf '%s\n' "$repo_root" > "$tmp_state/workspaces/ws-1/path"
printf '%s\n' "Conversation One" > "$tmp_state/workspaces/ws-1/conversations/conv-1/title"
printf '%s\n' "qwen3.5:9b" > "$tmp_state/workspaces/ws-1/conversations/conv-1/model"
printf '%s\n' "10" > "$tmp_state/workspaces/ws-1/conversations/conv-1/created"
printf '%s\n' "40" > "$tmp_state/workspaces/ws-1/conversations/conv-1/updated"
printf '%s\n' "done" > "$tmp_state/workspaces/ws-1/conversations/conv-1/queue/last_status"
printf '%s\n' "Workspace Two" > "$tmp_state/workspaces/ws-2/name"
printf '%s\n' "/definitely/missing/path" > "$tmp_state/workspaces/ws-2/path"
printf '%s\n' "draft" > "$tmp_state/workspaces/ws-2/draft-first-message.txt"
printf '%s\n' "Conversation Two" > "$tmp_state/workspaces/ws-2/conversations/conv-2/title"
printf '%s\n' "mistral:latest" > "$tmp_state/workspaces/ws-2/conversations/conv-2/model"
printf '%s\n' "20" > "$tmp_state/workspaces/ws-2/conversations/conv-2/created"
printf '%s\n' "30" > "$tmp_state/workspaces/ws-2/conversations/conv-2/updated"
printf '%s\n' "running" > "$tmp_state/workspaces/ws-2/conversations/conv-2/queue/last_status"
printf '%s\n' "pid-1" > "$tmp_state/workspaces/ws-2/conversations/conv-2/queue/running.id"
printf '%s\n' "55" > "$tmp_state/state.revision"

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" "$core" status | grep '"runtime":"theurgy-rust"' >/dev/null || {
  printf '%s\n' "artificer-core status did not report theurgy Rust runtime" >&2
  exit 1
}

ARTIFICER_DATA_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" "$core" startup-sidebar > "$tmp_state/startup-sidebar.json"
python3 - "$tmp_state/startup-sidebar.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("state_revision") == "55", payload
workspaces = payload.get("workspaces") or []
assert [item.get("name") for item in workspaces] == ["Workspace One", "Workspace Two"], workspaces
first, second = workspaces
assert first.get("path_exists") is True, first
assert first.get("conversations")[0].get("queue_done") == 1, first
assert first.get("conversations")[0].get("queue_running") == 0, first
assert second.get("path_exists") is False, second
assert second.get("draft_exists") is True, second
assert second.get("conversations")[0].get("queue_running") == 1, second
assert second.get("conversations")[0].get("queue_last_status") == "running", second
PY

ARTIFICER_DATA_ROOT="$tmp_state" ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" projects-state-light > "$tmp_state/projects-state-light.json"
python3 - "$tmp_state/projects-state-light.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert len(payload.get("workspaces") or []) == 2, payload
PY

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" core-capabilities | grep '"persistent_memory"' >/dev/null || {
  printf '%s\n' "native backend did not expose compiled core capabilities" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" core-capabilities > "$tmp_state/core-capabilities.json"
python3 - "$tmp_state/core-capabilities.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
capabilities = {item.get("id"): item for item in payload.get("capabilities", [])}
required = {
    "persistent_memory": "compiled-core",
    "background_agents": "compiled-core",
    "image_generation": "compiled-core-adapter",
    "vision_recognition": "compiled-core-provider-adapter",
    "desktop_control": "compiled-core-provider-adapter",
    "governed_work_kernel": "external-executable",
    "governed_transforms": "hosted-runtime-plus-external-kernel",
    "programming_workflow": "hosted-runtime",
    "semantic_code_context": "hosted-runtime-adapter",
    "self_improvement": "hosted-runtime",
    "capability_benchmark": "hosted-runtime",
    "model_routing": "hosted-runtime",
    "conversation_quality": "hosted-runtime",
    "dictation": "native-host-plus-shared-local-backend",
}
missing = sorted(set(required) - set(capabilities))
assert not missing, missing
for capability_id, implementation in required.items():
    item = capabilities[capability_id]
    assert item.get("implementation") == implementation, item
    assert item.get("kind"), item
    assert item.get("name"), item
    assert item.get("description"), item
    assert item.get("health"), item
    contract = item.get("contract") or {}
    assert contract.get("schema") == "artificer.capability-contract/v1", item
    assert contract.get("activation"), item
    assert contract.get("evidence"), item
    assert contract.get("user_surface"), item
    assert contract.get("inspectable") is True, item
assert capabilities["governed_work_kernel"].get("kind") == "external-kernel", capabilities["governed_work_kernel"]
assert capabilities["governed_work_kernel"]["contract"].get("local_only") is True, capabilities["governed_work_kernel"]
assert "without raw transform dumps" in capabilities["governed_transforms"]["contract"].get("user_surface", ""), capabilities["governed_transforms"]
assert "preserving selected model" in capabilities["model_routing"]["contract"].get("user_surface", ""), capabilities["model_routing"]
assert capabilities["programming_workflow"].get("promotion_candidate") is True, capabilities["programming_workflow"]
assert capabilities["semantic_code_context"].get("promotion_priority") == 1, capabilities["semantic_code_context"]
assert capabilities["programming_workflow"].get("promotion_priority") == 2, capabilities["programming_workflow"]
assert capabilities["capability_benchmark"].get("promotion_priority") == 3, capabilities["capability_benchmark"]
assert capabilities["semantic_code_context"].get("promotion_target"), capabilities["semantic_code_context"]
assert capabilities["dictation"].get("governed") is False, capabilities["dictation"]
PY

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-propose "Ask before storing sensitive facts." global test > "$tmp_state/memory-propose.json"
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-review | grep 'Ask before storing sensitive facts' >/dev/null || {
  printf '%s\n' "persistent memory review did not return proposed memory" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-commit "Prefer concise polished output." global test > "$tmp_state/memory-commit.json"
memory_id=$(python3 - "$tmp_state/memory-commit.json" <<'PY'
import json
import sys
print(json.load(open(sys.argv[1])).get("id", ""))
PY
)
[ -n "$memory_id" ] || {
  printf '%s\n' "persistent memory commit did not return an id" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-search concise | grep 'Prefer concise polished output' >/dev/null || {
  printf '%s\n' "persistent memory search did not return committed memory" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-list | grep "$memory_id" >/dev/null || {
  printf '%s\n' "persistent memory list did not include committed memory" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-forget "$memory_id" >/dev/null
if ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-search concise | grep 'Prefer concise polished output' >/dev/null; then
  printf '%s\n' "persistent memory search returned forgotten memory" >&2
  exit 1
fi

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" memory-commit "For story transforms, preserve each typed object handoff explicitly." global test >/dev/null

ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_IMAGE_GENERATION_FAKE=1 run_with_timeout 180 sh "$repo_root/scripts/artificer-native-backend.sh" image-generate "mock up a compact chat UI" 640x480 > "$tmp_state/image-generate.json"
grep '"artifact_kind":"image"' "$tmp_state/image-generate.json" >/dev/null || {
  printf '%s\n' "image generation adapter did not create an artifact" >&2
  exit 1
}
image_id=$(python3 - "$tmp_state/image-generate.json" <<'PY'
import json
import sys
print(json.load(open(sys.argv[1])).get("id", ""))
PY
)
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" image-inspect "$image_id" | grep "$image_id" >/dev/null || {
  printf '%s\n' "image inspect did not return generated artifact" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" image-provider-set "/usr/bin/true" >/dev/null
ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" image-generation-status | grep '"/usr/bin/true"' >/dev/null || {
  printf '%s\n' "image provider configuration was not reflected in status" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" image-provider-clear >/dev/null
if ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" image-generation-status | grep '"/usr/bin/true"' >/dev/null; then
  printf '%s\n' "image provider configuration was not cleared" >&2
  exit 1
fi

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" background-agent-upsert reviewer "Review proposals in the background." true >/dev/null
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" background-agents-list | grep '"id":"reviewer"' >/dev/null || {
  printf '%s\n' "background agents list did not include resident" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" background-agents-tick | grep '"processed":1' >/dev/null || {
  printf '%s\n' "background agent tick failed" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" core-run-context-write ws conv item-1 "Tell me a five-part story where each part transforms an object into the next object." > "$tmp_state/run-context.json"
run_context_path=$(python3 - "$tmp_state/run-context.json" <<'PY'
import json
import sys
print(json.load(open(sys.argv[1])).get("path", ""))
PY
)
[ -f "$run_context_path" ] || {
  printf '%s\n' "run context bridge did not write a context sidecar" >&2
  exit 1
}
grep 'governed_transforms' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include governed transform capability guidance" >&2
  exit 1
}
grep 'programming_workflow' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include programming workflow capability guidance" >&2
  exit 1
}
grep 'semantic_code_context' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include semantic code context guidance" >&2
  exit 1
}
grep 'conversation_quality' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include conversation quality guidance" >&2
  exit 1
}
grep 'Resolved run guidance:' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include resolved run guidance" >&2
  exit 1
}
grep 'reasoning_policy: balanced / compute=standard / effort=medium / verifiers=1' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not resolve the default reasoning policy" >&2
  exit 1
}
grep 'completion_gate: before finalizing risky work' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include completion gate guidance" >&2
  exit 1
}
grep 'Recent operational evidence:' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include recent operational evidence section" >&2
  exit 1
}
grep 'For story transforms, preserve each typed object handoff explicitly' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not retrieve relevant committed memory" >&2
  exit 1
}
grep 'image_generation' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include image generation capability guidance" >&2
  exit 1
}
grep 'scripts/artificer-native-backend.sh image-generate' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include mediated image generation command guidance" >&2
  exit 1
}
grep 'scripts/artificer-native-backend.sh desktop-control-click' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include mediated desktop control command guidance" >&2
  exit 1
}
grep '"path":' "$tmp_state/run-context.json" >/dev/null || {
  printf '%s\n' "native backend did not expose run context path" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" run_with_timeout "$command_timeout_sec" sh "$repo_root/scripts/artificer-native-backend.sh" desktop-control-status | grep '"click"' >/dev/null || {
  printf '%s\n' "desktop control status did not report the provider adapter" >&2
  exit 1
}

grep 'Compiled core context:' "$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh" >/dev/null || {
  printf '%s\n' "runtime controller does not consume compiled core context" >&2
  exit 1
}
grep 'compiled_core_context_completion_gate_reason' "$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh" >/dev/null || {
  printf '%s\n' "runtime controller does not evaluate compiled core completion gates before finalizing" >&2
  exit 1
}
grep 'final:compiled-core-completion-gate' "$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh" >/dev/null || {
  printf '%s\n' "runtime controller does not record compiled core completion gate failures" >&2
  exit 1
}
grep 'Compiled-core completion gate converted DONE to VERIFY' "$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh" >/dev/null || {
  printf '%s\n' "runtime controller does not convert gated DONE responses to VERIFY" >&2
  exit 1
}

printf '%s\n' "ok theurgy core runtime: compiled core, backend bridge, run context, memory, image adapter, agents, and desktop control status work"
