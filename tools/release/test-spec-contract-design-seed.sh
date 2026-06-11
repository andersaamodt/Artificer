#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
quick_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e3-programming-quick-slices.sh"
loop_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

programming_task_snippet_for_prompt() {
  printf '%s\n' "Build a native mobile app from SPEC.md"
}

. "$quick_file"

plan_text='Goal:
- Build a native mobile app from SPEC.md.
Subgoals:
- extract the spec sources into a typed implementation contract and coverage checklist
Constraints:
- treat workspace specification files as binding product and architecture requirements
Unknowns:
- exact existing project pipeline and platform generator interfaces
Next Action:
- inspect the spec sources, repo layout, and available generation/validation tooling
Completion Criteria:
- spec coverage checklist exists and maps major requirements to implementation files and tests'

output=$(seed_programming_spec_contract_design_output 'Build a native mobile app for Android and iOS from SPEC.md with app-blueprint/mobile.ir.yaml.' "$plan_text")

printf '%s\n' "$output" | grep -q '^MODE_UPDATE:$' || {
  printf '%s\n' "seeded design output missing MODE_UPDATE" >&2
  exit 1
}

printf '%s\n' "$output" | grep -q 'app-blueprint/mobile.ir.yaml as the source of truth' || {
  printf '%s\n' "seeded design output should preserve native-mobile source-of-truth contract" >&2
  exit 1
}

printf '%s\n' "$output" | grep -q 'docs/spec-coverage.md mapping major source requirements' || {
  printf '%s\n' "seeded design output should require source coverage checklist" >&2
  exit 1
}

printf '%s\n' "$output" | grep -q '^DECISION_REQUEST:$' || {
  printf '%s\n' "seeded design output missing decision section" >&2
  exit 1
}

grep -q 'seed_programming_spec_contract_design_output "$augmented_user_prompt" "$plan_text"' "$loop_file" || {
  printf '%s\n' "controller loop should call spec-backed design seed before model controller calls" >&2
  exit 1
}

grep -q '## Design Contract' "$loop_file" || {
  printf '%s\n' "design contract should append to source contract instead of overwriting it" >&2
  exit 1
}

printf '%s\n' "spec contract design seed test passed"
