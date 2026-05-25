#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
routing_lib="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e1-model-routing-events.sh"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

trim() {
  printf '%s' "${1-}" | awk '{ sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, ""); print }'
}

list_models_raw() {
  cat <<'EOF'
qwen2.5-coder:7b
deepseek-coder-v2:16b
mistral:latest
EOF
}

list_models_from_workspace_data() {
  return 0
}

. "$routing_lib"

quick_coder=$(best_programming_model_for_lane "quick")
[ "$quick_coder" = "qwen2.5-coder:7b" ] || fail "quick programming lane should prefer qwen2.5-coder:7b, got: $quick_coder"

deep_coder=$(best_programming_model_for_lane "deep")
[ "$deep_coder" = "deepseek-coder-v2:16b" ] || fail "deep programming lane should prefer deepseek-coder-v2:16b, got: $deep_coder"

deep_route=$(programming_autoroute_model \
  "qwen2.5-coder:7b" \
  "Refactor this monorepo-wide code path across multiple modules, preserve architecture, and carry the migration through verification." \
  "high" \
  "9" \
  '{"summary":"coding_mutation","items":[{"id":"coding_mutation","reason":"weak family","guidance":"favor the strongest code-specialist model"}],"count":1}')
[ "$deep_route" = "deepseek-coder-v2:16b" ] || fail "deep programming prompt should escalate to the deeper coder, got: $deep_route"

quick_route=$(programming_autoroute_model \
  "mistral:latest" \
  "Fix this small bug in one file and keep the patch tight." \
  "high" \
  "6" \
  '{"summary":"coding_mutation","items":[{"id":"coding_mutation","reason":"weak family","guidance":"favor the strongest code-specialist model"}],"count":1}')
[ "$quick_route" = "qwen2.5-coder:7b" ] || fail "normal programming prompt should route to the quick coder, got: $quick_route"

stable_deep_route=$(programming_autoroute_model \
  "deepseek-coder-v2:16b" \
  "Refactor this monorepo-wide code path across multiple modules, preserve architecture, and carry the migration through verification." \
  "high" \
  "9" \
  '{"summary":"coding_mutation","items":[{"id":"coding_mutation","reason":"weak family","guidance":"favor the strongest code-specialist model"}],"count":1}' || true)
[ -z "$stable_deep_route" ] || fail "already-selected deep coder should not reroute again, got: $stable_deep_route"

printf '%s\n' "ok programming coder lane routing: quick and deep coding lanes choose different specialists and only deep prompts escalate to the deeper coder"
