#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
backend_script="$repo_root/scripts/artificer-native-backend.sh"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-core-resolution.XXXXXX")
tmp_root=$(CDPATH= cd -- "$tmp_root" && pwd -P)
cleanup() {
  rm -rf "$tmp_root" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT HUP TERM

compiled_core_bin() {
  python3 - "$1" <<'PY'
import json
import sys

print(json.loads(sys.argv[1]).get("compiled_core_bin", ""))
PY
}

mtime_of() {
  python3 - "$1" <<'PY'
import os
import sys

print(int(os.stat(sys.argv[1]).st_mtime))
PY
}

candidate_a=/usr/bin/true
candidate_b=/bin/echo
hanging_candidate=/usr/bin/yes
override_core=/usr/bin/true

[ -x "$candidate_a" ] || fail "missing test candidate: $candidate_a"
[ -x "$candidate_b" ] || fail "missing test candidate: $candidate_b"
[ -x "$hanging_candidate" ] || fail "missing test candidate: $hanging_candidate"

candidate_a_mtime=$(mtime_of "$candidate_a")
candidate_b_mtime=$(mtime_of "$candidate_b")
expected_newest=$candidate_a
if [ "$candidate_b_mtime" -gt "$candidate_a_mtime" ]; then
  expected_newest=$candidate_b
fi

state_root_one="$tmp_root/state-one"
doctor_json=$(
  XDG_STATE_HOME="$state_root_one" \
  ARTIFICER_CORE_CANDIDATES="$candidate_a:$candidate_b" \
  ARTIFICER_CORE_PROBE_TIMEOUT_SEC=1 \
  ARTIFICER_CORE_PROBE_NEGATIVE_TTL_SEC=60 \
  ARTIFICER_CORE_PROBE_POSITIVE_TTL_SEC=60 \
    "$backend_script" doctor
)
[ "$(compiled_core_bin "$doctor_json")" = "$expected_newest" ] ||
  fail "native backend should prefer the newest responsive compiled-core candidate"

state_root_two="$tmp_root/state-two"
doctor_json=$(
  XDG_STATE_HOME="$state_root_two" \
  ARTIFICER_CORE_CANDIDATES="$hanging_candidate:$expected_newest" \
  ARTIFICER_CORE_PROBE_TIMEOUT_SEC=1 \
  ARTIFICER_CORE_PROBE_NEGATIVE_TTL_SEC=60 \
  ARTIFICER_CORE_PROBE_POSITIVE_TTL_SEC=60 \
    "$backend_script" doctor
)
[ "$(compiled_core_bin "$doctor_json")" = "$expected_newest" ] ||
  fail "native backend should skip compiled-core candidates that do not respond"

doctor_json=$(
  XDG_STATE_HOME="$tmp_root/state-override" \
  ARTIFICER_CORE_CANDIDATES="$candidate_b" \
  ARTIFICER_CORE_BIN="$override_core" \
  ARTIFICER_CORE_PROBE_TIMEOUT_SEC=1 \
  ARTIFICER_CORE_PROBE_NEGATIVE_TTL_SEC=60 \
  ARTIFICER_CORE_PROBE_POSITIVE_TTL_SEC=60 \
    "$backend_script" doctor
)
[ "$(compiled_core_bin "$doctor_json")" = "$override_core" ] ||
  fail "native backend should honor ARTIFICER_CORE_BIN"

printf '%s\n' "ok native backend core resolution"
