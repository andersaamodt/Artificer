#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
quick_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e3-programming-quick-slices.sh"
history_patch_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e2-workspace-history-patch.sh"
task_detection_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_specialized/40f2-task-detection-fastpaths.sh"
contract_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_specialized/40f3-final-contract-normalizers.sh"
state_ui_file="$repo_root/hosted-web/cgi/lib/runtime/40g-state-ui.sh"
governed_work_file="$repo_root/hosted-web/cgi/lib/runtime/40k-governed-work.sh"
loop_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-native-mobile-scaffold.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT HUP INT TERM
workspace="$tmpdir/workspace"
mkdir -p "$workspace"

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

. "$quick_file"
. "$history_patch_file"
. "$task_detection_file"
. "$contract_file"
. "$state_ui_file"
. "$governed_work_file"

programming_task_snippet_for_prompt() {
  printf '%s\n' "Build Good Citizen native mobile"
}

cat > "$workspace/SPEC.md" <<'SPEC'
- Good Citizen is an obligation atlas.
- Good Citizen should have a jurisdictional map.
- Good Citizen should model entities, relationships, roles, obligations, realms, statuses, risk, burden, confidence, legibility, procedures, reports, deadlines, and privacy modes.
- Onboarding should say the map stays on the user’s device unless the user chooses otherwise.
SPEC

(cd "$workspace" && git init >/dev/null && git config user.email artificer-test@example.invalid && git config user.name "Artificer Test" && git add SPEC.md && git commit -m "Add spec" >/dev/null)

changed_paths="$tmpdir/changed-paths.txt"
report="$tmpdir/report.txt"

programming_apply_source_contract_native_mobile_scaffold \
  "$workspace" \
  "Build Good Citizen as a native mobile app for Android and iOS from SPEC.md using app-blueprint/mobile.ir.yaml." \
  "$changed_paths" \
  "$report" || {
    printf '%s\n' "native mobile scaffold function failed" >&2
    sed -n '1,160p' "$report" >&2 2>/dev/null || true
    exit 1
  }

expected_ir="$workspace/app-blueprint/mobile.ir.yaml"
expected_android_java_dir=$(programming_native_mobile_android_java_dir_from_ir "$expected_ir")
expected_ios_product=$(programming_native_mobile_ios_product_name_from_ir "$expected_ir")

for required in \
  app-blueprint/mobile.ir.yaml \
  schemas/native-mobile-ir-v1.json \
  data/domain-fixture.json \
  docs/spec-coverage.md \
  scripts/validate.sh \
  scripts/render-mobile.sh \
  "$expected_android_java_dir/AtlasActivity.kt" \
  "generated/mobile/ios/$expected_ios_product/${expected_ios_product}App.swift"
do
  [ -f "$workspace/$required" ] || {
    printf '%s\n' "missing scaffold file: $required" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "generated scaffold did not validate" >&2
  exit 1
}

programming_prompt_is_source_contract_verification 'Re-verify Good Citizen now and confirm SPEC.md is satisfied.' || {
  printf '%s\n' "verify-style source contract prompt should be detected" >&2
  exit 1
}

if ! programming_prompt_primary_action_is_implementation 'Implement the next source-backed slice and run validation checks.'; then
  printf '%s\n' "primary implementation action should be detected even when prompt mentions validation checks" >&2
  exit 1
fi

if ! programming_prompt_primary_action_is_implementation 'Continue building the native mobile app toward full spec compliance.'; then
  printf '%s\n' "continue-building prompts should be treated as implementation-first prompts" >&2
  exit 1
fi

if ! programming_prompt_primary_action_is_implementation 'Inspect SPEC.md and establish the next concrete implementation slice toward a complete native mobile Good Citizen app. Work from the checked-in source of truth and update the app if you can verify a real improvement.'; then
  printf '%s\n' "implementation prompts with embedded verification clauses should remain implementation-first" >&2
  exit 1
fi

prompt_requires_code_implementation 'Implement a product-depth Good Citizen data and validation slice without editing SPEC.md. Make the checked-in source model and fixture substantially more to-spec, update docs/spec-coverage.md and scripts/validate.sh, run render and validation, and commit the result.' || {
  printf '%s\n' "source model, fixture, validation, and commit prompts should force programming execution" >&2
  exit 1
}

if prompt_requires_code_implementation 'Should we implement a product-depth Good Citizen data model someday?'; then
  printf '%s\n' "discussion-only implementation questions should not force programming execution" >&2
  exit 1
fi

programming_prompt_requests_native_mobile_source_expansion 'Deepen the native mobile source of truth with events, procedures, simulations, mitigations, deadlines, source inspection, and purge controls.' || {
  printf '%s\n' "source-model expansion prompt should be detected" >&2
  exit 1
}

if programming_prompt_requests_native_mobile_source_expansion 'Upgrade the native mobile renderer so generated Android and iOS projects are buildable platform skeletons.'; then
  printf '%s\n' "buildable platform prompts should not be hijacked by source-model expansion fallback" >&2
  exit 1
fi

if programming_prompt_requests_native_mobile_source_expansion 'Improve native mobile UI renderer screen sections for Atlas, Events, Procedures, Simulation, Deadlines, Mitigations, and Source Inspection.'; then
  printf '%s\n' "UI renderer prompts should not be hijacked by source-model expansion fallback" >&2
  exit 1
fi

programming_prompt_requests_native_mobile_platform_renderer 'Upgrade the native mobile renderer so generated Android and iOS projects are buildable platform skeletons.' || {
  printf '%s\n' "buildable platform prompt should be detected for platform renderer fallback" >&2
  exit 1
}

programming_prompt_requests_native_mobile_full_app_depth 'Inspect SPEC.md and establish the next concrete implementation slice toward a complete native mobile Good Citizen app. Work from the checked-in source of truth and update the app if you can verify a real improvement.' || {
  printf '%s\n' "broad complete-app implementation prompts should route into the next deterministic app-depth layer" >&2
  exit 1
}

if programming_prompt_requests_native_mobile_platform_renderer 'Improve the native mobile renderer so IR primitives become richer screen sections.'; then
  printf '%s\n' "generic renderer prompts should stay model-led instead of repeating platform skeleton fallback" >&2
  exit 1
fi

programming_prompt_requests_native_mobile_ui_sections 'Implement the next UI quality slice: improve scripts/render-mobile.sh so generated Android MainActivity.java and iOS Host/ContentView.swift render source-backed IR primitives as real atlas sections rather than a flat list.' || {
  printf '%s\n' "explicit generated UI-section prompt should be detected for UI section renderer fallback" >&2
  exit 1
}

programming_prompt_requests_native_mobile_product_data_slice 'Implement a product-depth Good Citizen data and validation slice. Make the checked-in source model and fixture more to-spec with a homeless user, business-owned vehicle, subscription, orthogonal compliance/risk, source-inspection challenge state, and purge controls.' || {
  printf '%s\n' "explicit product data/validation prompt should be detected for source-data transform" >&2
  exit 1
}

programming_prompt_requests_native_mobile_full_app_depth 'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' || {
  printf '%s\n' "broad full-app native-mobile prompt should be detected for app-depth gating" >&2
  exit 1
}

programming_prompt_requests_native_mobile_full_app_depth 'Build Good Citizen in this repo to the spec in SPEC.md as a wizardry native mobile app for Android and iPhone. Implement the real product, not just schema or scaffolding. Work through concrete product slices until you reach the deepest honestly verifiable completion, and make the remaining gaps precise.' || {
  printf '%s\n' "real-product to-the-spec prompt should be detected as broad full-app native-mobile work" >&2
  exit 1
}

programming_prompt_requests_native_mobile_full_app_depth 'Improve the actual source-backed native mobile app quality beyond the static scaffold: richer atlas dashboard, nested and overlapping jurisdiction layer presentation, extensible entity/relationship/role/obligation/procedure/event/source data, privacy/purge controls, reports, and simulation flows. Generated Android and iOS outputs should visibly improve from source data rather than hand-coded one-off strings. Update renderer and validation so shallow placeholder-only implementations fail.' || {
  printf '%s\n' "beyond-static-scaffold quality prompts should route into broad full-app native-mobile governed work" >&2
  exit 1
}

programming_prompt_requests_native_mobile_full_app_depth 'Continue the existing Good Citizen project in this workspace; do not restart from scratch. The project currently has deeper runtime/build/source artifacts but docs/spec-coverage.md and scripts/validate.sh were downgraded to product-depth/scaffold-depth language by a repair. Repair the project so lower-layer product-data repairs cannot erase app-depth/runtime-state/source-catalog/build-evidence/local-smoke/runtime-shell coverage. Continue through the governed native-mobile full-app ladder until the deepest honestly verified frontier is reached. The output should be a source-backed Android/iPhone native mobile app with rich atlas dashboard, jurisdiction layers, entity relationships, obligations, procedures, events, simulation, reports, source inspection, privacy modes, purge controls, runtime state, source catalogs, build evidence, and generated runtime shell.' || {
  printf '%s\n' "mixed coverage/validation repair prompts should remain broad full-app ladder work when they explicitly request the full ladder" >&2
  exit 1
}

if programming_prompt_requests_native_mobile_full_app_depth 'Implement a product-depth Good Citizen data and validation slice with a homeless user, business-owned vehicle, subscription, orthogonal compliance/risk, and purge controls.'; then
  printf '%s\n' "product-depth slice prompt should not be hijacked by full-app app-depth gating" >&2
  exit 1
