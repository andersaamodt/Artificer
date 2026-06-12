#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

measure_command_seconds() {
  stdout_path=${1-}
  shift
  python3 - "$stdout_path" "$@" <<'PY'
import subprocess
import sys
import time

stdout_path = sys.argv[1]
argv = sys.argv[2:]
start = time.time()
result = subprocess.run(argv, capture_output=True, text=True)
elapsed = time.time() - start
with open(stdout_path, "w", encoding="utf-8") as handle:
    handle.write(result.stdout)
sys.stderr.write(result.stdout)
sys.stderr.write(result.stderr)
sys.stdout.write(f"{elapsed}\n")
raise SystemExit(result.returncode)
PY
}

compiled_core_bin() {
  python3 - "$1" <<'PY'
import json
import sys

print(json.loads(sys.argv[1]).get("compiled_core_bin", ""))
PY
}

compiled_core_ready() {
  python3 - "$1" <<'PY'
import json
import sys

print("true" if json.loads(sys.argv[1]).get("compiled_core_ready") else "false")
PY
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-core-probe-cache.XXXXXX")
tmp_root=$(CDPATH= cd -- "$tmp_root" && pwd -P)
cleanup() {
  rm -rf "$tmp_root" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT HUP TERM

state_root="$tmp_root/state"
mkdir -p "$state_root"

slow_core=/usr/bin/yes
fast_core=/usr/bin/true

candidates="$slow_core:$fast_core"
first_json_path="$tmp_root/doctor-first.json"
second_json_path="$tmp_root/doctor-second.json"

first_elapsed=$(
  XDG_STATE_HOME="$state_root" \
  ARTIFICER_CORE_CANDIDATES="$candidates" \
  ARTIFICER_CORE_PROBE_TIMEOUT_SEC=1 \
  ARTIFICER_CORE_PROBE_NEGATIVE_TTL_SEC=60 \
  ARTIFICER_CORE_PROBE_POSITIVE_TTL_SEC=60 \
    measure_command_seconds "$first_json_path" "$repo_root/scripts/artificer-native-backend.sh" doctor
)
first_json=$(cat "$first_json_path")
[ "$(compiled_core_bin "$first_json")" = "$fast_core" ] ||
  fail "native backend should choose the responsive compiled core from explicit candidates"
[ "$(compiled_core_ready "$first_json")" = "true" ] ||
  fail "native backend should report the responsive compiled core as ready"

python3 - "$first_elapsed" <<'PY'
import sys

elapsed = float(sys.argv[1])
if elapsed > 2.2:
    raise SystemExit(f"compiled-core candidate probing took too long for parallel timeout handling: {elapsed:.2f}s")
PY

sleep 1

second_elapsed=$(
  XDG_STATE_HOME="$state_root" \
  ARTIFICER_CORE_CANDIDATES="$candidates" \
  ARTIFICER_CORE_PROBE_TIMEOUT_SEC=1 \
  ARTIFICER_CORE_PROBE_NEGATIVE_TTL_SEC=60 \
  ARTIFICER_CORE_PROBE_POSITIVE_TTL_SEC=60 \
    measure_command_seconds "$second_json_path" "$repo_root/scripts/artificer-native-backend.sh" doctor
)

python3 - "$first_elapsed" "$second_elapsed" <<'PY'
import sys

first_elapsed = float(sys.argv[1])
second_elapsed = float(sys.argv[2])
if second_elapsed > 0.7:
    raise SystemExit(f"compiled-core cached probe should return quickly on repeat doctor call: {second_elapsed:.2f}s")
if second_elapsed >= first_elapsed:
    raise SystemExit(
        f"compiled-core cached probe did not improve repeat doctor timing: first={first_elapsed:.2f}s second={second_elapsed:.2f}s"
    )
PY

printf '%s\n' "ok native backend compiled-core probing is parallel and cached"
