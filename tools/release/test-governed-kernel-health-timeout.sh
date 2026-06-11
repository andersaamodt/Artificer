#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
api_path="$repo_root/hosted-web/cgi/artificer-api"
client="$repo_root/hosted-web/scripts/artificer-runtime-client"
wizardry_dir_real=${WIZARDRY_DIR:-$HOME/.wizardry}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-governed-timeout.XXXXXX")
isolated_home="$tmp_root/home"
data_home="$tmp_root/data"
state_home="$tmp_root/state"
bin_dir="$tmp_root/bin"
mkdir -p "$isolated_home" "$data_home" "$state_home" "$bin_dir"

cat > "$bin_dir/governed-work-kernel" <<'EOF'
#!/bin/sh
set -eu
case "${1-}" in
  status|source|license)
    sleep 30
    ;;
  *)
    exit 0
    ;;
esac
EOF
chmod +x "$bin_dir/governed-work-kernel"

cleanup() {
  pkill -f "$bin_dir/governed-work-kernel" >/dev/null 2>&1 || true
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

PATH_VALUE="$bin_dir:$PATH" \
ARTIFICER_API_SCRIPT_VALUE="$api_path" \
WIZARDRY_DIR_VALUE="$wizardry_dir_real" \
HOME_VALUE="$isolated_home" \
XDG_DATA_HOME_VALUE="$data_home" \
XDG_STATE_HOME_VALUE="$state_home" \
ARTIFICER_DATA_ROOT_VALUE="$data_home/artificer-site" \
ARTIFICER_STATE_ROOT_VALUE="$state_home/artificer" \
CLIENT_VALUE="$client" \
python3 - <<'PY'
import json
import os
import subprocess
import time

env = os.environ.copy()
env.update({
    "PATH": os.environ["PATH_VALUE"],
    "ARTIFICER_API_SCRIPT": os.environ["ARTIFICER_API_SCRIPT_VALUE"],
    "WIZARDRY_DIR": os.environ["WIZARDRY_DIR_VALUE"],
    "HOME": os.environ["HOME_VALUE"],
    "XDG_DATA_HOME": os.environ["XDG_DATA_HOME_VALUE"],
    "XDG_STATE_HOME": os.environ["XDG_STATE_HOME_VALUE"],
    "ARTIFICER_DATA_ROOT": os.environ["ARTIFICER_DATA_ROOT_VALUE"],
    "ARTIFICER_STATE_ROOT": os.environ["ARTIFICER_STATE_ROOT_VALUE"],
})

started = time.monotonic()
try:
    result = subprocess.run(
        ["sh", os.environ["CLIENT_VALUE"], "health"],
        text=True,
        capture_output=True,
        timeout=8,
        env=env,
    )
except subprocess.TimeoutExpired:
    raise SystemExit("control-plane health timed out when governed kernel hung")

elapsed = time.monotonic() - started
if result.returncode != 0:
    raise SystemExit(f"health failed: {result.stderr[:500]}")
if elapsed > 6:
    raise SystemExit(f"health took too long with hung governed kernel: {elapsed:.2f}s")

payload = json.loads(result.stdout)
governed = payload.get("runtime", {}).get("governed_work", {})
if governed.get("installed") is not False:
    raise SystemExit(f"hung governed kernel should be reported unavailable: {governed}")
PY

printf '%s\n' "ok governed kernel health timeout fails closed quickly"