fi

if programming_prompt_requests_native_mobile_ui_sections 'Improve the native mobile renderer so IR primitives become richer screen sections.'; then
  printf '%s\n' "generic UI renderer prompts should stay model-led unless generated platform files are explicit" >&2
  exit 1
fi

if programming_prompt_primary_action_is_implementation 'Verify that the scaffold satisfies SPEC.md; if anything is missing, fix it.'; then
  printf '%s\n' "verify-first prompts should remain verification audits even when they include fallback fix language" >&2
  exit 1
fi

programming_source_contract_native_mobile_scaffold_ready "$workspace" || {
  printf '%s\n' "existing generated native-mobile scaffold should be detected as ready for verification" >&2
  exit 1
}

expansion_changed_paths="$tmpdir/expansion-changed-paths.txt"
expansion_report="$tmpdir/expansion-report.txt"
programming_apply_source_contract_native_mobile_expansion \
  "$workspace" \
  "Implement the next source-backed native mobile slice: deepen events, procedures, simulations, mitigations, deadlines, source inspection, and privacy purge controls." \
  "$expansion_changed_paths" \
  "$expansion_report" || {
    printf '%s\n' "native mobile expansion function failed" >&2
    sed -n '1,200p' "$expansion_report" >&2 2>/dev/null || true
    exit 1
  }

for required_expansion_path in \
  app-blueprint/mobile.ir.yaml \
  data/domain-fixture.json \
  docs/spec-coverage.md \
  scripts/validate.sh \
  scripts/render-mobile.sh \
  "$expected_android_java_dir/AtlasActivity.kt" \
  "generated/mobile/ios/$expected_ios_product/${expected_ios_product}App.swift"
do
  grep -q "^$required_expansion_path$" "$expansion_changed_paths" || {
    printf '%s\n' "expansion did not report changed path: $required_expansion_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "expanded generated scaffold did not validate" >&2
  exit 1
}

for required_expansion_term in \
  DeclarationInterview \
  ScenarioSimulator \
  PurgeControls \
  eventTypes \
  simulationScenarios \
  mitigationOptions \
  deadlineTypes \
  sourceInspection
do
  grep -q "$required_expansion_term" "$workspace/app-blueprint/mobile.ir.yaml" || {
    printf '%s\n' "expanded IR missing term: $required_expansion_term" >&2
    exit 1
  }
done

programming_source_contract_native_mobile_expanded_ready "$workspace" || {
  printf '%s\n' "expanded generated native-mobile scaffold should be detected as expanded source model" >&2
  exit 1
}

grep -q 'simulations' "$workspace/data/domain-fixture.json" || {
  printf '%s\n' "expanded fixture missing simulations" >&2
  exit 1
}

grep -q 'recurring obligations' "$workspace/docs/spec-coverage.md" || {
  printf '%s\n' "expanded coverage missing recurring obligation mapping" >&2
  exit 1
}

grep -q 'ScenarioSimulator' "$workspace/$expected_android_java_dir/AtlasActivity.kt" || {
  printf '%s\n' "expanded Android artifact missing ScenarioSimulator projection" >&2
  exit 1
}

grep -q 'PurgeControls' "$workspace/generated/mobile/ios/$expected_ios_product/${expected_ios_product}App.swift" || {
  printf '%s\n' "expanded iOS artifact missing PurgeControls projection" >&2
  exit 1
}

grep -q 'Applied source-backed native-mobile expansion' "$expansion_report" || {
  printf '%s\n' "expansion report missing source-backed expansion status" >&2
  exit 1
}

grep -q 'committed source-backed native mobile expansion' "$expansion_report" || {
  printf '%s\n' "expansion report missing commit status" >&2
  sed -n '1,200p' "$expansion_report" >&2
  exit 1
}

[ "$(autocorrect_readonly_file_command_path "$workspace" "git status --short")" = "git status --short" ] || {
  printf '%s\n' "git status options should not be rewritten as a missing path" >&2
  exit 1
}

[ "$(autocorrect_readonly_file_command_path "$workspace" "ls -la")" = "ls -la" ] || {
  printf '%s\n' "ls options should not be rewritten as a missing path" >&2
  exit 1
}

programming_path_is_protected_source_contract 'SPEC.md' 'Verify that the project satisfies SPEC.md.' || {
  printf '%s\n' "SPEC.md should be protected for verify-only source contract tasks" >&2
  exit 1
}

if programming_path_is_protected_source_contract 'SPEC.md' 'Update SPEC.md to add the new explicit requirement.'; then
  printf '%s\n' "SPEC.md should be editable when the user explicitly asks to edit the spec" >&2
  exit 1
fi

transport_scratch="$tmpdir/transport-scratch"
mkdir -p "$transport_scratch/app-blueprint"
printf '%s\n' 'timed out while waiting for ollama /api/generate' > "$transport_scratch/app-blueprint/mobile.ir.yaml"
printf '%s\n' 'app-blueprint/mobile.ir.yaml' > "$tmpdir/transport-paths.txt"
if run_gate_checks "$transport_scratch" "$tmpdir/transport-paths.txt" "$tmpdir/transport-gate.txt" 'Build native mobile app' "$workspace"; then
  printf '%s\n' "gate should reject model timeout text promoted into a file" >&2
  exit 1
fi
grep -q 'model transport error text rejected' "$tmpdir/transport-gate.txt" || {
  printf '%s\n' "gate rejection should name model transport error text" >&2
  cat "$tmpdir/transport-gate.txt" >&2
  exit 1
}

grep -q 'Good Citizen' "$workspace/app-blueprint/mobile.ir.yaml" || {
  printf '%s\n' "app name was not derived from SPEC.md" >&2
  exit 1
}

grep -q 'Threat Acknowledged' "$workspace/generated/mobile/ios/$expected_ios_product/${expected_ios_product}App.swift" || {
  printf '%s\n' "iOS generated artifact missing governed obligation status" >&2
  exit 1
}

grep -q 'Applied source-backed native-mobile scaffold' "$report" || {
  printf '%s\n' "scaffold report missing source-backed status" >&2
  exit 1
}

grep -q 'committed source-backed native mobile scaffold' "$report" || {
  printf '%s\n' "scaffold report missing commit status" >&2
  sed -n '1,160p' "$report" >&2
  exit 1
}

[ -z "$(cd "$workspace" && git status --short)" ] || {
  printf '%s\n' "scaffold should leave git worktree clean after committing generated files" >&2
  (cd "$workspace" && git status --short) >&2
  exit 1
}

grep -q 'programming_apply_source_contract_native_mobile_scaffold "$workspace_path" "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "IMPLEMENT loop should call native-mobile scaffold fallback" >&2
  exit 1
}

grep -q 'programming_apply_source_contract_native_mobile_expansion "$workspace_path" "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "IMPLEMENT loop should call native-mobile expansion fallback for existing source-backed scaffolds" >&2
  exit 1
}

grep -q 'programming_apply_source_contract_native_mobile_platform_renderer "$workspace_path" "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "IMPLEMENT loop should call native-mobile platform renderer fallback for buildable platform requests" >&2
  exit 1
}

