#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
cg_root="$repo_root/hosted-web/cgi"
api_lib="$cg_root/artificer-api-lib.sh"
wizardry_dir_real=${WIZARDRY_DIR:-$HOME/.wizardry}

[ -f "$api_lib" ] || {
  printf '%s\n' "missing api library: $api_lib" >&2
  exit 1
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-local-script-normalize.XXXXXX")
workspace_root="$tmp_root/workspace"
mkdir -p "$workspace_root/bin"
trap 'rm -rf "$tmp_root"' EXIT INT HUP TERM

cat > "$workspace_root/hello.sh" <<'EOF'
#!/bin/sh
printf '%s\n' 'Hello, world!'
EOF
chmod +x "$workspace_root/hello.sh"

cat > "$workspace_root/tool.py" <<'EOF'
#!/usr/bin/env python3
print("ok")
EOF
chmod +x "$workspace_root/tool.py"

cat > "$workspace_root/bin/health.sh" <<'EOF'
#!/bin/sh
printf '%s\n' 'healthy'
EOF
chmod +x "$workspace_root/bin/health.sh"

assert_eq() {
  actual=$1
  expected=$2
  label=$3
  if [ "$actual" != "$expected" ]; then
    printf '%s\n' "$label" >&2
    printf 'expected: %s\n' "$expected" >&2
    printf 'actual:   %s\n' "$actual" >&2
    exit 1
  fi
}

normalized_shell=$(ALLOW_NETWORK=0 \
  ALLOW_WEB=0 \
  REFLEXIVE_KNOWLEDGE=0 \
  ARTIFICER_REFLEXIVE_KNOWLEDGE=0 \
  SELF_ACTUATION=0 \
  ARTIFICER_SELF_ACTUATION=0 \
  WIZARDRY_DIR="$wizardry_dir_real" \
  CG_ROOT="$cg_root" \
  WORKSPACE_ROOT="$workspace_root" \
  sh -c '
set -eu
cd "$CG_ROOT"
. "$1" >/dev/null 2>&1
normalize_local_script_execution_command "$WORKSPACE_ROOT" "./hello.sh"
' sh "$api_lib")
assert_eq "$normalized_shell" "sh ./hello.sh" "shell script should normalize to explicit interpreter execution"

normalized_shell_allowed=$(ALLOW_NETWORK=0 \
  ALLOW_WEB=0 \
  REFLEXIVE_KNOWLEDGE=0 \
  ARTIFICER_REFLEXIVE_KNOWLEDGE=0 \
  SELF_ACTUATION=0 \
  ARTIFICER_SELF_ACTUATION=0 \
  WIZARDRY_DIR="$wizardry_dir_real" \
  CG_ROOT="$cg_root" \
  sh -c '
set -eu
cd "$CG_ROOT"
. "$1" >/dev/null 2>&1
if allowed_command "sh ./hello.sh"; then
  printf yes
else
  printf no
fi
' sh "$api_lib")
assert_eq "$normalized_shell_allowed" "yes" "normalized shell script command should remain allowlisted"

normalized_shell_args=$(ALLOW_NETWORK=0 \
  ALLOW_WEB=0 \
  REFLEXIVE_KNOWLEDGE=0 \
  ARTIFICER_REFLEXIVE_KNOWLEDGE=0 \
  SELF_ACTUATION=0 \
  ARTIFICER_SELF_ACTUATION=0 \
  WIZARDRY_DIR="$wizardry_dir_real" \
  CG_ROOT="$cg_root" \
  WORKSPACE_ROOT="$workspace_root" \
  sh -c '
set -eu
cd "$CG_ROOT"
. "$1" >/dev/null 2>&1
normalize_local_script_execution_command "$WORKSPACE_ROOT" "./bin/health.sh status"
' sh "$api_lib")
assert_eq "$normalized_shell_args" "sh ./bin/health.sh status" "script subcommand should preserve tail args under explicit interpreter execution"

normalized_python=$(ALLOW_NETWORK=0 \
  ALLOW_WEB=0 \
  REFLEXIVE_KNOWLEDGE=0 \
  ARTIFICER_REFLEXIVE_KNOWLEDGE=0 \
  SELF_ACTUATION=0 \
  ARTIFICER_SELF_ACTUATION=0 \
  WIZARDRY_DIR="$wizardry_dir_real" \
  CG_ROOT="$cg_root" \
  WORKSPACE_ROOT="$workspace_root" \
  sh -c '
set -eu
cd "$CG_ROOT"
. "$1" >/dev/null 2>&1
normalize_local_script_execution_command "$WORKSPACE_ROOT" "./tool.py --check"
' sh "$api_lib")
assert_eq "$normalized_python" "python3 ./tool.py --check" "env python shebang should normalize to interpreter execution"

normalized_python_allowed=$(ALLOW_NETWORK=0 \
  ALLOW_WEB=0 \
  REFLEXIVE_KNOWLEDGE=0 \
  ARTIFICER_REFLEXIVE_KNOWLEDGE=0 \
  SELF_ACTUATION=0 \
  ARTIFICER_SELF_ACTUATION=0 \
  WIZARDRY_DIR="$wizardry_dir_real" \
  CG_ROOT="$cg_root" \
  sh -c '
set -eu
cd "$CG_ROOT"
. "$1" >/dev/null 2>&1
if allowed_command "python3 ./tool.py --check"; then
  printf yes
else
  printf no
fi
' sh "$api_lib")
assert_eq "$normalized_python_allowed" "yes" "normalized python script command should remain allowlisted"

unchanged_readonly=$(ALLOW_NETWORK=0 \
  ALLOW_WEB=0 \
  REFLEXIVE_KNOWLEDGE=0 \
  ARTIFICER_REFLEXIVE_KNOWLEDGE=0 \
  SELF_ACTUATION=0 \
  ARTIFICER_SELF_ACTUATION=0 \
  WIZARDRY_DIR="$wizardry_dir_real" \
  CG_ROOT="$cg_root" \
  WORKSPACE_ROOT="$workspace_root" \
  sh -c '
set -eu
cd "$CG_ROOT"
. "$1" >/dev/null 2>&1
normalize_local_script_execution_command "$WORKSPACE_ROOT" "cat hello.sh"
' sh "$api_lib")
assert_eq "$unchanged_readonly" "cat hello.sh" "non-exec command should remain unchanged"

printf '%s\n' "ok local script execution normalization: shebang-backed workspace scripts run through explicit interpreters"
