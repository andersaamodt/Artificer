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

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-commit "Prefer concise polished output." global test >/dev/null
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" memory-search concise | grep 'Prefer concise polished output' >/dev/null || {
  printf '%s\n' "persistent memory search did not return committed memory" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" ARTIFICER_IMAGE_GENERATION_FAKE=1 "$repo_root/scripts/artificer-native-backend.sh" image-generate "mock up a compact chat UI" 640x480 | grep '"artifact_kind":"image"' >/dev/null || {
  printf '%s\n' "image generation adapter did not create an artifact" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" background-agent-upsert reviewer "Review proposals in the background." true >/dev/null
ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" background-agents-tick | grep '"success":true' >/dev/null || {
  printf '%s\n' "background agent tick failed" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$tmp_state" "$repo_root/scripts/artificer-native-backend.sh" macos-control-status | grep '"adapter":"theurgy-native-control"' >/dev/null || {
  printf '%s\n' "macOS control status did not report the theurgy adapter" >&2
  exit 1
}

printf '%s\n' "ok theurgy core runtime: compiled core, backend bridge, memory, image adapter, agents, and desktop control status work"
