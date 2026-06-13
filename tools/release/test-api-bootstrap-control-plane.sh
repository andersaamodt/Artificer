#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
api_script="$repo_root/hosted-web/cgi/artificer-api"
bootstrap_file="$repo_root/hosted-web/cgi/lib/00-bootstrap.sh"
client="$repo_root/hosted-web/scripts/artificer-runtime-client"

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-api-bootstrap.XXXXXX")
isolated_home="$tmp_root/home"
data_home="$tmp_root/data"
state_home="$tmp_root/state"
mkdir -p "$isolated_home" "$data_home" "$state_home"
fake_bin="$tmp_root/fake-bin"
mkdir -p "$fake_bin"
cat > "$fake_bin/get-site-data-dir" <<'SH'
#!/bin/sh
printf '%s\n' "unexpected get-site-data-dir call" >&2
exit 44
SH
chmod +x "$fake_bin/get-site-data-dir"

cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT HUP INT TERM

python3 - <<'PY' "$bootstrap_file" "$isolated_home" "$data_home" "$state_home"
import os
import subprocess
import sys
import textwrap

bootstrap_file, isolated_home, data_home, state_home = sys.argv[1:5]
cmd = [
    "sh",
    "-c",
    textwrap.dedent(
        f"""
        set -eu
        ARTIFICER_SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "{bootstrap_file}")/.." && pwd)
        . "{bootstrap_file}"
        printf 'after-bootstrap\\n'
        """
    ),
]
env = os.environ.copy()
env["HOME"] = isolated_home
env["XDG_DATA_HOME"] = data_home
env["XDG_STATE_HOME"] = state_home
env["ARTIFICER_DATA_ROOT"] = os.path.join(data_home, "artificer-site")
env["ARTIFICER_STATE_ROOT"] = os.path.join(state_home, "artificer")
out = subprocess.run(cmd, capture_output=True, text=True, env=env, timeout=5)
stdout = out.stdout
if "Status: 200 OK" not in stdout or "Content-Type: application/json" not in stdout or "after-bootstrap" not in stdout:
    print(stdout)
    print(out.stderr, file=sys.stderr)
    raise SystemExit(1)
PY

PATH="$fake_bin:$PATH" HOME="$isolated_home" XDG_STATE_HOME="$state_home" \
WIZARDRY_SITE_NAME="artificer" WIZARDRY_SITES_DIR="$tmp_root/sites" \
python3 - <<'PY' "$bootstrap_file" "$tmp_root/sites/.sitedata/artificer/artificer"
import os
import subprocess
import sys
import textwrap

bootstrap_file, expected_root = sys.argv[1:3]
cmd = [
    "sh",
    "-c",
    textwrap.dedent(
        f"""
        set -eu
        ARTIFICER_SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "{bootstrap_file}")/.." && pwd)
        . "{bootstrap_file}"
        printf '\\ndata_root=%s\\n' "$data_root"
        """
    ),
]
out = subprocess.run(cmd, capture_output=True, text=True, env=os.environ.copy(), timeout=5)
if out.returncode != 0 or f"data_root={expected_root}" not in out.stdout:
    print(out.stdout)
    print(out.stderr, file=sys.stderr)
    raise SystemExit(1)
PY

body='action=add_workspace&path=%2FUsers%2Fandersaamodt%2Fgit%2Fgood-citizen-artificer&name=Good%20Citizen%20Benchmark'
HOME="$isolated_home" XDG_DATA_HOME="$data_home" XDG_STATE_HOME="$state_home" \
ARTIFICER_DATA_ROOT="$data_home/artificer-site" ARTIFICER_STATE_ROOT="$state_home/artificer" \
python3 - <<'PY' "$api_script" "$body"
import json
import os
import subprocess
import sys

api_script = sys.argv[1]
body = sys.argv[2]
env = os.environ.copy()
env["REQUEST_METHOD"] = "POST"
env["CONTENT_TYPE"] = "application/x-www-form-urlencoded"
env["CONTENT_LENGTH"] = str(len(body.encode()))
out = subprocess.run(["sh", api_script], input=body, capture_output=True, text=True, env=env, timeout=8)
payload = out.stdout.split("\n\n", 1)[1]
data = json.loads(payload)
if not data.get("success"):
    print(out.stdout)
    print(out.stderr, file=sys.stderr)
    raise SystemExit(1)
if data.get("workspace", {}).get("path") != "/Users/andersaamodt/git/good-citizen-artificer":
    print(out.stdout)
    raise SystemExit(1)
PY

client_output=$(
  ARTIFICER_API_SCRIPT="$api_script" \
  HOME="$isolated_home" XDG_DATA_HOME="$data_home" XDG_STATE_HOME="$state_home" \
  ARTIFICER_DATA_ROOT="$data_home/artificer-site" ARTIFICER_STATE_ROOT="$state_home/artificer" \
  sh "$client" project add --path /Users/andersaamodt/git/good-citizen-artificer --name "Good Citizen Benchmark"
)

printf '%s\n' "$client_output" | grep -q '"success":true' || {
  printf '%s\n' "control-plane client project add should succeed without hanging" >&2
  printf '%s\n' "$client_output" >&2
  exit 1
}

printf '%s\n' "api bootstrap control-plane test passed"