seed_output=$(seed_programming_spec_contract_implement_output 'Build Good Citizen as a native mobile app for Android and iOS.' 'Goal:
- Build Good Citizen')
printf '%s\n' "$seed_output" | grep -q 'queued governed source-backed native-mobile scaffold implementation' || {
  printf '%s\n' "IMPLEMENT seed should queue governed native-mobile scaffold" >&2
  exit 1
}

expand_seed_output=$(seed_programming_spec_contract_expand_output 'Implement the next Good Citizen native mobile source-backed slice.' 'Goal:
- Implement the next source-backed slice')
printf '%s\n' "$expand_seed_output" | grep -q 'queued governed source-backed native-mobile implementation expansion' || {
  printf '%s\n' "IMPLEMENT seed should queue governed native-mobile expansion" >&2
  exit 1
}

grep -q 'seed_programming_spec_contract_implement_output "$augmented_user_prompt" "$plan_text"' "$loop_file" || {
  printf '%s\n' "controller loop should seed IMPLEMENT before model calls for source-backed native-mobile contracts" >&2
  exit 1
}

grep -q 'seed_programming_spec_contract_expand_output "$augmented_user_prompt" "$plan_text"' "$loop_file" || {
  printf '%s\n' "controller loop should seed expansion before model calls for existing source-backed native-mobile contracts" >&2
  exit 1
}

grep -q 'seed_programming_spec_contract_platform_renderer_output "$augmented_user_prompt" "$plan_text"' "$loop_file" || {
  printf '%s\n' "controller loop should seed platform renderer before model calls for buildable native-mobile contracts" >&2
  exit 1
}

grep -q '! programming_source_contract_native_mobile_scaffold_ready "$workspace_path"' "$loop_file" || {
  printf '%s\n' "native-mobile scaffold fallback should only bootstrap missing scaffolds, not overwrite existing source-backed implementation slices" >&2
  exit 1
}

verify_output=$(seed_programming_spec_contract_verify_output 'Build Good Citizen as a native mobile app for Android and iOS.' 'Goal:
- Build Good Citizen')
verify_final=$(printf '%s\n' "$verify_output" | awk '
  BEGIN { in_final = 0 }
  /^FINAL:[[:space:]]*$/ { in_final = 1; next }
  in_final == 1 { print }
')
printf '%s\n' "$verify_output" | grep -q 'sh scripts/validate.sh' || {
  printf '%s\n' "VERIFY seed should run generated validation script" >&2
  exit 1
}

printf '%s\n' "$verify_output" | grep -q 'Verification Status:' || {
  printf '%s\n' "VERIFY seed should include fail-closed verification status" >&2
  exit 1
}

printf '%s\n' "$verify_output" | grep -q 'Outcome: Verified the source-backed native mobile scaffold' || {
  printf '%s\n' "VERIFY seed should describe audit completion as verified, not newly implemented" >&2
  exit 1
}

printf '%s\n' "$verify_output" | grep -q 'Command Anchors:.*(ok)' || {
  printf '%s\n' "VERIFY seed should include command anchors with statuses" >&2
  exit 1
}

printf '%s\n' "$verify_output" | grep -q 'Claim-to-Evidence Map:' && printf '%s\n' "$verify_output" | grep -q -- '->' || {
  printf '%s\n' "VERIFY seed should include claim-to-evidence map" >&2
  exit 1
}

printf '%s\n' "$verify_output" | grep -q 'Go/No-Go:' || {
  printf '%s\n' "VERIFY seed should include fail-closed go/no-go" >&2
  exit 1
}

printf '%s\n' "$verify_output" | grep -q 'Required Evidence to Proceed:' || {
  printf '%s\n' "VERIFY seed should include required evidence" >&2
  exit 1
}

printf '%s\n' "$verify_output" | grep -q 'Residual Risk:' || {
  printf '%s\n' "VERIFY seed should include residual risk" >&2
  exit 1
}

final_has_runtime_command_evidence_contract "$verify_final" 1 || {
  printf '%s\n' "VERIFY seed should satisfy runtime command evidence contract" >&2
  exit 1
}

final_has_claim_evidence_completeness_contract "$verify_final" || {
  printf '%s\n' "VERIFY seed should satisfy claim-evidence completeness contract" >&2
  exit 1
}

final_has_high_risk_fail_closed_contract "$verify_final" 3 || {
  printf '%s\n' "VERIFY seed should satisfy high-risk fail-closed contract" >&2
  exit 1
}

expanded_verify_output=$(seed_programming_spec_contract_verify_output 'Implement the next Good Citizen native mobile source-backed slice.' 'Goal:
- Implement the next source-backed slice' "$workspace")
printf '%s\n' "$expanded_verify_output" | grep -q 'Outcome: Verified the source-backed native mobile expansion' || {
  printf '%s\n' "expanded VERIFY seed should describe expanded implementation, not only scaffold verification" >&2
  exit 1
}

printf '%s\n' "$expanded_verify_output" | grep -q 'eventTypes, ScenarioSimulator, mitigationOptions, deadlineTypes, sourceInspection, and PurgeControls' || {
  printf '%s\n' "expanded VERIFY seed should name expanded source-contract concepts" >&2
  exit 1
}

printf '%s\n' "$expanded_verify_output" | grep -q 'expanded source-model readiness' || {
  printf '%s\n' "expanded VERIFY seed should describe expanded source-model readiness" >&2
  exit 1
}

platform_changed_paths="$tmpdir/platform-changed-paths.txt"
platform_report="$tmpdir/platform-report.txt"
programming_apply_source_contract_native_mobile_platform_renderer \
  "$workspace" \
  "Upgrade the native mobile renderer so generated Android and iOS projects are buildable platform skeletons with Gradle, AndroidManifest.xml, project.yml, App.swift, and ContentView.swift." \
  "$platform_changed_paths" \
  "$platform_report" || {
    printf '%s\n' "native mobile platform renderer function failed" >&2
    sed -n '1,220p' "$platform_report" >&2 2>/dev/null || true
    exit 1
  }

for required_platform_path in \
  scripts/render-mobile.sh \
  scripts/validate.sh \
  generated/mobile/android/settings.gradle \
  generated/mobile/android/build.gradle \
  generated/mobile/android/app/build.gradle \
  generated/mobile/android/app/src/main/AndroidManifest.xml \
  generated/mobile/android/app/src/main/res/values/styles.xml \
  "$expected_android_java_dir/MainActivity.java" \
  generated/mobile/ios/project.yml \
  generated/mobile/ios/Host/App.swift \
  generated/mobile/ios/Host/ContentView.swift
do
  [ -f "$workspace/$required_platform_path" ] || {
    printf '%s\n' "missing platform renderer file: $required_platform_path" >&2
    exit 1
  }
  grep -q "^$required_platform_path$" "$platform_changed_paths" || {
    printf '%s\n' "platform renderer did not report changed path: $required_platform_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "platform generated scaffold did not validate" >&2
  exit 1
}

programming_source_contract_native_mobile_platform_ready "$workspace" || {
  printf '%s\n' "platform generated native-mobile scaffold should be detected as platform-ready" >&2
  exit 1
}

if grep -R 'play-services\|com.google.android.gms' "$workspace/generated/mobile/android" >/dev/null 2>&1; then
  printf '%s\n' "platform renderer should not introduce Play Services" >&2
  exit 1
fi

for required_ui_section in \
  'Atlas Overview' \
  'Active Matters' \
  'Jurisdictions' \
  'Discovery Workflows' \
  'Entities' \
  'Relationships' \
  'Events' \
  'Procedures' \
  'Simulation' \
  'Source Records' \
  'Privacy Modes' \
  'Purge Controls' \
  'Reports'
do
  grep -q "$required_ui_section" "$workspace/$expected_android_java_dir/MainActivity.java" || {
    printf '%s\n' "Android platform renderer missing UI section: $required_ui_section" >&2
    exit 1
  }
done

grep -q 'TabView' "$workspace/generated/mobile/ios/Host/ContentView.swift" || {
  printf '%s\n' "iOS platform renderer missing tab shell" >&2
  exit 1
}

grep -q 'Section("Active Matters")' "$workspace/generated/mobile/ios/Host/ContentView.swift" || {
  printf '%s\n' "iOS platform renderer missing active matters section" >&2
  exit 1
}

grep -q 'Section("Source Records")' "$workspace/generated/mobile/ios/Host/ContentView.swift" || {
  printf '%s\n' "iOS platform renderer missing source records section" >&2
  exit 1
}

programming_source_contract_native_mobile_ui_sections_ready "$workspace" || {
  printf '%s\n' "UI section renderer readiness should detect generated Android/iOS sectioned projections" >&2
  exit 1
}

grep -q 'committed source-backed native mobile platform renderer' "$platform_report" || {
  printf '%s\n' "platform renderer report missing commit status" >&2
  sed -n '1,220p' "$platform_report" >&2
  exit 1
}

product_data_changed_paths="$tmpdir/product-data-changed-paths.txt"
product_data_report="$tmpdir/product-data-report.txt"
programming_apply_source_contract_native_mobile_product_data_slice \
  "$workspace" \
  "Implement a product-depth Good Citizen data and validation slice without editing SPEC.md. Make the checked-in source model and fixture substantially more to-spec: add representative cases for a homeless user with a pet, a business-owned vehicle, a subscription/voluntary obligation, overlapping jurisdictions, orthogonal compliance/risk examples, source-inspection challenge state, privacy modes, and user purge controls. Update docs/spec-coverage.md and scripts/validate.sh, run render and validation, and commit the result." \
  "$product_data_changed_paths" \
  "$product_data_report" || {
    printf '%s\n' "native mobile product data transform failed" >&2
    sed -n '1,220p' "$product_data_report" >&2 2>/dev/null || true
    exit 1
  }

programming_source_contract_native_mobile_product_data_ready "$workspace" || {
  printf '%s\n' "product data readiness should detect representative source-backed examples" >&2
  exit 1
}

grep -q 'Oregon' "$workspace/data/domain-fixture.json" || {
  printf '%s\n' "product-data transform should use bounded non-placeholder sample jurisdiction data" >&2
  exit 1
}

if grep -Eqi 'Example State|Example County|Example City|placeholder' "$workspace/data/domain-fixture.json" "$workspace/README.md"; then
  printf '%s\n' "product-data transform should reject scaffold placeholder geography and placeholder source labels" >&2
  exit 1
fi

grep -q '^data/domain-fixture.json$' "$product_data_changed_paths" || {
  printf '%s\n' "product data transform did not report fixture path" >&2
  exit 1
}

grep -q 'committed source-backed product data validation' "$product_data_report" || {
  printf '%s\n' "product data transform report missing commit status" >&2
  sed -n '1,220p' "$product_data_report" >&2
  exit 1
}

product_verify_output=$(seed_programming_spec_contract_verify_output 'Implement a product-depth Good Citizen data and validation slice without editing SPEC.md. Make the checked-in source model and fixture substantially more to-spec: add representative cases for a homeless user with a pet, a business-owned vehicle, a subscription/voluntary obligation, overlapping jurisdictions, orthogonal compliance/risk examples, source-inspection challenge state, privacy modes, and user purge controls. Update docs/spec-coverage.md and scripts/validate.sh, run render and validation, and commit the result.' 'Goal:
- Implement product-depth source data' "$workspace")
product_verify_final=$(printf '%s\n' "$product_verify_output" | awk '
  BEGIN { in_final = 0 }
  /^FINAL:[[:space:]]*$/ { in_final = 1; next }
  in_final == 1 { print }
')
printf '%s\n' "$product_verify_output" | grep -q 'Outcome: Verified the source-backed native mobile product-data and validation slice' || {
  printf '%s\n' "product-data VERIFY seed should describe product data verification" >&2
  exit 1
}

printf '%s\n' "$product_verify_output" | grep -q 'homeless.pet, business.vehicle, subscription.renewal' || {
  printf '%s\n' "product-data VERIFY seed should name representative product-depth cases" >&2
  exit 1
}

final_has_runtime_command_evidence_contract "$product_verify_final" 1 || {
  printf '%s\n' "product-data VERIFY seed should satisfy runtime command evidence contract" >&2
  exit 1
}

final_has_claim_evidence_completeness_contract "$product_verify_final" || {
  printf '%s\n' "product-data VERIFY seed should satisfy claim-evidence completeness contract" >&2
  exit 1
}

final_has_high_risk_fail_closed_contract "$product_verify_final" 3 || {
  printf '%s\n' "product-data VERIFY seed should satisfy high-risk fail-closed contract" >&2
  exit 1
}

if programming_source_contract_native_mobile_app_depth_ready "$workspace"; then
  printf '%s\n' "product-data readiness alone should not satisfy app-depth readiness" >&2
  exit 1
fi

app_depth_changed_paths="$tmpdir/app-depth-changed-paths.txt"
app_depth_report="$tmpdir/app-depth-report.txt"
programming_apply_source_contract_native_mobile_app_depth_slice \
  "$workspace" \
  "Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md, making honest source-backed progress without claiming unverified store readiness." \
  "$app_depth_changed_paths" \
  "$app_depth_report" || {
    printf '%s\n' "native mobile app-depth transform failed" >&2
    sed -n '1,260p' "$app_depth_report" >&2 2>/dev/null || true
    exit 1
  }

programming_source_contract_native_mobile_app_depth_ready "$workspace" || {
  printf '%s\n' "app-depth readiness should detect source-backed app-depth contract" >&2
  exit 1
}

programming_source_contract_native_mobile_runtime_progression_ready "$workspace" || {
  printf '%s\n' "app-depth readiness should also satisfy runtime progression readiness" >&2
  exit 1
}

programming_contract_context_prefers_existing_runtime_execution \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' || {
    printf '%s\n' "broad full-app native-mobile prompts should prefer existing runtime execution once app-depth contract is present" >&2
    exit 1
  }

plan_file="$tmpdir/runtime-depth-plan.txt"
contract_seed_file="$tmpdir/runtime-depth-contract.md"
bootstrap_plan_file \
  "$plan_file" \
  "stub-model" \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.'

grep -q 'implement the next runtime-backed slice instead of re-deriving the source contract' "$plan_file" || {
  printf '%s\n' "runtime-depth plan should direct implementation toward the next runtime-backed slice" >&2
  sed -n '1,200p' "$plan_file" >&2
  exit 1
}

if grep -q 'extract the spec sources into a typed implementation contract and coverage checklist' "$plan_file"; then
  printf '%s\n' "runtime-depth plan should not fall back to spec-contract extraction once app-depth contract is present" >&2
  sed -n '1,200p' "$plan_file" >&2
  exit 1
fi

programming_seed_spec_contract_file \
  "$contract_seed_file" \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.'

grep -q 'Existing source-backed contract coverage is already present' "$contract_seed_file" || {
  printf '%s\n' "runtime-depth source contract seed should acknowledge existing checked-in contract coverage" >&2
  sed -n '1,220p' "$contract_seed_file" >&2
  exit 1
}

runtime_investigate_output=$(seed_programming_existing_runtime_investigate_output 'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' "$(cat "$plan_file")")
printf '%s\n' "$runtime_investigate_output" | grep -q 'queued runtime/workflow/build gap inspection instead of re-deriving scaffold obligations' || {
  printf '%s\n' "runtime-depth investigate seed should keep focus on runtime/workflow/build gaps" >&2
  exit 1
}

runtime_design_output=$(seed_programming_existing_runtime_design_output 'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' "$(cat "$plan_file")")
printf '%s\n' "$runtime_design_output" | grep -q 'accepted existing source-backed contracts and selected the next runtime-backed implementation layer before patching' || {
  printf '%s\n' "runtime-depth design seed should accept existing contracts and select the next runtime layer" >&2
  exit 1
}

printf '%s\n' 'struct ContentView: View { var body: some View { Text("placeholder") } }' > "$workspace/generated/mobile/ios/Host/ContentView.swift"
runtime_renderer_changed_paths="$tmpdir/runtime-renderer-changed-paths.txt"
runtime_renderer_report="$tmpdir/runtime-renderer-report.txt"
programming_apply_source_contract_native_mobile_platform_renderer \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' \
  "$runtime_renderer_changed_paths" \
  "$runtime_renderer_report" || {
    printf '%s\n' "runtime-depth platform renderer upgrade should repair incomplete UI projections for broad full-app prompts" >&2
    sed -n '1,220p' "$runtime_renderer_report" >&2 2>/dev/null || true
    exit 1
  }

grep -q '^generated/mobile/ios/Host/ContentView.swift$' "$runtime_renderer_changed_paths" || {
  printf '%s\n' "runtime-depth renderer upgrade should report regenerated iOS content view" >&2
  exit 1
}

grep -q 'Applied source-backed native-mobile UI section renderer upgrade' "$runtime_renderer_report" || {
  printf '%s\n' "runtime-depth renderer upgrade should report governed UI-section repair for broad full-app prompts" >&2
  sed -n '1,220p' "$runtime_renderer_report" >&2
  exit 1
}

grep -q 'TabView' "$workspace/generated/mobile/ios/Host/ContentView.swift" || {
  printf '%s\n' "runtime-depth renderer upgrade should restore rich iOS workflow tabs" >&2
  exit 1
}

if grep -q 'addMetricCard(content\|addMatterCard(content\|addLabelCard(content' "$workspace/$expected_android_java_dir/MainActivity.java"; then
  printf '%s\n' "runtime-depth renderer upgrade should not emit undefined Android content-container references" >&2
  exit 1
fi

programming_source_contract_native_mobile_ui_sections_ready "$workspace" || {
  printf '%s\n' "runtime-depth renderer upgrade should restore UI-section readiness after repairing stale projections" >&2
  exit 1
}

for required_app_depth_path in \
  data/app-depth-contract.json \
  docs/spec-coverage.md \
  scripts/validate.sh
do
  grep -q "^$required_app_depth_path$" "$app_depth_changed_paths" || {
    printf '%s\n' "app-depth transform did not report changed path: $required_app_depth_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "app-depth generated project did not validate" >&2
  exit 1
}

grep -q 'committed source-backed native mobile app-depth contract' "$app_depth_report" || {
  printf '%s\n' "app-depth transform report missing commit status" >&2
  sed -n '1,260p' "$app_depth_report" >&2
  exit 1
}

if grep -qi 'scaffold-depth and offline-first' "$workspace/docs/spec-coverage.md"; then
  printf '%s\n' "app-depth transform should remove scaffold-depth completion language from coverage" >&2
  exit 1
fi

app_depth_verify_output=$(seed_programming_spec_contract_verify_output 'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' 'Goal:
- Complete Good Citizen to spec' "$workspace")
app_depth_verify_final=$(printf '%s\n' "$app_depth_verify_output" | awk '
  BEGIN { in_final = 0 }
  /^FINAL:[[:space:]]*$/ { in_final = 1; next }
  in_final == 1 { print }
')
printf '%s\n' "$app_depth_verify_output" | grep -q 'Outcome: Verified a source-backed native mobile app-depth slice toward the full app spec' || {
  printf '%s\n' "full-app VERIFY seed should describe app-depth verification, not scaffold/product-data completion" >&2
  exit 1
}

printf '%s\n' "$app_depth_verify_output" | grep -q 'not a claim of store-ready or legally complete product completion' || {
  printf '%s\n' "full-app VERIFY seed should explicitly avoid false full-product readiness claims" >&2
  exit 1
}

final_has_runtime_command_evidence_contract "$app_depth_verify_final" 1 || {
  printf '%s\n' "app-depth VERIFY seed should satisfy runtime command evidence contract" >&2
  exit 1
}

final_has_claim_evidence_completeness_contract "$app_depth_verify_final" || {
  printf '%s\n' "app-depth VERIFY seed should satisfy claim-evidence completeness contract" >&2
  exit 1
}

final_has_high_risk_fail_closed_contract "$app_depth_verify_final" 3 || {
  printf '%s\n' "app-depth VERIFY seed should satisfy high-risk fail-closed contract" >&2
  exit 1
}

printf '%s\n' 'struct ContentView: View { var body: some View { Text("placeholder") } }' > "$workspace/generated/mobile/ios/Host/ContentView.swift"
if programming_source_contract_native_mobile_ui_sections_ready "$workspace"; then
  printf '%s\n' "placeholder iOS content view should break ui-sections readiness" >&2
  exit 1
fi

programming_source_contract_native_mobile_runtime_progression_ready "$workspace" || {
  printf '%s\n' "app-depth readiness should keep runtime progression moving even when a stale ui-sections projection regresses" >&2
  exit 1
}

runtime_contract_changed_paths="$tmpdir/runtime-contract-changed-paths.txt"
runtime_contract_report="$tmpdir/runtime-contract-report.txt"
programming_apply_source_contract_native_mobile_runtime_state_slice \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' \
  "$runtime_contract_changed_paths" \
  "$runtime_contract_report" || {
    printf '%s\n' "runtime-state transform should advance after app-depth even when ui-sections readiness is stale" >&2
    sed -n '1,260p' "$runtime_contract_report" >&2 2>/dev/null || true
    exit 1
  }

for required_runtime_path in \
  data/runtime-state-contract.json \
  docs/spec-coverage.md \
  scripts/validate.sh \
  scripts/verify-runtime-contract.sh
do
  grep -q "^$required_runtime_path$" "$runtime_contract_changed_paths" || {
    printf '%s\n' "runtime-state transform did not report changed path: $required_runtime_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-runtime-contract.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "runtime-state generated project did not validate" >&2
  exit 1
}

programming_source_contract_native_mobile_runtime_state_ready "$workspace" || {
  printf '%s\n' "runtime-state readiness should detect the governed runtime-state layer" >&2
  exit 1
}

grep -q 'committed governed native mobile runtime-state contract' "$runtime_contract_report" || {
  printf '%s\n' "runtime-state transform report missing commit status" >&2
  sed -n '1,260p' "$runtime_contract_report" >&2
  exit 1
}

source_catalog_changed_paths="$tmpdir/source-catalog-changed-paths.txt"
source_catalog_report="$tmpdir/source-catalog-report.txt"
programming_apply_source_contract_native_mobile_source_catalog_slice \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' \
  "$source_catalog_changed_paths" \
  "$source_catalog_report" || {
    printf '%s\n' "source-catalog transform should advance after runtime-state" >&2
    sed -n '1,260p' "$source_catalog_report" >&2 2>/dev/null || true
    exit 1
  }

for required_source_catalog_path in \
  data/source-catalog-contract.json \
  docs/spec-coverage.md \
  scripts/validate.sh \
  scripts/verify-source-catalogs.sh
do
  grep -q "^$required_source_catalog_path$" "$source_catalog_changed_paths" || {
    printf '%s\n' "source-catalog transform did not report changed path: $required_source_catalog_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-source-catalogs.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "source-catalog generated project did not validate" >&2
  exit 1
}

programming_source_contract_native_mobile_source_catalog_ready "$workspace" || {
  printf '%s\n' "source-catalog readiness should detect the governed source-catalog layer" >&2
  exit 1
}

grep -q 'committed governed native mobile source catalogs' "$source_catalog_report" || {
  printf '%s\n' "source-catalog transform report missing commit status" >&2
  sed -n '1,260p' "$source_catalog_report" >&2
  exit 1
}

build_evidence_changed_paths="$tmpdir/build-evidence-changed-paths.txt"
build_evidence_report="$tmpdir/build-evidence-report.txt"
programming_apply_source_contract_native_mobile_build_evidence_slice \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' \
  "$build_evidence_changed_paths" \
  "$build_evidence_report" || {
    printf '%s\n' "build-evidence transform should advance after source-catalog" >&2
    sed -n '1,260p' "$build_evidence_report" >&2 2>/dev/null || true
    exit 1
  }

for required_build_evidence_path in \
  data/build-evidence-contract.json \
  docs/build-evidence.md \
  docs/spec-coverage.md \
  scripts/validate.sh \
  scripts/verify-build-contract.sh
do
  grep -q "^$required_build_evidence_path$" "$build_evidence_changed_paths" || {
    printf '%s\n' "build-evidence transform did not report changed path: $required_build_evidence_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-build-contract.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "build-evidence generated project did not validate" >&2
  exit 1
}

programming_source_contract_native_mobile_build_evidence_ready "$workspace" || {
  printf '%s\n' "build-evidence readiness should detect the governed build-evidence layer" >&2
  exit 1
}

grep -q 'committed governed native mobile build evidence contracts' "$build_evidence_report" || {
  printf '%s\n' "build-evidence transform report missing commit status" >&2
  sed -n '1,260p' "$build_evidence_report" >&2
  exit 1
}

local_build_smoke_changed_paths="$tmpdir/local-build-smoke-changed-paths.txt"
local_build_smoke_report="$tmpdir/local-build-smoke-report.txt"
programming_apply_source_contract_native_mobile_local_build_smoke_slice \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' \
  "$local_build_smoke_changed_paths" \
  "$local_build_smoke_report" || {
    printf '%s\n' "local build smoke transform should advance after build-evidence" >&2
    sed -n '1,260p' "$local_build_smoke_report" >&2 2>/dev/null || true
    exit 1
  }

for required_local_build_smoke_path in \
  docs/build-evidence.md \
  docs/spec-coverage.md \
  evidence/build/local-build-smoke.json \
  scripts/collect-build-smoke.sh \
  scripts/validate.sh \
  scripts/verify-build-smoke.sh
do
  grep -q "^$required_local_build_smoke_path$" "$local_build_smoke_changed_paths" || {
    printf '%s\n' "local build smoke transform did not report changed path: $required_local_build_smoke_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/collect-build-smoke.sh >/dev/null && sh scripts/verify-build-smoke.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "local build smoke generated project did not validate" >&2
  exit 1
}

programming_source_contract_native_mobile_local_build_smoke_ready "$workspace" || {
  printf '%s\n' "local build smoke readiness should detect collected local build evidence" >&2
  exit 1
}

jq -e '
  (.android.status == "ok" or .android.status == "failed" or .android.status == "unavailable") and
  (.ios.status == "ok" or .ios.status == "failed" or .ios.status == "unavailable") and
  (.android.builder == "local-gradle" or .android.builder == "forge")
' "$workspace/evidence/build/local-build-smoke.json" >/dev/null || {
  printf '%s\n' "local build smoke evidence json should record per-platform statuses" >&2
  exit 1
}

grep -q "android_builder='forge'" "$workspace/scripts/collect-build-smoke.sh" || {
  printf '%s\n' "local build smoke collector should support Forge artifact evidence" >&2
  exit 1
}

grep -q 'forge Android build-smoke evidence points to a missing artifact' "$workspace/scripts/verify-build-smoke.sh" || {
  printf '%s\n' "local build smoke verifier should validate Forge artifact evidence" >&2
  exit 1
}

grep -q 'committed governed native mobile local build smoke evidence' "$local_build_smoke_report" || {
  printf '%s\n' "local build smoke transform report missing commit status" >&2
  sed -n '1,260p' "$local_build_smoke_report" >&2
  exit 1
}

local_build_smoke_verify_output=$(seed_programming_spec_contract_verify_output 'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' 'Goal:
- Complete Good Citizen to spec' "$workspace")
printf '%s\n' "$local_build_smoke_verify_output" | grep -q 'Outcome: Verified governed native mobile local build-smoke evidence' || {
  printf '%s\n' "full-app VERIFY seed should describe local build-smoke evidence once collected" >&2
  exit 1
}

printf '%s\n' "$local_build_smoke_verify_output" | grep -q 'Evidence Snapshot: Android ' || {
  printf '%s\n' "local build-smoke VERIFY seed should surface concrete per-platform status evidence" >&2
  exit 1
}

runtime_shell_changed_paths="$tmpdir/runtime-shell-changed-paths.txt"
runtime_shell_report="$tmpdir/runtime-shell-report.txt"
programming_apply_source_contract_native_mobile_runtime_shell_slice \
  "$workspace" \
  'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' \
  "$runtime_shell_changed_paths" \
  "$runtime_shell_report" || {
    printf '%s\n' "runtime-shell transform should advance after local build smoke" >&2
    sed -n '1,260p' "$runtime_shell_report" >&2 2>/dev/null || true
    exit 1
  }

for required_runtime_shell_path in \
  data/runtime-shell-contract.json \
  data/runtime-action-contract.json \
  data/product-workflow-contract.json \
  data/mobile-ux-surface-contract.json \
  data/local-state-mutation-contract.json \
  data/device-smoke-contract.json \
  data/release-readiness-contract.json \
  docs/spec-coverage.md \
  scripts/render-mobile.sh \
  scripts/render-runtime-shell.sh \
  scripts/validate.sh \
  scripts/verify-runtime-shell.sh \
  scripts/verify-runtime-actions.sh \
  scripts/verify-product-workflows.sh \
  scripts/collect-mobile-ux-surface.sh \
  scripts/verify-mobile-ux-surface.sh \
  scripts/verify-local-state-mutations.sh \
  scripts/collect-device-smoke.sh \
  scripts/verify-device-smoke.sh \
  scripts/collect-release-readiness.sh \
  scripts/verify-release-readiness.sh \
  "$expected_android_java_dir/AtlasRuntimeSnapshot.java" \
  "$expected_android_java_dir/AtlasRuntimeStore.java" \
  "$expected_android_java_dir/MainActivity.java" \
  generated/mobile/ios/Host/AtlasRuntimeStore.swift \
  generated/mobile/ios/Host/ContentView.swift
do
  grep -q "^$required_runtime_shell_path$" "$runtime_shell_changed_paths" || {
    printf '%s\n' "runtime-shell transform did not report changed path: $required_runtime_shell_path" >&2
    exit 1
  }
done

(cd "$workspace" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-runtime-shell.sh >/dev/null && sh scripts/verify-runtime-actions.sh >/dev/null && sh scripts/verify-product-workflows.sh >/dev/null && sh scripts/collect-mobile-ux-surface.sh >/dev/null && sh scripts/verify-mobile-ux-surface.sh >/dev/null && sh scripts/verify-local-state-mutations.sh >/dev/null && sh scripts/collect-device-smoke.sh >/dev/null && sh scripts/verify-device-smoke.sh >/dev/null && sh scripts/collect-release-readiness.sh >/dev/null && sh scripts/verify-release-readiness.sh >/dev/null && sh scripts/validate.sh >/dev/null) || {
  printf '%s\n' "runtime-shell generated project did not validate" >&2
  exit 1
}

(cd "$workspace" && sh scripts/render-runtime-shell.sh >/dev/null && sh scripts/render-runtime-shell.sh >/dev/null && sh scripts/verify-runtime-shell.sh >/dev/null && sh scripts/verify-runtime-actions.sh >/dev/null && sh scripts/verify-product-workflows.sh >/dev/null && sh scripts/collect-mobile-ux-surface.sh >/dev/null && sh scripts/verify-mobile-ux-surface.sh >/dev/null && sh scripts/verify-local-state-mutations.sh >/dev/null && sh scripts/collect-device-smoke.sh >/dev/null && sh scripts/verify-device-smoke.sh >/dev/null && sh scripts/collect-release-readiness.sh >/dev/null && sh scripts/verify-release-readiness.sh >/dev/null) || {
  printf '%s\n' "runtime-shell renderer should be idempotent across reruns" >&2
  exit 1
}

if [ "$(grep -c 'AtlasRuntimeStore runtimeStore = new AtlasRuntimeStore(this);' "$workspace/$expected_android_java_dir/MainActivity.java")" -ne 1 ]; then
  printf '%s\n' "runtime-shell reruns should keep exactly one Android runtime-store binding" >&2
  exit 1
fi

if [ "$(grep -c '@StateObject private var runtimeStore = AtlasRuntimeStore()' "$workspace/generated/mobile/ios/Host/ContentView.swift")" -ne 1 ]; then
  printf '%s\n' "runtime-shell reruns should keep exactly one iOS runtime-store binding" >&2
  exit 1
fi

for generated_script in \
  scripts/validate.sh \
  scripts/render-mobile.sh \
  scripts/verify-runtime-contract.sh \
  scripts/verify-source-catalogs.sh \
  scripts/verify-build-contract.sh \
  scripts/collect-build-smoke.sh \
  scripts/verify-build-smoke.sh \
  scripts/render-runtime-shell.sh \
  scripts/verify-runtime-shell.sh \
  scripts/verify-runtime-actions.sh \
  scripts/verify-product-workflows.sh \
  scripts/collect-mobile-ux-surface.sh \
  scripts/verify-mobile-ux-surface.sh \
  scripts/verify-local-state-mutations.sh \
  scripts/collect-device-smoke.sh \
  scripts/verify-device-smoke.sh \
  scripts/collect-release-readiness.sh \
  scripts/verify-release-readiness.sh
do
  grep -q '^PATH=/usr/bin:/bin:/usr/sbin:/sbin' "$workspace/$generated_script" || {
    printf '%s\n' "generated script missing safe PATH bootstrap: $generated_script" >&2
    exit 1
  }
done

for restricted_script in \
  scripts/render-mobile.sh \
  scripts/verify-runtime-contract.sh \
  scripts/verify-source-catalogs.sh \
  scripts/verify-build-contract.sh \
  scripts/collect-build-smoke.sh \
  scripts/verify-build-smoke.sh \
  scripts/render-runtime-shell.sh \
  scripts/verify-runtime-shell.sh \
  scripts/verify-runtime-actions.sh \
  scripts/verify-product-workflows.sh \
  scripts/collect-mobile-ux-surface.sh \
  scripts/verify-mobile-ux-surface.sh \
  scripts/verify-local-state-mutations.sh \
  scripts/collect-device-smoke.sh \
  scripts/verify-device-smoke.sh \
  scripts/collect-release-readiness.sh \
  scripts/verify-release-readiness.sh \
  scripts/validate.sh
do
  (
    cd "$workspace" &&
    env -i HOME="$HOME" PATH='' /bin/sh "$restricted_script" >/dev/null
  ) || {
    printf '%s\n' "generated script failed under restricted PATH: $restricted_script" >&2
    exit 1
  }
done

programming_source_contract_native_mobile_runtime_shell_ready "$workspace" || {
  printf '%s\n' "runtime-shell readiness should detect generated governed runtime-shell integration" >&2
  exit 1
}

programming_source_contract_native_mobile_full_spec_ready "$workspace" || {
  printf '%s\n' "full-spec readiness should require the runtime-shell layer once present" >&2
  exit 1
}

product_data_after_runtime_changed_paths="$tmpdir/product-data-after-runtime-changed-paths.txt"
product_data_after_runtime_report="$tmpdir/product-data-after-runtime-report.txt"
programming_apply_source_contract_native_mobile_product_data_slice \
  "$workspace" \
  "Implement a product-depth Good Citizen data and validation slice with a homeless user, business-owned vehicle, subscription, orthogonal compliance/risk, and purge controls." \
  "$product_data_after_runtime_changed_paths" \
  "$product_data_after_runtime_report" || {
    printf '%s\n' "product-data repair after runtime shell should preserve deeper artifacts" >&2
    sed -n '1,220p' "$product_data_after_runtime_report" >&2 2>/dev/null || true
    exit 1
  }

if grep -qi 'scaffold-depth and offline-first' "$workspace/docs/spec-coverage.md"; then
  printf '%s\n' "product-data repair must not downgrade deeper runtime-shell coverage to scaffold-depth" >&2
  exit 1
fi

grep -q 'generated runtime-shell layer' "$workspace/docs/spec-coverage.md" || {
  printf '%s\n' "product-data repair should preserve the deepest runtime-shell coverage summary" >&2
  exit 1
}

grep -q 'runtime-action evidence layer' "$workspace/docs/spec-coverage.md" || {
  printf '%s\n' "product-data repair should preserve runtime-action evidence coverage summary" >&2
  exit 1
}

grep -q 'product-workflow evidence layer' "$workspace/docs/spec-coverage.md" || {
  printf '%s\n' "product-data repair should preserve product-workflow evidence coverage summary" >&2
  exit 1
}

grep -q 'local state-mutation evidence layer' "$workspace/docs/spec-coverage.md" || {
  printf '%s\n' "product-data repair should preserve local state-mutation evidence coverage summary" >&2
  exit 1
}

grep -q 'device-smoke evidence layer' "$workspace/docs/spec-coverage.md" || {
  printf '%s\n' "product-data repair should preserve device-smoke evidence coverage summary" >&2
  exit 1
}

grep -q 'release-readiness evidence layer' "$workspace/docs/spec-coverage.md" || {
  printf '%s\n' "product-data repair should preserve release-readiness evidence coverage summary" >&2
  exit 1
}

programming_source_contract_native_mobile_full_spec_ready "$workspace" || {
  printf '%s\n' "product-data repair after runtime shell should not break full-spec readiness" >&2
  exit 1
}

grep -q 'committed governed native mobile runtime shell' "$runtime_shell_report" || {
  printf '%s\n' "runtime-shell transform report missing commit status" >&2
  sed -n '1,260p' "$runtime_shell_report" >&2
  exit 1
}

runtime_shell_verify_output=$(seed_programming_spec_contract_verify_output 'Complete Good Citizen as a native mobile app for Android and iOS 100% fully to-spec according to SPEC.md.' 'Goal:
- Complete Good Citizen to spec' "$workspace")
printf '%s\n' "$runtime_shell_verify_output" | grep -q 'Outcome: Verified a governed native mobile runtime-shell layer' || {
  printf '%s\n' "full-app VERIFY seed should describe runtime-shell verification once collected" >&2
  exit 1
}

printf '%s\n' "$runtime_shell_verify_output" | grep -q 'scripts/verify-runtime-shell.sh (ok)' || {
  printf '%s\n' "runtime-shell VERIFY seed should surface runtime-shell command evidence" >&2
  exit 1
}

grep -q 'simulation preview prepared: move jurisdiction' "${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$workspace")/evidence/runtime-actions.json" || {
  printf '%s\n' "runtime-action verifier should record local simulation evidence" >&2
  exit 1
}

grep -q 'declaration-first discovery' "${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$workspace")/evidence/product-workflows.json" || {
  printf '%s\n' "product-workflow verifier should record local discovery evidence" >&2
  exit 1
}

