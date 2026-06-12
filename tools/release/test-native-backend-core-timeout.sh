#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-core-timeout.XXXXXX")
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

fake_core="$tmp_root/fake-artificer-core"
cat > "$fake_core" <<'SH'
#!/bin/sh
sleep 10
SH
chmod +x "$fake_core"

stdout_file="$tmp_root/stdout.json"
stderr_file="$tmp_root/stderr.txt"
start_epoch=$(python3 - <<'PY'
import time
print(time.time())
PY
)

set +e
ARTIFICER_CORE_BIN="$fake_core" \
ARTIFICER_CORE_TIMEOUT_SEC=1 \
ARTIFICER_STATE_ROOT="$tmp_root/state" \
  "$repo_root/scripts/artificer-native-backend.sh" core-status \
  >"$stdout_file" 2>"$stderr_file"
status=$?
set -e

end_epoch=$(python3 - <<'PY'
import time
print(time.time())
PY
)

[ "$status" -eq 124 ] || {
  printf '%s\n' "native backend should return timeout exit 124 when compiled core hangs (got $status)" >&2
  exit 1
}

elapsed_seconds=$(python3 - "$start_epoch" "$end_epoch" <<'PY'
import sys
start = float(sys.argv[1])
end = float(sys.argv[2])
print(end - start)
PY
)

python3 - "$elapsed_seconds" <<'PY'
import sys
elapsed = float(sys.argv[1])
if elapsed > 4.0:
    raise SystemExit(f"native backend timeout took too long: {elapsed:.2f}s")
PY

if [ -s "$stdout_file" ]; then
  printf '%s\n' "native backend timeout path should not emit partial stdout" >&2
  exit 1
fi

grep -q 'Compiled Artificer core timed out after 1s\.' "$stderr_file" || {
  printf '%s\n' "native backend timeout path should explain the compiled core timeout" >&2
  exit 1
}

printf '%s\n' "ok native backend compiled-core timeout is bounded and humane"
