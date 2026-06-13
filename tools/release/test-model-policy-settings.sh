#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
bootstrap_file="$repo_root/hosted-web/cgi/lib/00-bootstrap.sh"
runtime_file="$repo_root/hosted-web/cgi/lib/40-workspace-runtime.sh"
run_part_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-001.sh"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-model-policy.XXXXXX")
trap 'rm -rf "$tmp_root"' EXIT INT TERM HUP

HOME="$tmp_root/home"
ARTIFICER_DATA_ROOT="$tmp_root/data"
ARTIFICER_STATE_ROOT="$tmp_root/state"
ARTIFICER_SCRIPT_DIR="$repo_root/hosted-web/cgi"
export HOME ARTIFICER_DATA_ROOT ARTIFICER_STATE_ROOT ARTIFICER_SCRIPT_DIR
mkdir -p "$HOME" "$ARTIFICER_DATA_ROOT" "$ARTIFICER_STATE_ROOT"

list_models_raw() {
  cat <<'EOF'
qwen3.5:9b
deepseek-coder-v2:16b
mistral:latest
nomic-embed-text
EOF
}

list_models_from_workspace_data() {
  return 0
}

. "$bootstrap_file" >/dev/null
ARTIFICER_SCRIPT_DIR="$repo_root/hosted-web/cgi"
export ARTIFICER_SCRIPT_DIR
. "$runtime_file"

list_models_raw() {
  cat <<'EOF'
qwen3.5:9b
deepseek-coder-v2:16b
mistral:latest
nomic-embed-text
EOF
}

list_models_from_workspace_data() {
  return 0
}

default_payload=$(model_policy_settings_json)
printf '%s' "$default_payload" | python3 -c '
import json
import sys
data = json.load(sys.stdin)
policy = data["policy"]
assert policy["preserve_primary_model"] is True
assert policy["disclosure"] == "collapsed"
assert policy["capabilities"]["architecture_planning"]["behavior"] == "ask"
assert "nomic-embed-text" not in data["installed_models"]
' || fail "default model policy should be valid and preserve the primary model"

saved_payload=$(set_model_policy_json '{"version":1,"preserve_primary_model":false,"disclosure":"inline","capabilities":{"architecture_planning":{"behavior":"automatic-hard-runs","model":"mistral:latest","allowed_models":["mistral:latest","nomic-embed-text"]},"code_review":{"behavior":"surprise","model":"missing:model","allowed_models":["missing:model"]}}}')
printf '%s' "$saved_payload" | python3 -c '
import json
import sys
data = json.load(sys.stdin)
policy = data["policy"]
assert policy["preserve_primary_model"] is True
assert policy["disclosure"] == "inline"
architecture = policy["capabilities"]["architecture_planning"]
assert architecture["behavior"] == "automatic-hard-runs"
assert architecture["model"] == "mistral:latest"
assert architecture["allowed_models"] == ["mistral:latest"]
review = policy["capabilities"]["code_review"]
assert review["behavior"] == "ask"
assert review["model"] == ""
assert review["allowed_models"] == []
' || fail "saved model policy should normalize values and reject unavailable models"

consultant=$(model_policy_consultant_for_capability "architecture_planning")
[ "$consultant" = "mistral:latest" ] || fail "consultant lookup should expose the configured architecture model"

if ! grep -Fq 'run_model_name=$(read_file_line "$conv_dir/model" "")' "$run_part_file"; then
  fail "run bootstrap should still read the conversation-selected model"
fi
if grep -Fq 'run_capability_autoroute_model "$model" "$run_mode" "$run_capability_guidance_seed_trace_json"' "$run_part_file"; then
  fail "model policy must not reintroduce hidden capability-guided selected-model overrides"
fi

printf '%s\n' "ok model policy settings: transparent consultant policy is persisted without overriding the selected conversation model"