grep -q 'mobile UX surface evidence only' "${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$workspace")/evidence/mobile-ux-surface.json" || {
  printf '%s\n' "mobile UX surface verifier should record bounded surface evidence" >&2
  exit 1
}

grep -q 'save declaration' "${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$workspace")/evidence/local-state-mutations.json" || {
  printf '%s\n' "local-state mutation verifier should record declaration mutation evidence" >&2
  exit 1
}

grep -q 'unavailable is not a pass' "${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$workspace")/evidence/device/device-smoke.json" || {
  printf '%s\n' "device-smoke verifier should record bounded device evidence" >&2
  exit 1
}

grep -q 'not store readiness' "${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$workspace")/evidence/release/release-readiness.json" || {
  printf '%s\n' "release-readiness verifier should record bounded release evidence" >&2
  exit 1
}

runtime_shell_preserve_changed_paths="$tmpdir/runtime-shell-preserve-changed-paths.txt"
runtime_shell_preserve_report="$tmpdir/runtime-shell-preserve-report.txt"
programming_apply_source_contract_native_mobile_platform_renderer \
  "$workspace" \
  'Upgrade the native mobile renderer so generated Android and iOS projects are buildable platform skeletons.' \
  "$runtime_shell_preserve_changed_paths" \
  "$runtime_shell_preserve_report" || {
    printf '%s\n' "platform renderer should remain runnable after runtime-shell integration" >&2
    sed -n '1,260p' "$runtime_shell_preserve_report" >&2 2>/dev/null || true
    exit 1
  }

