#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-spec-plan.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT HUP INT TERM

workspace=$tmpdir/workspace
mkdir -p "$workspace"
cat > "$workspace/SPEC.md" <<'SPEC'
# Test App Spec

- Test App must use a shared source-of-truth schema.
- Test App must generate iOS and Android artifacts.
- Test App must include automated validation for core concepts.
- Test App must keep runtime logs out of tracked source.
SPEC

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

workspace_snapshot() {
  printf '%s\n' "SPEC.md"
}

run_model() {
  printf '%s\n' "run_model_called" > "$tmpdir/run-model-called"
  return 1
}

. "$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e3-programming-quick-slices.sh"

plan_file=$tmpdir/plan.md
contract_file=$tmpdir/contract.md
prompt='Build Test App according to SPEC.md. Treat SPEC.md as the product contract and keep a coverage checklist.'

bootstrap_plan_file "$plan_file" "test-model" "$workspace" "$prompt"
programming_seed_spec_contract_file "$contract_file" "$workspace" "$prompt"

if [ -f "$tmpdir/run-model-called" ]; then
  printf '%s\n' "spec-backed bootstrap should not wait on a model call before seeding the contract plan" >&2
  exit 1
fi

if ! grep -q 'typed implementation contract and coverage checklist' "$plan_file"; then
  printf '%s\n' "spec-backed fallback plan did not preserve typed contract work" >&2
  sed -n '1,120p' "$plan_file" >&2
  exit 1
fi

if grep -q 'understand current workspace state' "$plan_file"; then
  printf '%s\n' "spec-backed fallback regressed to generic discovery task" >&2
  sed -n '1,120p' "$plan_file" >&2
  exit 1
fi

if ! grep -q '^# Source Contract' "$contract_file"; then
  printf '%s\n' "spec-backed contract file was not seeded" >&2
  sed -n '1,120p' "$contract_file" >&2
  exit 1
fi

if ! grep -q 'SPEC.md' "$contract_file"; then
  printf '%s\n' "contract source file was not recorded" >&2
  sed -n '1,160p' "$contract_file" >&2
  exit 1
fi

printf '%s\n' "programming spec contract bootstrap test passed"
