#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
decisions_file="$repo_root/hosted-web/cgi/lib/runtime/40c-decisions.sh"
loop_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-decision-gate.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT HUP INT TERM

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

lowercase_text() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
}

normalize_run_mode_name() {
  case "${1:-}" in
    programming) printf '%s' programming ;;
    *) printf '%s' "${1:-}" ;;
  esac
}

. "$decisions_file"

contract_file="$tmpdir/contract.md"
cat > "$contract_file" <<'CONTRACT'
# Source Contract

Sources:
- SPEC.md

Guidance:
- Treat unspecified constraints as explicit assumptions unless the source contract lacks enough information to make safe progress.
CONTRACT

prompt='Build this app from SPEC.md. Treat SPEC.md as binding. Some implementation details are intentionally unspecified; make reasonable assumptions and keep a coverage checklist.'

if decision_prompt_missing_inputs_should_pause "$prompt" "programming" "$contract_file"; then
  printf '%s\n' "spec-backed programming prompts must not pause on generic unspecified-language" >&2
  exit 1
fi

if ! decision_prompt_missing_inputs_should_pause 'Migrate the database. The schema and target database are unspecified.' "programming" "$tmpdir/missing-contract.md"; then
  printf '%s\n' "programming prompts without a source contract should still pause for actionable missing migration inputs" >&2
  exit 1
fi

grep -q 'decision_prompt_missing_inputs_should_pause "$augmented_user_prompt" "$active_run_mode" "$contract_file"' "$loop_file" || {
  printf '%s\n' "controller loop should route missing-input pauses through source-contract-aware policy" >&2
  exit 1
}

printf '%s\n' "spec contract missing-input decision gate test passed"