if ! programming_source_contract_native_mobile_runtime_shell_ready "$workspace"; then
  printf '%s\n' "platform renderer reruns should preserve runtime-shell readiness instead of wiping higher governed layers" >&2
  exit 1
fi

if grep -q 'addMetricCard(content\|addMatterCard(content\|addLabelCard(content' "$workspace/$expected_android_java_dir/MainActivity.java"; then
  printf '%s\n' "platform renderer reruns should keep Android container references valid after runtime-shell preservation" >&2
  exit 1
fi

grep -q 'Applied source-contract native-mobile product data transform' "$loop_file" || {
  printf '%s\n' "controller loop should recover transport-contaminated source-data patches with product data transform" >&2
  exit 1
}

grep -q 'seed_programming_spec_contract_app_depth_output "$augmented_user_prompt" "$plan_text"' "$loop_file" || {
  printf '%s\n' "controller loop should seed app-depth source-contract implementation before model calls for broad full-app prompts" >&2
  exit 1
}

grep -q 'seed_programming_existing_runtime_investigate_output "$augmented_user_prompt" "$plan_text"' "$loop_file" || {
  printf '%s\n' "controller loop should seed runtime-depth investigation before reopening source-contract extraction" >&2
  exit 1
}

grep -q 'seed_programming_existing_runtime_design_output "$augmented_user_prompt" "$plan_text"' "$loop_file" || {
  printf '%s\n' "controller loop should seed runtime-depth design before reopening source-contract extraction" >&2
  exit 1
}

