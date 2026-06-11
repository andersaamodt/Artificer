#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

if ! command -v cargo >/dev/null 2>&1; then
  printf '%s\n' "cargo is required for the theurgy core runtime test" >&2
  exit 1
fi

tmp_state=$(mktemp -d "${TMPDIR:-/tmp}/artificer-core-test.XXXXXX")
trap 'rm -rf "$tmp_state"' EXIT INT TERM

(
  cd "$repo_root"
  cargo build --bin artificer-core >/dev/null
)

core="$repo_root/target/debug/artificer-core"
[ -x "$core" ] || {
  printf '%s\n' "missing compiled artificer-core: $core" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$core" status | grep '"runtime":"theurgy-rust"' >/dev/null || {
  printf '%s\n' "artificer-core status did not report theurgy Rust runtime" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" core-capabilities | grep '"persistent_memory"' >/dev/null || {
  printf '%s\n' "native backend did not expose compiled core capabilities" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-propose "Ask before storing sensitive facts." global test > "$tmp_state/memory-propose.json"
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-review | grep 'Ask before storing sensitive facts' >/dev/null || {
  printf '%s\n' "persistent memory review did not return proposed memory" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-commit "Prefer concise polished output." global test > "$tmp_state/memory-commit.json"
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
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-search concise | grep 'Prefer concise polished output' >/dev/null || {
  printf '%s\n' "persistent memory search did not return committed memory" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-list | grep "$memory_id" >/dev/null || {
  printf '%s\n' "persistent memory list did not include committed memory" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-forget "$memory_id" >/dev/null
if ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-search concise | grep 'Prefer concise polished output' >/dev/null; then
  printf '%s\n' "persistent memory search returned forgotten memory" >&2
  exit 1
fi

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-commit "For story transforms, preserve each typed object handoff explicitly." global test >/dev/null

ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_IMAGE_GENERATION_FAKE=1 "$repo_root/scripts/artificer-native-backend.sh" image-generate "mock up a compact chat UI" 640x480 > "$tmp_state/image-generate.json"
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
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" image-inspect "$image_id" | grep "$image_id" >/dev/null || {
  printf '%s\n' "image inspect did not return generated artifact" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" "$repo_root/scripts/artificer-native-backend.sh" image-provider-set "/usr/bin/true" >/dev/null
ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" "$repo_root/scripts/artificer-native-backend.sh" image-generation-status | grep '"/usr/bin/true"' >/dev/null || {
  printf '%s\n' "image provider configuration was not reflected in status" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" "$repo_root/scripts/artificer-native-backend.sh" image-provider-clear >/dev/null
if ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_CONFIG_ROOT="$tmp_state/config" "$repo_root/scripts/artificer-native-backend.sh" image-generation-status | grep '"/usr/bin/true"' >/dev/null; then
  printf '%s\n' "image provider configuration was not cleared" >&2
  exit 1
fi

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" background-agent-upsert reviewer "Review proposals in the background." true >/dev/null
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" background-agents-list | grep '"id":"reviewer"' >/dev/null || {
  printf '%s\n' "background agents list did not include resident" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" background-agents-tick | grep '"processed":1' >/dev/null || {
  printf '%s\n' "background agent tick failed" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" core-run-context-write ws conv item-1 "Tell me a five-part story where each part transforms an object into the next object." > "$tmp_state/run-context.json"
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
grep 'scripts/artificer-native-backend.sh macos-control-click' "$run_context_path" >/dev/null || {
  printf '%s\n' "run context did not include mediated desktop control command guidance" >&2
  exit 1
}
grep '"path":' "$tmp_state/run-context.json" >/dev/null || {
  printf '%s\n' "native backend did not expose run context path" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" macos-control-status | grep '"click"' >/dev/null || {
  printf '%s\n' "macOS control status did not report the theurgy adapter" >&2
  exit 1
}

grep 'Compiled core context:' "$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh" >/dev/null || {
  printf '%s\n' "runtime controller does not consume compiled core context" >&2
  exit 1
}

printf '%s\n' "ok theurgy core runtime: compiled core, backend bridge, run context, memory, image adapter, agents, and desktop control status work"
