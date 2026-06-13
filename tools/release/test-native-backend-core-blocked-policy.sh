#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
. "$repo_root/scripts/artificer-paths.sh"
backend_script="$repo_root/scripts/artificer-native-backend.sh"
candidate=$(artificer_core_binary_path debug)

skip() {
  printf '%s\n' "$1"
  exit 0
}

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

case "$(uname -s 2>/dev/null || printf unknown)" in
  Darwin) ;;
  *) skip "ok native backend compiled-core blocked-policy classification skipped outside macOS" ;;
esac

[ -x "$candidate" ] || skip "ok native backend compiled-core blocked-policy classification skipped without local debug binary"

if ! xattr -p com.apple.provenance "$candidate" >/dev/null 2>&1 &&
   ! xattr -p com.apple.quarantine "$candidate" >/dev/null 2>&1; then
  skip "ok native backend compiled-core blocked-policy classification skipped without policy xattr"
fi

if spctl -a -t exec "$candidate" >/dev/null 2>&1; then
  skip "ok native backend compiled-core blocked-policy classification skipped because macOS accepts the local binary"
fi

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-core-blocked-policy.XXXXXX")
tmp_root=$(CDPATH= cd -- "$tmp_root" && pwd -P)
cleanup() {
  rm -rf "$tmp_root" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT HUP TERM

doctor_json=$(
  XDG_STATE_HOME="$tmp_root/state" \
  ARTIFICER_CORE_CANDIDATES="$candidate" \
  ARTIFICER_CORE_PROBE_TIMEOUT_SEC=1 \
  ARTIFICER_CORE_PROBE_NEGATIVE_TTL_SEC=60 \
  ARTIFICER_CORE_PROBE_POSITIVE_TTL_SEC=60 \
    "$backend_script" doctor
)

json_query() {
  python3 - "$doctor_json" "$1" <<'PY'
import json
import sys

payload = json.loads(sys.argv[1])
expr = sys.argv[2]
if expr == "compiled_core_bin":
    print(payload.get("compiled_core_bin", ""))
elif expr == "compiled_core_ready":
    print("true" if payload.get("compiled_core_ready") else "false")
elif expr == "issue_status":
    print((payload.get("compiled_core_issue") or {}).get("status", ""))
elif expr == "issue_path":
    print((payload.get("compiled_core_issue") or {}).get("path", ""))
elif expr == "issue_detail":
    print((payload.get("compiled_core_issue") or {}).get("detail", ""))
PY
}

[ -z "$(json_query compiled_core_bin)" ] || fail "doctor should not report a runnable compiled core when macOS policy blocks execution"
[ "$(json_query compiled_core_ready)" = "false" ] || fail "doctor should report compiled core not ready when macOS policy blocks execution"
[ "$(json_query issue_status)" = "blocked-execution-policy" ] || fail "doctor should surface blocked-execution-policy for the blocked local binary"
[ "$(json_query issue_path)" = "$candidate" ] || fail "doctor should report the blocked local candidate path"
case "$(json_query issue_detail)" in
  *rejected*) ;;
  *) fail "doctor should include the macOS rejection detail" ;;
esac

printf '%s\n' "ok native backend compiled-core doctor reports blocked execution-policy candidates"