grep -q 'inspecting the existing source-backed implementation for the next runtime layer' "$loop_file" || {
  printf '%s\n' "controller loop should name runtime-layer investigation when app-depth contract already exists" >&2
  exit 1
}

grep -q 'planning the next runtime-backed implementation layer' "$loop_file" || {
  printf '%s\n' "controller loop should name runtime-layer planning when app-depth contract already exists" >&2
  exit 1
}

grep -q 'programming_apply_source_contract_native_mobile_app_depth_slice "$workspace_path" "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "IMPLEMENT loop should call native-mobile app-depth fallback for broad full-app prompts" >&2
  exit 1
}

grep -q 'preparing governed native-mobile runtime workflow renderer' "$loop_file" || {
  printf '%s\n' "controller loop should name runtime workflow rendering when broad full-app prompts need the next runtime layer" >&2
  exit 1
}

grep -q 'Applied source-contract native-mobile runtime workflow renderer' "$loop_file" || {
  printf '%s\n' "IMPLEMENT loop should recover broad full-app native-mobile prompts with the runtime workflow renderer" >&2
  exit 1
}

grep -q 'preparing governed native-mobile local build smoke evidence' "$loop_file" || {
  printf '%s\n' "controller loop should name local build smoke evidence when broad full-app prompts pass build-evidence" >&2
  exit 1
}

