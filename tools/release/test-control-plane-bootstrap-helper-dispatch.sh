#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
client="$repo_root/hosted-web/scripts/artificer-runtime-client"
api_path="$repo_root/hosted-web/cgi/artificer-api"

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-bootstrap-helper-dispatch.XXXXXX")
trap 'rm -rf "$tmp_root"' EXIT INT HUP TERM

fake_wizardry="$tmp_root/wizardry"
fake_cgi="$fake_wizardry/spells/.imps/cgi"
fake_home="$tmp_root/home"
mkdir -p "$fake_cgi" "$fake_home/sites/.sitedata/default"

cat > "$fake_cgi/http-ok-json" <<'EOF'
#!/definitely/not/a/real/interpreter
printf 'Status: 200 OK\r\n'
printf 'Content-Type: application/json\r\n'
printf '\r\n'
EOF

cat > "$fake_cgi/get-site-data-dir" <<'EOF'
#!/definitely/not/a/real/interpreter
set -eu
subdir=${1:-}
if [ -n "$subdir" ]; then
  printf '%s/.sitedata/default/%s' "${WIZARDRY_SITES_DIR:-$HOME/sites}" "$subdir"
else
  printf '%s/.sitedata/default' "${WIZARDRY_SITES_DIR:-$HOME/sites}"
fi
EOF

chmod +x "$fake_cgi/http-ok-json" "$fake_cgi/get-site-data-dir"

describe_json=$(
  HOME="$fake_home" \
  WIZARDRY_DIR="$fake_wizardry" \
  WIZARDRY_SITES_DIR="$fake_home/sites" \
  ARTIFICER_API_SCRIPT="$api_path" \
  sh "$client" describe
)

printf '%s' "$describe_json" | grep '"api_version":"v1"' >/dev/null || {
  printf '%s\n' "control-plane describe did not complete through shell-dispatched CGI helpers" >&2
  printf '%s\n' "$describe_json" >&2
  exit 1
}

python3 - "$repo_root/hosted-web/cgi/lib/00-bootstrap.sh" <<'PY' || {
import sys

text = open(sys.argv[1], encoding="utf-8").read()
override_pos = text.find('if [ -n "${ARTIFICER_DATA_ROOT-}" ]; then')
helper_pos = text.find('elif data_root=$(run_path_command_compat get-site-data-dir "artificer" 2>/dev/null); then')
fallback_pos = text.find('data_root=${ARTIFICER_STATE_ROOT:-$(default_artificer_data_root)}')
if override_pos < 0 or helper_pos < 0 or fallback_pos < 0 or not (override_pos < helper_pos < fallback_pos):
    raise SystemExit(1)
PY
  printf '%s\n' "bootstrap must route get-site-data-dir through run_path_command_compat before fallback" >&2
  exit 1
}

printf '%s\n' "ok control-plane bootstrap helper dispatch uses shell-safe Wizardry helper execution"
