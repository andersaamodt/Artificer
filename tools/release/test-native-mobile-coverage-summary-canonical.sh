#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

ARTIFICER_SCRIPT_DIR="$repo_root/hosted-web/cgi"
export ARTIFICER_SCRIPT_DIR
. "$ARTIFICER_SCRIPT_DIR/lib/reasoning/30a-core-budget-normalization.sh"
. "$ARTIFICER_SCRIPT_DIR/lib/runtime/intelligence_core/40e3-programming-quick-slices.sh"

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-native-mobile-coverage-summary.XXXXXX")
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

coverage="$tmp_root/spec-coverage.md"
cat > "$coverage" <<'EOF'
# Spec Coverage

The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, a local build smoke evidence layer, a generated runtime-shell layer, a runtime-action evidence layer, a product-workflow evidence layer, a mobile UX surface evidence layer, a local state-mutation evidence layer, a device-smoke evidence layer, and a release-readiness evidence layer. Real simulator/device captures, signed release artifacts, and store packaging still remain separately verified future evidence.

## Release-Readiness Evidence

The current implementation includes a release-readiness evidence layer.

The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, and a local build smoke evidence layer. Real simulator/device captures, signing completion, and release packaging still remain separately verified future evidence.
EOF

if ! programming_native_mobile_spec_coverage_has_stale_summary "$coverage"; then
  printf '%s\n' "stale lower-depth native-mobile coverage summary was not detected" >&2
  exit 1
fi

target='The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, a local build smoke evidence layer, a generated runtime-shell layer, a runtime-action evidence layer, a product-workflow evidence layer, a mobile UX surface evidence layer, a local state-mutation evidence layer, a device-smoke evidence layer, and a release-readiness evidence layer. Real simulator/device captures, signed release artifacts, and store packaging still remain separately verified future evidence.'
programming_native_mobile_spec_coverage_summary_set "$coverage" "$target"

summary_count=$(grep -Fc 'The current implementation has ' "$coverage")
[ "$summary_count" = "1" ] || {
  printf '%s\n' "coverage summary canonicalizer left $summary_count summary lines" >&2
  exit 1
}

if programming_native_mobile_spec_coverage_has_stale_summary "$coverage"; then
  printf '%s\n' "canonicalized native-mobile coverage summary still reports stale summary" >&2
  exit 1
fi

printf '%s\n' "ok native-mobile coverage summary: stale lower-depth summaries are detected and canonicalized"
