#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
SITE_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
}

json_escape() {
  python3 -c 'import json, sys; print(json.dumps(sys.stdin.read())[1:-1])'
}

list_models_raw() {
  cat <<'EOF'
qwen3.5:9b
llava:7b
deepseek-coder-v2:16b
nomic-embed-text:latest
EOF
}

list_models_from_workspace_data() {
  return 0
}

llm_settings_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-model-policy-smoke.XXXXXX")
model_policy_file="$llm_settings_dir/model-policy.json"
trap 'rm -rf "$llm_settings_dir"' EXIT HUP INT TERM

. "$SITE_ROOT/cgi/lib/runtime/intelligence_core/40e1-model-routing-events.sh"
. "$SITE_ROOT/cgi/lib/runtime/40l-model-policy.sh"

assert_eq() {
  expected=$1
  actual=$2
  label=$3
  if [ "$expected" != "$actual" ]; then
    printf 'not ok - %s\nexpected: %s\nactual: %s\n' "$label" "$expected" "$actual" >&2
    exit 1
  fi
  printf 'ok - %s\n' "$label"
}

default_candidates=$(implementation_model_candidates "qwen3.5:9b" | paste -sd ',' -)
assert_eq "qwen3.5:9b" "$default_candidates" "ask policy preserves only the conversation model"

cat > "$model_policy_file" <<'EOF'
{"version":1,"preserve_primary_model":true,"disclosure":"collapsed","capabilities":{"programming_implementation":{"behavior":"ask","model":"deepseek-coder-v2:16b","allowed_models":[]}}}
EOF
ask_candidates=$(implementation_model_candidates "qwen3.5:9b" | paste -sd ',' -)
assert_eq "qwen3.5:9b" "$ask_candidates" "ask policy does not silently add a consultant"

cat > "$model_policy_file" <<'EOF'
{"version":1,"preserve_primary_model":true,"disclosure":"collapsed","capabilities":{"programming_implementation":{"behavior":"automatic-hard-runs","model":"deepseek-coder-v2:16b","allowed_models":[]}}}
EOF
auto_candidates=$(implementation_model_candidates "qwen3.5:9b" | paste -sd ',' -)
assert_eq "qwen3.5:9b,deepseek-coder-v2:16b" "$auto_candidates" "automatic policy adds the explicit programming consultant"

cat > "$model_policy_file" <<'EOF'
{"version":1,"preserve_primary_model":true,"disclosure":"collapsed","capabilities":{"programming_implementation":{"behavior":"automatic-hard-runs","model":"llava:7b","allowed_models":[]}}}
EOF
vision_candidates=$(implementation_model_candidates "qwen3.5:9b" | paste -sd ',' -)
assert_eq "qwen3.5:9b" "$vision_candidates" "vision models are not implementation candidates"

printf 'status=ok\n'
