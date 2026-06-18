#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
quick_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e3-programming-quick-slices.sh"
loop_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"

grep -q 'seed_programming_spec_contract_investigate_output()' "$quick_file" || {
  printf '%s\n' "missing spec contract investigate seed helper" >&2
  exit 1
}

grep -q "sed -n '1,220p' SPEC.md" "$quick_file" || {
  printf '%s\n' "spec contract investigate seed should read SPEC.md" >&2
  exit 1
}

grep -q 'blocking=none' "$quick_file" || {
  printf '%s\n' "spec contract investigate seed should not synthesize a missing-input blocker" >&2
  exit 1
}

grep -q "grep -q '^# Source Contract'" "$loop_file" || {
  printf '%s\n' "controller loop should detect seeded source contracts" >&2
  exit 1
}

seed_line=$(grep -n 'seed_programming_spec_contract_investigate_output' "$loop_file" | sed -n '1p' | cut -d: -f1)
call_line=$(grep -n 'iteration_output=$(run_model "$run_model_name" "$controller_prompt"' "$loop_file" | sed -n '1p' | cut -d: -f1)

case "$seed_line:$call_line" in
  *[!0-9:]*|": "*|*":")
    printf '%s\n' "could not locate seed/model call order" >&2
    exit 1
    ;;
esac

if [ "$seed_line" -ge "$call_line" ]; then
  printf '%s\n' "spec contract investigate seed must run before controller model calls" >&2
  exit 1
fi

printf '%s\n' "ok spec contract investigate seed is wired before model controller calls"