grep -q 'Applied source-contract native-mobile local build smoke evidence' "$loop_file" || {
  printf '%s\n' "IMPLEMENT loop should recover broad full-app native-mobile prompts with local build smoke evidence collection" >&2
  exit 1
}

grep -q 'preparing governed native-mobile runtime shell' "$loop_file" || {
  printf '%s\n' "controller loop should name runtime-shell generation when broad full-app prompts pass local build smoke" >&2
  exit 1
}

grep -q 'Applied source-contract native-mobile runtime shell' "$loop_file" || {
  printf '%s\n' "IMPLEMENT loop should recover broad full-app native-mobile prompts with generated runtime-shell integration" >&2
  exit 1
}

grep -q 'full-spec governed frontier reached; routing bounded continuation to VERIFY' "$loop_file" || {
  printf '%s\n' "controller loop should switch broad full-app prompts into VERIFY once the governed full-spec frontier is already present" >&2
  exit 1
}

grep -q 'implementation frontier already satisfied; carrying the run into bounded VERIFY' "$loop_file" || {
  printf '%s\n' "IMPLEMENT fallback should hand patchless frontier completions into bounded VERIFY instead of leaving the run in a failed IMPLEMENT loop" >&2
  exit 1
}

grep -q 'governed native-mobile frontier requested bounded verification' "$loop_file" || {
  printf '%s\n' "IMPLEMENT fallback should record the bounded verification transition reason at the governed local build frontier" >&2
  exit 1
}

grep -q 'verifying governed native-mobile app-depth contract' "$loop_file" || {
  printf '%s\n' "controller loop should name app-depth native-mobile verification in stream output" >&2
  exit 1
}

grep -q 'verifying governed native-mobile runtime shell' "$loop_file" || {
  printf '%s\n' "controller loop should name runtime-shell native-mobile verification in stream output" >&2
  exit 1
}

grep -q 'verifying governed native-mobile device/release evidence refresh' "$loop_file" || {
  printf '%s\n' "controller loop should name native-mobile evidence refresh instead of falling back to platform skeleton wording" >&2
  exit 1
}

grep -q 'governed product data transform landed; continuing to verification' "$loop_file" || {
  printf '%s\n' "controller loop should verify product data transforms instead of widening to unrelated follow-up patches" >&2
  exit 1
}

