#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
loop_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"
slice_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e3-programming-quick-slices.sh"

grep -q 'stale native-mobile coverage summary detected; routing to IMPLEMENT' "$loop_file" || {
  printf '%s\n' "run loop should route stale native-mobile coverage summaries to IMPLEMENT" >&2
  exit 1
}

grep -q 'preparing native-mobile coverage-summary repair' "$loop_file" || {
  printf '%s\n' "run loop should use a seeded deterministic coverage-summary repair controller" >&2
  exit 1
}

grep -q 'programming_apply_source_contract_native_mobile_coverage_summary_repair' "$loop_file" || {
  printf '%s\n' "run loop should invoke the native-mobile coverage-summary repair slice" >&2
  exit 1
}

grep -q 'Canonicalize native mobile coverage summary' "$slice_file" || {
  printf '%s\n' "coverage-summary repair slice should commit with a scoped message" >&2
  exit 1
}

printf '%s\n' "ok native-mobile coverage summary repair route: stale summaries use deterministic implementation path"
