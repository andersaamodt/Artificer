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

mkdir -p "$tmp_root/scripts" "$tmp_root/target/debug" "$tmp_root/target/release"
cp "$backend_script" "$tmp_root/scripts/artificer-native-backend.sh"
chmod +x "$tmp_root/scripts/artificer-native-backend.sh"

debug_core="$tmp_root/target/debug/artificer-core"
release_core="$tmp_root/target/release/artificer-core"
override_core="$tmp_root/override-core"

printf '#!/bin/sh\nexit 0\n' > "$debug_core"
printf '#!/bin/sh\nexit 0\n' > "$release_core"
printf '#!/bin/sh\nexit 0\n' > "$override_core"
chmod +x "$debug_core" "$release_core" "$override_core"

compiled_core_bin() {
  python3 - "$1" <<'PY'
import json
import sys

print(json.loads(sys.argv[1]).get("compiled_core_bin", ""))
PY
}

touch -t 202601010101 "$debug_core"
touch -t 202601010102 "$release_core"
doctor_json=$("$tmp_root/scripts/artificer-native-backend.sh" doctor)
[ "$(compiled_core_bin "$doctor_json")" = "$release_core" ] ||
  fail "native backend should prefer newer release core over older debug core"

touch -t 202601010103 "$debug_core"
doctor_json=$("$tmp_root/scripts/artificer-native-backend.sh" doctor)
[ "$(compiled_core_bin "$doctor_json")" = "$debug_core" ] ||
  fail "native backend should prefer newer debug core over older release core"

printf '#!/bin/sh\nsleep 10\n' > "$debug_core"
chmod +x "$debug_core"
touch -t 202601010104 "$debug_core"
doctor_json=$("$tmp_root/scripts/artificer-native-backend.sh" doctor)
[ "$(compiled_core_bin "$doctor_json")" = "$release_core" ] ||
  fail "native backend should skip newer compiled cores that do not respond"

doctor_json=$(ARTIFICER_CORE_BIN="$override_core" "$tmp_root/scripts/artificer-native-backend.sh" doctor)
[ "$(compiled_core_bin "$doctor_json")" = "$override_core" ] ||
  fail "native backend should honor ARTIFICER_CORE_BIN"

printf '%s\n' "ok native backend core resolution"