platform_verify_output=$(seed_programming_spec_contract_verify_output 'Upgrade generated Android and iOS projects.' 'Goal:
- Upgrade platform skeletons' "$workspace")
printf '%s\n' "$platform_verify_output" | grep -q 'Outcome: Verified the source-backed native mobile platform skeletons' || {
  printf '%s\n' "platform VERIFY seed should describe platform skeleton verification" >&2
  exit 1
}

external_evidence_verify_output=$(seed_programming_spec_contract_verify_output 'Android command-line tools and Gradle have now been installed. Collect fresh device and release evidence, verify device-smoke and release-readiness, and update the blocker frontier.' 'Goal:
- Refresh native mobile device and release evidence' "$workspace")
printf '%s\n' "$external_evidence_verify_output" | grep -q 'Outcome: Refreshed governed native mobile device and release evidence' || {
  printf '%s\n' "fresh device/release evidence prompts should not fall back to platform-skeleton verification" >&2
  exit 1
}

printf '%s\n' "$external_evidence_verify_output" | grep -q 'sh scripts/collect-device-smoke.sh (ok)' || {
  printf '%s\n' "fresh device/release evidence prompts should collect device-smoke evidence" >&2
  exit 1
}

printf '%s\n' "$external_evidence_verify_output" | grep -q 'sh scripts/collect-release-readiness.sh (ok)' || {
  printf '%s\n' "fresh device/release evidence prompts should collect release-readiness evidence" >&2
  exit 1
}

printf '%s\n' "$external_evidence_verify_output" | grep -q 'sh scripts/validate.sh (ok)' || {
  printf '%s\n' "fresh device/release evidence prompts should verify refreshed evidence through the project validation gate" >&2
  exit 1
}

printf '%s\n' "$external_evidence_verify_output" | sed -n '/^COMMANDS:/,/^CONTRACT:/p' | grep -q 'sh scripts/collect-device-smoke.sh' || {
  printf '%s\n' "fresh device/release evidence prompts should execute device-smoke collection, not only mention it in the final" >&2
  exit 1
}

printf '%s\n' "$external_evidence_verify_output" | sed -n '/^COMMANDS:/,/^CONTRACT:/p' | grep -q 'sh scripts/collect-release-readiness.sh' || {
  printf '%s\n' "fresh device/release evidence prompts should execute release-readiness collection, not only mention it in the final" >&2
  exit 1
}

printf '%s\n' "$external_evidence_verify_output" | sed -n '/^COMMANDS:/,/^CONTRACT:/p' | grep -q 'sh scripts/validate.sh' || {
  printf '%s\n' "fresh device/release evidence prompts should execute validation after evidence collection" >&2
  exit 1
}

ui_verify_output=$(seed_programming_spec_contract_verify_output 'Implement the next UI quality slice: improve scripts/render-mobile.sh so generated Android MainActivity.java and iOS Host/ContentView.swift render source-backed IR primitives as real atlas sections rather than a flat list.' 'Goal:
- Render UI sections' "$workspace")
printf '%s\n' "$ui_verify_output" | grep -q 'Outcome: Verified the source-backed native mobile UI sections' || {
  printf '%s\n' "UI-section VERIFY seed should describe UI section verification" >&2
  exit 1
}

grep -q 'seed_programming_spec_contract_verify_output "$augmented_user_prompt" "$plan_text" "$workspace_path"' "$loop_file" || {
  printf '%s\n' "controller loop should seed VERIFY before model calls for source-backed native-mobile contracts" >&2
  exit 1
}

grep -q 'verifying governed native-mobile source expansion' "$loop_file" || {
  printf '%s\n' "controller loop should name expanded native-mobile verification in stream output" >&2
  exit 1
}

grep -q 'verifying governed native-mobile platform skeletons' "$loop_file" || {
  printf '%s\n' "controller loop should name platform native-mobile verification in stream output" >&2
  exit 1
}

grep -q 'verifying governed native-mobile UI sections' "$loop_file" || {
  printf '%s\n' "controller loop should name UI-section native-mobile verification in stream output" >&2
  exit 1
}

grep -q 'existing governed native-mobile scaffold detected; routing verification request to VERIFY' "$loop_file" || {
  printf '%s\n' "controller loop should route verify-only existing native-mobile scaffolds to VERIFY" >&2
  exit 1
}

grep -q 'source_contract_native_mobile_verify_ready=1' "$loop_file" || {
  printf '%s\n' "controller loop should recognize ready native-mobile source-contract verification before quick-slice routing" >&2
  exit 1
}

audit_record="$tmpdir/governed-audit"
mkdir -p "$audit_record/counters" "$audit_record/markers"
printf '%s\n' 'programming' > "$audit_record/run-mode.txt"
printf '%s\n' 'Verify that the app satisfies SPEC.md with command-backed verification.' > "$audit_record/request.txt"
governed_work_mark_phase "$audit_record" "verify"
printf '%s\n' '3' > "$audit_record/counters/commands-ok"
[ -z "$(governed_work_done_gate_reason "$audit_record" "VERIFY" "DONE")" ] || {
  printf '%s\n' "governed work should allow command-backed verification audits of existing work" >&2
  governed_work_done_gate_reason "$audit_record" "VERIFY" "DONE" >&2
  exit 1
}

regular_record="$tmpdir/governed-regular"
mkdir -p "$regular_record/counters" "$regular_record/markers"
printf '%s\n' 'programming' > "$regular_record/run-mode.txt"
printf '%s\n' 'Create hello.sh that prints Hello, world.' > "$regular_record/request.txt"
governed_work_mark_phase "$regular_record" "verify"
printf '%s\n' '1' > "$regular_record/counters/commands-ok"
[ "$(governed_work_done_gate_reason "$regular_record" "VERIFY" "DONE")" = "design phase has not been recorded" ] || {
  printf '%s\n' "ordinary programming runs should still require staged design/implement/verify markers" >&2
  exit 1
}

implementation_audit_record="$tmpdir/governed-implementation-audit"
mkdir -p "$implementation_audit_record/counters" "$implementation_audit_record/markers"
printf '%s\n' 'programming' > "$implementation_audit_record/run-mode.txt"
printf '%s\n' 'Implement the next source-backed slice and run validation checks.' > "$implementation_audit_record/request.txt"
governed_work_mark_phase "$implementation_audit_record" "verify"
printf '%s\n' '3' > "$implementation_audit_record/counters/commands-ok"
[ "$(governed_work_done_gate_reason "$implementation_audit_record" "VERIFY" "DONE")" = "design phase has not been recorded" ] || {
  printf '%s\n' "implementation-first prompts must not be accepted as verification-only audits" >&2
  exit 1
}

grep -q 'programming_path_is_protected_source_contract "$rel_path" "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "controller loop should protect binding source contract files from patch promotion" >&2
  exit 1
}

grep -q 'source_contract_verify_completion_allowed=1' "$loop_file" || {
  printf '%s\n' "controller loop should allow deterministic source-contract VERIFY completion after command-backed evidence" >&2
  exit 1
}

grep -q 'source_contract_verify_seed_final_ok=1' "$loop_file" || {
  printf '%s\n' "controller loop should keep deterministic source-contract VERIFY finals from generic evidence-gate false negatives" >&2
  exit 1
}

grep -q 'source_contract_verify_final_output_ok=1' "$loop_file" || {
  printf '%s\n' "controller loop should preserve governed source-contract verification finals through final-output normalization" >&2
  exit 1
}

grep -q 'programming_prompt_requests_native_mobile_full_app_depth "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "controller loop should preserve governed app-depth finals for broad full-app prompts through final-output normalization" >&2
  exit 1
}

grep -q 'Preserved governed source-contract verification final' "$loop_file" || {
  printf '%s\n' "finalizer should preserve deterministic governed source-contract finals before model synthesis" >&2
  exit 1
}

grep -q 'source_contract_preserved_final_ok=1' "$loop_file" || {
  printf '%s\n' "finalizer should classify verified governed finals before replacing generic summaries" >&2
  exit 1
}

grep -q 'source_contract_verify_preserved_final=' "$loop_file" || {
  printf '%s\n' "controller loop should carry verified governed finals forward past later final-section mutation" >&2
  exit 1
}

grep -q 'Restored governed source-contract verification final after programming summary normalization' "$loop_file" || {
  printf '%s\n' "finalizer should restore verified governed finals after generic programming summary normalization" >&2
  exit 1
}

grep -q 'programming_prompt_requests_native_mobile_external_evidence_refresh "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "finalizer should preserve governed native-mobile evidence-refresh finals, not only broad full-app finals" >&2
  exit 1
}

grep -q 'Fresh native-mobile evidence final restored after command-backed verification' "$loop_file" || {
  printf '%s\n' "finalizer should promote evidence-refresh VERIFY runs after the collector and validation commands pass" >&2
  exit 1
}

grep -q '! programming_prompt_requests_native_mobile_external_evidence_refresh "$augmented_user_prompt"' "$loop_file" || {
  printf '%s\n' "scenario-depth gates should not demote command-backed evidence-refresh verification runs" >&2
  exit 1
}

grep -q 'seed_programming_spec_contract_verify_output "$augmented_user_prompt" "$plan_text" "$workspace_path"' "$loop_file" || {
  printf '%s\n' "finalizer should be able to regenerate deterministic source-contract VERIFY finals when late summaries erase them" >&2
  exit 1
}

grep -q '\[ "$active_run_mode" = "programming" \]' "$loop_file" || {
  printf '%s\n' "source-contract finalization should respect queue-locked active programming mode" >&2
  exit 1
}

if sed -n '/source_contract_preserved_final=$(trim "$final_section")/,/Preserved governed source-contract verification final/p' "$loop_file" | grep -q '\[ -z "$(trim "$assistant_output")" \]'; then
  printf '%s\n' "finalizer should not preserve governed finals only when assistant_output is empty" >&2
  exit 1
fi

scaffold_line=$(grep -n 'programming_apply_source_contract_native_mobile_scaffold "$workspace_path" "$augmented_user_prompt"' "$loop_file" | sed -n '1p' | cut -d: -f1)
expansion_line=$(grep -n 'programming_apply_source_contract_native_mobile_expansion "$workspace_path" "$augmented_user_prompt"' "$loop_file" | sed -n '1p' | cut -d: -f1)
retry_line=$(grep -n 'implement_retry_prompt=$(cat <<EOF' "$loop_file" | sed -n '1p' | cut -d: -f1)
case "$scaffold_line:$expansion_line:$retry_line" in
  *[!0-9:]*|": "*|*":")
    printf '%s\n' "could not locate scaffold/expansion/retry order" >&2
    exit 1
    ;;
esac

if [ "$scaffold_line" -ge "$retry_line" ]; then
  printf '%s\n' "native-mobile scaffold fallback should run before expensive implementation patch retries" >&2
  exit 1
fi

if [ "$expansion_line" -ge "$retry_line" ]; then
  printf '%s\n' "native-mobile expansion fallback should run before expensive implementation patch retries" >&2
  exit 1
fi

task_projection_dir="$tmpdir/task-projection"
mkdir -p "$task_projection_dir"
task_projection_plan="$tmpdir/compacted-plan.md"
task_projection_state="$tmpdir/compacted-state"
task_projection_session="$tmpdir/compacted-session.md"
task_projection_failures="$tmpdir/compacted-failures.log"
task_projection_contract="$tmpdir/compacted-contract.md"
task_projection_architecture="$tmpdir/compacted-architecture.md"
cat > "$task_projection_plan" <<'PLAN'
Goal:
- Continue Good Citizen.

Subgoals:
- extract the spec sources into a typed implementation contract and coverage checklist
- scaffold or repair the project sou
- [... Plan compacted; omitted 830 chars to fit context window ...]
- t coverage checklist
- avoid unsafe shell operations and keep generated artifacts reproducible
- which runtime, workflow, privacy, source-data, build, or device layer is the next real blocker
- the next missing runtime-backed layer is implemented in source with command-backed verification
- docs and coverage reflect the new evidence without overclaiming full product readiness
Unknowns:
- exact existing project pipeline and platform generator interfaces
- which contract items need new source files versus generated outputs
Next Action:
- inspect the spec sources, repo layout, and available generation/validation tooling
Completion Criteria:
- spec coverage checklist exists and maps major requirements to implementation files and tests
PLAN
cat > "$task_projection_state" <<'STATE'
mode=DONE
target=workspace
blocking=none
confidence=0.70
STATE
printf '%s\n' '## Test Session' > "$task_projection_session"
printf '%s\n' '# Test Contract' > "$task_projection_contract"
: > "$task_projection_failures"

refresh_programming_artifacts \
  "$task_projection_plan" \
  "$task_projection_state" \
  "$task_projection_session" \
  "$task_projection_failures" \
  "$task_projection_contract" \
  "$task_projection_architecture" \
  "$task_projection_dir"

if grep -R -Eiq 'Plan compacted|Unknowns:|Next Action:|Completion Criteria:' "$task_projection_dir"; then
  printf '%s\n' "task projection should not expose compacted internal plan markers as user-visible tasks" >&2
  grep -RIn -E 'Plan compacted|Unknowns:|Next Action:|Completion Criteria:' "$task_projection_dir" >&2 || true
  exit 1
fi

printf '%s\n' "source contract native mobile scaffold test passed"
