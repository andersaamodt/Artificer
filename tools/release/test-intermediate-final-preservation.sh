#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
normalizers="$repo_root/hosted-web/cgi/lib/runtime/intelligence_specialized/40f3-final-contract-normalizers.sh"
runtime_evidence="$repo_root/hosted-web/cgi/lib/reasoning/30c-reasoning-contracts-modules/60-runtime-evidence.sh"
followup="$repo_root/hosted-web/cgi/lib/runtime/intelligence_specialized/40f1-freeform-followup.sh"
runtime_finalization="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

for fn in \
  normalize_adversarial_final_contract \
  normalize_verification_final_contract \
  normalize_claim_evidence_completeness_contract \
  normalize_cross_domain_final_contract \
  normalize_recovery_final_contract \
  normalize_decision_final_contract \
  normalize_ambiguity_final_contract \
  normalize_scenario_depth_final_contract \
  normalize_source_quality_contradiction_contract
do
  if ! awk -v fn="$fn" '
    $0 ~ ("^" fn "\\(\\)") { in_fn=1; next }
    in_fn && /^}/ { exit(found ? 0 : 1) }
    in_fn && /output_is_intermediate_contract "\$final_text"/ { found=1 }
  ' "$normalizers"; then
    fail "$fn must preserve intermediate finals instead of inflating them"
  fi
done

if ! grep -Eq 'I stopped before a reliable final answer|I stopped before a reliable finish' "$runtime_evidence"; then
  fail "runtime evidence normalizer must recognize humane intermediate final phrasing"
fi

if ! grep -Eq 'verification evidence:\[\[:space:\]\]\*the concrete work from this pass is preserved' "$followup"; then
  fail "followup upgrader must treat the humane verification line as an intermediate contract signal"
fi

if ! grep -Fq "I couldn't get a clean answer out in this pass. You can retry from here." "$runtime_finalization"; then
  fail "controller format circuit-breaker should use the concise humane fallback copy"
fi

printf '%s\n' "ok intermediate finals are preserved and format-instability fallback copy stays humane"
