#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

ui_module="$repo_root/hosted-web/static/artificer-app-modules/03-ui-and-rendering.js"
reasoning_runtime="$repo_root/hosted-web/cgi/lib/reasoning/30c-reasoning-contracts-modules/60-runtime-evidence.sh"
programming_runtime="$repo_root/hosted-web/cgi/lib/reasoning/30b-programming-branching.sh"
controller_finalization="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"

for file in "$ui_module" "$reasoning_runtime" "$programming_runtime" "$controller_finalization"; do
  [ -f "$file" ] || {
    printf '%s\n' "missing output surface file: $file" >&2
    exit 1
  }
done

fallback_block=$(sed -n '/function structuredRunFallbackMessage/,/^  }/p' "$ui_module")
printf '%s' "$fallback_block" | grep -F "The run details are still available under Thinking" >/dev/null || {
  printf '%s\n' "frontend fallback should be humane and point to collapsed Thinking details" >&2
  exit 1
}
if printf '%s' "$fallback_block" | grep -Eq 'Outcome:|Verification Evidence:|Risks:|Next Improvement:'; then
  printf '%s\n' "frontend fallback must not emit audit-style contract headings" >&2
  exit 1
fi

structured_incomplete_block=$(sed -n '/structured_incomplete_run_message()/,/^}/p' "$programming_runtime")
printf '%s' "$structured_incomplete_block" | grep -F "I couldn't finish a reliable answer in this run." >/dev/null || {
  printf '%s\n' "non-programming incomplete-run fallback should be humane" >&2
  exit 1
}
printf '%s' "$structured_incomplete_block" | grep -F "programming_incomplete_run_message" >/dev/null || {
  printf '%s\n' "programming incomplete-run evidence summaries should remain available for programming work" >&2
  exit 1
}

deterministic_salvage_block=$(sed -n '/reasoning_deterministic_salvage_output()/,/^}/p' "$reasoning_runtime")
printf '%s' "$deterministic_salvage_block" | grep -F '! prompt_requires_code_implementation "$prompt_text"' >/dev/null || {
  printf '%s\n' "deterministic salvage must split general reasoning from programming/code implementation" >&2
  exit 1
}
printf '%s' "$deterministic_salvage_block" | grep -F "I couldn't finish a reliable answer in this run." >/dev/null || {
  printf '%s\n' "deterministic salvage should use humane non-code fallback text" >&2
  exit 1
}

printf '%s' "$(sed -n '5700,5735p' "$controller_finalization")" | grep -F "I couldn't finish a reliable answer in this run. The details are preserved under Thinking" >/dev/null || {
  printf '%s\n' "controller governed-gate fallback should be humane and keep details behind Thinking" >&2
  exit 1
}
if grep -F "Outcome: I did not finalize the response because the governed reasoning acceptance gate failed." "$controller_finalization" >/dev/null; then
  printf '%s\n' "controller governed-gate fallback must not emit audit headings to the user" >&2
  exit 1
fi

printf '%s\n' "ok humane output fallbacks: deterministic UI and non-code backend fallbacks avoid audit-style headings"
