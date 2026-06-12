#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

if [ "$(uname -s 2>/dev/null || printf unknown)" != "Darwin" ]; then
  printf '%s\n' "ok macOS native backend resolution: skipped on non-macOS host"
  exit 0
fi

tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-macos-backend-resolution.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT INT TERM

sh "$repo_root/tools/release/build-macos-app.sh" "$tmp_dir" >/dev/null

app_bundle="$tmp_dir/Artificer.app"
runtime_root=$(CDPATH= cd -- "$app_bundle/Contents/Resources/artificer-app" && pwd -P)
backend_script="$runtime_root/scripts/artificer-native-backend.sh"

[ -x "$backend_script" ] || {
  printf '%s\n' "missing bundled backend script: $backend_script" >&2
  exit 1
}

doctor_json=$(sh "$backend_script" doctor)
state_root=$(sh "$backend_script" state-root)

python3 - "$doctor_json" "$runtime_root" "$state_root" <<'PY'
import json
import os
import sys

doctor = json.loads(sys.argv[1])
expected_runtime_root = sys.argv[2]
state_root = sys.argv[3]

if doctor.get("core_root") != expected_runtime_root:
    raise SystemExit(f"bundled doctor resolved wrong core_root: {doctor.get('core_root')!r}")

if doctor.get("compiled_core_bin") != os.path.join(expected_runtime_root, "bin", "artificer-core"):
    raise SystemExit(f"bundled doctor resolved wrong compiled core bin: {doctor.get('compiled_core_bin')!r}")

if not doctor.get("core_ready"):
    raise SystemExit("bundled doctor reported core_ready=false")

if not doctor.get("compiled_core_ready"):
    raise SystemExit("bundled doctor reported compiled_core_ready=false")

if not state_root:
    raise SystemExit("bundled backend returned an empty state-root")
PY

printf '%s\n' "ok macOS native backend resolution: bundled backend prefers its packaged runtime and reports a concrete state root"
