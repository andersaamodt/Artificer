#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
settings_lib="$repo_root/hosted-web/cgi/lib/10-self-improve.sh"
codex_lib="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e7-codex-work-checks.sh"
event_lib="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e1-model-routing-events.sh"
run_part_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"
boot_file="$repo_root/hosted-web/static/artificer-app-modules/01-boot-and-storage.js"
merge_file="$repo_root/hosted-web/static/artificer-app-modules/02b-runtime-core-tail.js"
render_file="$repo_root/hosted-web/static/artificer-app-modules/03-ui-and-rendering.js"
queue_tail_file="$repo_root/hosted-web/static/artificer-app-modules/06b-queue-and-automation-tail.js"
bindings_file="$repo_root/hosted-web/static/artificer-app-modules/08-event-bindings-and-boot.js"
style_file="$repo_root/hosted-web/static/style.css"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

json_field() {
  payload=$1
  field=$2
  printf '%s' "$payload" | sed -n 's/.*"'"$field"'":[[:space:]]*"\([^"]*\)".*/\1/p' | sed -n '1p'
}

json_escape() {
  printf '%s' "$1" | awk '
    BEGIN { ORS = ""; first = 1 }
    {
      if (!first) printf "\\n"
      first = 0
      gsub(/\\/, "\\\\")
      gsub(/"/, "\\\"")
      gsub(/\t/, "\\t")
      gsub(/\r/, "\\r")
      printf "%s", $0
    }
  '
}

new_id() {
  printf '%s-test-id' "$(date +%s)"
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-codex-check.XXXXXX")
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

llm_settings_dir="$tmp_root/llm-settings"
mode_runtime_root="$tmp_root/mode-runtime"
self_improve_run_options_file="$llm_settings_dir/self-improve-run-options.json"
codex_work_check_mode_file="$llm_settings_dir/codex-work-check-mode"
mkdir -p "$llm_settings_dir" "$mode_runtime_root"

printf '%s\n' '{"codex_work_check_enabled":true,"sources":{"papers":false,"web":false,"runtime":true,"repo":true,"platform":false}}' > "$self_improve_run_options_file"
printf '%s\n' 'automatic' > "$codex_work_check_mode_file"

self_improve_run_options_json() {
  cat "$self_improve_run_options_file"
}

read_file_line() {
  file_path=$1
  fallback_value=$2
  if [ -f "$file_path" ]; then
    sed -n '1p' "$file_path"
  else
    printf '%s' "$fallback_value"
  fi
}

. "$settings_lib"
. "$codex_lib"

codex_work_check_enabled || fail "codex work check option should enable per-run checks"
[ "$(codex_work_check_mode)" = "automatic" ] || fail "dedicated codex work check mode should resolve to automatic"

rm -f "$codex_work_check_mode_file"
[ "$(codex_work_check_mode)" = "automatic" ] || fail "legacy enabled self-improve flag should migrate to automatic mode"
printf '%s\n' 'manual' > "$codex_work_check_mode_file"
codex_work_check_manual_mode_enabled || fail "manual mode should be detectable"

local_json=$(codex_work_check_for_run_json \
  "ws" \
  "conv" \
  "event-local" \
  "programming" \
  "test-model" \
  "done" \
  "Implement a complete reviewed feature with verification." \
  "MODE_UPDATE: target=feature DONE_CLAIM: no" \
  "Goal:\n- Implement a complete reviewed feature" \
  "[]" \
  "format recovery failed once" \
  "" \
  "")

local_status=$(json_field "$local_json" "status")
[ "$local_status" = "failed" ] || fail "local fallback should fail controller-scaffold output"
local_report_path=$(json_field "$local_json" "report_path")
[ -n "$local_report_path" ] || fail "codex check should return report path"
[ -f "$local_report_path" ] || fail "codex check report should be written"
printf '%s' "$local_json" | grep -q '"proposed_change":"Add a general acceptance gate' || fail "failed codex check should include general upgrade proposal"

stub="$tmp_root/codex-stub.sh"
cat > "$stub" <<'EOF_STUB'
#!/bin/sh
set -eu
[ -f "${ARTIFICER_CODEX_WORK_CHECK_REPORT:?}" ] || exit 2
grep -q 'Artificer Work Check Report' "$ARTIFICER_CODEX_WORK_CHECK_REPORT" || exit 3
printf '%s\n' '{"status":"passed","summary":"Stub Codex accepted the result.","findings":["Report was delivered to Codex command."],"upgrade":{"title":"","rationale":"","proposed_change":"","scope":"verification","risk_level":"low"}}'
EOF_STUB
chmod +x "$stub"

ARTIFICER_CODEX_WORK_CHECK_COMMAND="sh $stub" \
external_json=$(codex_work_check_for_run_json \
  "ws" \
  "conv" \
  "event-external" \
  "assistant" \
  "test-model" \
  "done" \
  "Say hello." \
  "Hello." \
  "Goal:\n- Say hello" \
  "[]" \
  "" \
  "" \
  "")

[ "$(json_field "$external_json" "reviewer")" = "codex" ] || fail "external command should be marked as Codex reviewer"
[ "$(json_field "$external_json" "status")" = "passed" ] || fail "external Codex verdict should be preserved"

grep -Fq '"codex_work_check":%s' "$event_lib" || fail "run event JSON should include codex_work_check"
grep -Fq 'codex_work_check_for_run_json' "$run_part_file" || fail "run finalizer should invoke codex work check"
grep -Fq 'Codex work check: preparing report.' "$run_part_file" || fail "run stream should show codex check status"
grep -Fq 'event.codex_work_check' "$boot_file" || fail "frontend storage should preserve codex work check"
grep -Fq 'fallback.codex_work_check' "$merge_file" || fail "frontend merge should preserve codex work check fallback"
grep -Fq 'formatCodexWorkCheckLine(event)' "$render_file" || fail "renderer should render codex work check line"
grep -Fq "codex-work-check-request" "$render_file" || fail "renderer should expose manual codex check request action"
grep -Fq "data-action='codex-work-check-implement'" "$render_file" || fail "renderer should expose implement action for proposed upgrades"
grep -Fq 'requestCodexWorkCheckForEvent' "$queue_tail_file" || fail "frontend should request Codex work checks manually"
grep -Fq 'modeRuntimeCreateImprovementProposalFromCodexCheck' "$queue_tail_file" || fail "frontend should create mode-runtime proposal from codex check"
grep -Fq 'codex-work-check-implement' "$bindings_file" || fail "event bindings should handle codex implement action"
grep -Fq 'handleCodexWorkCheckRequestClick' "$bindings_file" || fail "event bindings should route manual codex check clicks"
grep -Fq '.codex-work-check-implement' "$style_file" || fail "codex check implement control should be styled"
grep -Fq '.codex-work-check-request' "$style_file" || fail "manual codex check control should be styled"

printf '%s\n' "ok codex work check backstop: option, report, external Codex handoff, verdict persistence, UI status, and proposal action are wired"
