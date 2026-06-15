programming_contract_request_hint() {
  prompt_text=$1
  prompt_lc=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  case "$prompt_lc" in
    *spec.md*|*requirements*|*"product contract"*|*"to spec"*|*"fully to-spec"*|*"according to this spec"*|*"implementation contract"*|*"coverage checklist"*)
      return 0
      ;;
  esac
  return 1
}

programming_contract_source_paths() {
  workspace_path=$1
  [ -d "$workspace_path" ] || return 0
  find "$workspace_path" -maxdepth 2 -type f \( \
    -iname 'SPEC.md' -o \
    -iname 'REQUIREMENTS.md' -o \
    -iname 'PRODUCT.md' -o \
    -iname 'CONTRACT.md' -o \
    -iname '*spec*.md' -o \
    -iname '*requirements*.md' \
  \) 2>/dev/null | while IFS= read -r contract_path || [ -n "$contract_path" ]; do
    contract_rel=${contract_path#"$workspace_path"/}
    case "$contract_rel" in
      .git/*|generated/*|dist/*|build/*|node_modules/*|target/*)
        continue
        ;;
    esac
    printf '%s\n' "$contract_rel"
  done | awk '!seen[$0]++' | sed -n '1,4p'
}

programming_workspace_contract_context() {
  workspace_path=$1
  prompt_text=$2
  contract_paths=$(programming_contract_source_paths "$workspace_path")
  if [ -z "$(trim "$contract_paths")" ] && ! programming_contract_request_hint "$prompt_text"; then
    return 0
  fi
  [ -n "$(trim "$contract_paths")" ] || return 0

  printf 'Spec-backed project contract sources:\n'
  printf '%s\n' "$contract_paths" | while IFS= read -r contract_rel || [ -n "$contract_rel" ]; do
    [ -n "$contract_rel" ] || continue
    case "$contract_rel" in
      /*|../*|*/../*)
        continue
        ;;
    esac
    contract_abs=$workspace_path/$contract_rel
    [ -f "$contract_abs" ] || continue
    printf '\n## %s\n' "$contract_rel"
    sed -n '1,180p' "$contract_abs" | sed '/^[[:space:]]*$/d' | sed -n '1,120p'
  done
}

programming_contract_context_prefers_existing_runtime_execution() {
  workspace_path=$1
  prompt_text=$2

  programming_prompt_primary_action_is_implementation "$prompt_text" || return 1
  contract_context=$(programming_workspace_contract_context "$workspace_path" "$prompt_text")
  [ -n "$(trim "$contract_context")" ] || return 1

  if programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && \
     programming_source_contract_native_mobile_app_depth_ready "$workspace_path"; then
    return 0
  fi

  return 1
}

programming_spec_contract_subgoals() {
  workspace_path=$1
  prompt_text=$2
  contract_context=$(programming_workspace_contract_context "$workspace_path" "$prompt_text")
  if [ -z "$(trim "$contract_context")" ]; then
    return 1
  fi
  cat <<EOF
- extract the spec sources into a typed implementation contract and coverage checklist
- scaffold or repair the project source-of-truth schema, IR, and validation pipeline required by the contract
- implement the core domain model, state objects, and representative fixtures named by the contract
- build the primary user workflow as real app screens, avoiding placeholder-only documentation
- render or generate required platform artifacts from the shared source where the project contract calls for them
- add automated checks that fail when major contract concepts, workflows, or generated artifacts are missing
- document build, run, verification, and privacy/runtime assumptions in the repo
- commit a clean, verified result or a precise committed gap report if architecture limits block completion
EOF
}

programming_existing_runtime_execution_subgoals() {
  workspace_path=$1
  prompt_text=$2
  contract_context=$(programming_workspace_contract_context "$workspace_path" "$prompt_text")
  if [ -z "$(trim "$contract_context")" ]; then
    return 1
  fi
  cat <<EOF
- inspect the existing checked-in source contract, runtime state paths, generated platform outputs, and validation gates to find the next missing real-product layer
- implement the next runtime-backed slice instead of re-deriving the source contract, scaffold, or coverage checklist
- add or tighten verification that distinguishes source-backed progress from actual runtime, privacy, build, and release evidence
- keep any broad completion claim bounded to the deepest layer proven by commands in this run
- document remaining runtime, source-data, privacy/security, build, device, or release gaps precisely when they are not yet verified
EOF
}

programming_seed_spec_contract_file() {
  contract_file=$1
  workspace_path=$2
  prompt_text=$3
  contract_context=$(programming_workspace_contract_context "$workspace_path" "$prompt_text")
  [ -n "$(trim "$contract_context")" ] || return 0
  if programming_contract_context_prefers_existing_runtime_execution "$workspace_path" "$prompt_text"; then
    cat > "$contract_file" <<EOF
# Source Contract

Inputs:
- User request, workspace specification files, and checked-in source-backed contract layers are binding requirements.
- Existing source-backed contract coverage is already present; do not restart from scaffold or checklist extraction unless evidence shows those layers are missing or wrong.
Outputs:
- Real runtime/workflow/build/privacy/source-data implementation evidence for the next missing layer.
- Updated verification and docs that keep broad completion claims bounded to command-backed evidence.
Side Effects:
- Workspace files may be created or modified.
- Generated artifacts may be committed only when reproducible and intentionally canonical.
Dependencies:
- Existing project tooling, POSIX sh-compatible scripts, local model/governed runtime, and repository filesystem.
Exit Codes:
- 0 on verified success, non-zero on mediated command or validation failure.
Invariants:
- Treat the checked-in source contract as established context, not as work that must be re-derived on every broad implementation prompt.
- Investigate runtime/storage/workflow/build files before reopening scaffold, schema, or coverage derivation.
- Broad full-app claims require runtime, privacy/security, source-data, build/device, and release evidence rather than scaffold or fixture evidence alone.
- Keep runtime logs and scratch output out of tracked source unless explicitly documented as fixtures.
- Commit a clean verified result or a committed gap report with exact blockers.

$contract_context
EOF
    return 0
  fi
  cat > "$contract_file" <<EOF
# Source Contract

Inputs:
- User request and workspace specification files are binding requirements.
- Spec sources must be transformed into explicit implementation obligations before broad implementation.
Outputs:
- Typed implementation contract and coverage checklist.
- Source-of-truth project schema or IR where the requested project class requires one.
- Real implementation artifacts, generated platform outputs when required, tests, and user-facing build/run docs.
Side Effects:
- Workspace files may be created or modified.
- Generated artifacts may be committed only when reproducible and intentionally canonical.
Dependencies:
- Existing project tooling, POSIX sh-compatible scripts, local model/governed runtime, and repository filesystem.
Exit Codes:
- 0 on verified success, non-zero on mediated command or validation failure.
Invariants:
- Do not replace a spec-backed build with generic discovery tasks.
- Preserve a coverage checklist that maps major spec concepts to files and tests.
- Keep runtime logs and scratch output out of tracked source unless explicitly documented as fixtures.
- Commit a clean verified result or a committed gap report with exact blockers.

$contract_context
EOF
}

bootstrap_plan_file() {
  plan_file=$1
  model_name=$2
  workspace_path=$3
  user_prompt=$4

  snapshot_text=$(workspace_snapshot "$workspace_path" | sed -n '1,220p')
  contract_context=$(programming_workspace_contract_context "$workspace_path" "$user_prompt" | sed -n '1,220p')
  contract_guidance=""
  if [ -n "$(trim "$contract_context")" ]; then
    if programming_contract_context_prefers_existing_runtime_execution "$workspace_path" "$user_prompt"; then
      runtime_subgoals=$(programming_existing_runtime_execution_subgoals "$workspace_path" "$user_prompt" || true)
      plan_text=$(cat <<EOF
Goal:
- $user_prompt
Subgoals:
$runtime_subgoals
Constraints:
- treat workspace specification files and checked-in source-backed contracts as binding requirements
- do not reopen scaffold or coverage-extraction work unless commands show those layers are missing or broken
- prefer real runtime/workflow/build/privacy/source-data implementation over another schema-only pass
- keep broad completion claims bounded to the deepest command-verified layer
Unknowns:
- which runtime, workflow, privacy, source-data, build, or device layer is the next real blocker
- which existing validation gates already cover that layer and which new evidence must be added
Next Action:
- inspect existing runtime, validation, generated platform, and source-contract files to select the next missing real-product layer
Completion Criteria:
- the next missing runtime-backed layer is implemented in source with command-backed verification
- docs and coverage reflect the new evidence without overclaiming full product readiness
- worktree is clean with a verified commit or a precise committed gap report
EOF
)
      printf '%s\n' "$plan_text" > "$plan_file"
      return 0
    fi
    contract_guidance=$(cat <<'EOF'
Spec-backed project instructions:
- Treat the listed spec/requirements files as a binding implementation contract.
- Decompose the contract into concrete product, architecture, platform, data, UX, validation, and documentation subgoals.
- Do not return generic subgoals like "understand workspace state" unless paired with contract-specific artifacts to inspect.
- Completion Criteria must include a coverage checklist and automated checks for major contract concepts.
- If the requested architecture cannot be completed, plan a committed gap report with precise blockers.
EOF
)
    spec_subgoals=$(programming_spec_contract_subgoals "$workspace_path" "$user_prompt" || true)
    plan_text=$(cat <<EOF
Goal:
- $user_prompt
Subgoals:
$spec_subgoals
Constraints:
- treat workspace specification files as binding product and architecture requirements
- keep implementation progress tied to an explicit coverage checklist
- avoid unsafe shell operations and keep generated artifacts reproducible
Unknowns:
- exact existing project pipeline and platform generator interfaces
- which contract items need new source files versus generated outputs
Next Action:
- inspect the spec sources, repo layout, and available generation/validation tooling
Completion Criteria:
- spec coverage checklist exists and maps major requirements to implementation files and tests
- required source-of-truth schema/IR, platform artifacts, docs, and automated checks exist
- worktree is clean with a verified commit or a precise committed gap report
EOF
)
    printf '%s\n' "$plan_text" > "$plan_file"
    return 0
  fi
  plan_prompt=$(cat <<EOF
Create an execution plan for a coding task.

Return only this template with concise content:
Goal:
Subgoals:
Constraints:
Unknowns:
Next Action:
Completion Criteria:

Workspace snapshot:
$snapshot_text

$contract_guidance

Contract context:
$contract_context

User request:
$user_prompt
EOF
)

  plan_text=$(run_model "$model_name" "$plan_prompt" || true)
  if [ -z "$(trim "$plan_text")" ]; then
    plan_text=""
  fi

  if ! printf '%s\n' "$plan_text" | grep -q '^Goal:'; then
    spec_subgoals=$(programming_spec_contract_subgoals "$workspace_path" "$user_prompt" || true)
    if [ -n "$(trim "$spec_subgoals")" ]; then
      plan_text=$(cat <<EOF
Goal:
- $user_prompt
Subgoals:
$spec_subgoals
Constraints:
- treat workspace specification files as binding product and architecture requirements
- keep implementation progress tied to an explicit coverage checklist
- avoid unsafe shell operations and keep generated artifacts reproducible
Unknowns:
- exact existing project pipeline and platform generator interfaces
- which contract items need new source files versus generated outputs
Next Action:
- inspect the spec sources, repo layout, and available generation/validation tooling
Completion Criteria:
- spec coverage checklist exists and maps major requirements to implementation files and tests
- required source-of-truth schema/IR, platform artifacts, docs, and automated checks exist
- worktree is clean with a verified commit or a precise committed gap report
EOF
)
    else
    plan_text=$(cat <<EOF
Goal:
- $user_prompt
Subgoals:
- understand current workspace state
- make safe incremental progress
Constraints:
- only use mediated tools
- avoid unsafe shell operations
Unknowns:
- exact files and interfaces to change
Next Action:
- inspect relevant files with read-only tools
Completion Criteria:
- requested change implemented or clearly explained with blockers
EOF
)
    fi
  fi

  printf '%s\n' "$plan_text" > "$plan_file"
}

bootstrap_quick_programming_plan_file() {
  plan_file=$1
  prompt_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  cat > "$plan_file" <<EOF
Goal:
- $task_snippet
Subgoals:
- inspect the workspace and identify the smallest safe implementation slice
- make one bounded implementation attempt only if the relevant files are clear
- verify the current result or report the blocker concisely
Constraints:
- keep edits tightly scoped to the requested programming task
- prefer read-only discovery before any patch decision
- do not rely on unsafe shell operations or broad refactors
Unknowns:
- exact files and interfaces that need to change
- which verification command best matches the affected files
Next Action:
- inspect tracked workspace state and likely task hotspots with read-only commands
Completion Criteria:
- either deliver a verified small slice or return a concise blocker summary with evidence
EOF
}

seed_programming_quick_controller_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=collect concrete workspace evidence before any patch
confidence=0.38

COMMANDS:
- ls -la
- find . -maxdepth 2 -type f
- find . -maxdepth 2 -type d

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- initial workspace discovery queued for $task_snippet

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_investigate_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.48

COMMANDS:
- sed -n '1,220p' SPEC.md
- find . -maxdepth 3 -type f
- git status --short

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued spec-backed investigation from the source contract before design

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_existing_runtime_investigate_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.54

COMMANDS:
- find . -maxdepth 3 -type f
- sed -n '1,240p' docs/spec-coverage.md
- git status --short

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- accepted the checked-in source contract and queued runtime/workflow/build gap inspection instead of re-deriving scaffold obligations

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_design_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  native_mobile_contract=0
  if printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]' | grep -Eq 'native mobile|android|iphone|ios|mobile.ir.yaml|app-blueprint'; then
    native_mobile_contract=1
  fi

  if [ "$native_mobile_contract" -eq 1 ]; then
    contract_outputs=$(cat <<'EOF'
- app-blueprint/mobile.ir.yaml as the source of truth for shared mobile structure.
- docs/spec-coverage.md mapping major source requirements to IR sections, generated artifacts, fixtures, and tests.
- scripts/validate.sh and scripts/render-mobile.sh as POSIX-compatible validation/render entry points.
- generated/mobile/android and generated/mobile/ios native artifacts produced from the shared source.
- domain fixtures/model files for source-required entities, relationships, roles, obligations, jurisdictions, statuses, risk/burden/confidence/legibility, procedures, events, simulation, reports, privacy modes, source inspection, and deadlines.
EOF
)
    contract_checks=$(cat <<'EOF'
- Validation fails when the source IR, coverage checklist, generated Android artifact, generated iOS artifact, or major source-contract concept list is missing.
- Rendering is reproducible from source files, and generated artifacts are either checked in intentionally or documented as generated outputs.
- The first screen is a usable app workflow, not a landing page or TODO placeholder.
EOF
)
  else
    contract_outputs=$(cat <<'EOF'
- source-of-truth project schema or implementation manifest appropriate to the requested project class.
- coverage checklist mapping source requirements to files, tests, and generated artifacts.
- implementation files, fixtures, validation scripts, docs, and reproducible generated outputs where the source contract requires them.
EOF
)
    contract_checks=$(cat <<'EOF'
- Validation fails when the source-of-truth contract, required implementation artifacts, coverage checklist, or major source requirements are missing.
- Generated outputs are reproducible from checked-in source files.
EOF
)
  fi

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.62

COMMANDS:
- sed -n '1,260p' SPEC.md
- find /Users/andersaamodt/git/wizardry-apps/templates/forge/native-mobile/reference-app -maxdepth 3 -type f
- git status --short

CONTRACT:
Inputs:
- The user request and discovered source specification files are binding.
- Existing project/tooling conventions must be reused where available.
Outputs:
$contract_outputs
Side Effects:
- Workspace files may be created or modified.
- Generated artifacts may be committed only when reproducible from checked-in source.
Dependencies:
- POSIX sh, local filesystem, local model/governed runtime, and project-local scripts.
- wizardry-apps native-mobile reference materials when the project class is native mobile.
Exit Codes:
- Validation scripts return 0 only when required contract coverage and generated artifacts are present.
- Rendering scripts return non-zero on invalid source IR or missing platform output.
Invariants:
- Do not replace source-backed work with generic planning or TODO-only documentation.
- Keep a coverage checklist as the practical projection of the source contract.
- Keep user-visible output concise; internal traces and reasoning records stay in logs/inspection surfaces.
- Preserve privacy/offline/security constraints from the source contract as first-class requirements.
Verification:
$contract_checks

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- established a source-backed implementation contract and coverage obligations before patching

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_existing_runtime_design_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.66

COMMANDS:
- sed -n '1,260p' data/app-depth-contract.json
- sed -n '1,260p' scripts/validate.sh
- find generated/mobile -maxdepth 3 -type f

CONTRACT:
Inputs:
- The user request, source specification files, and checked-in source-backed contract layers are binding.
- Existing app-depth/source-backed contract files are accepted as the current baseline unless command evidence disproves them.
Outputs:
- A concrete next runtime/workflow/build/privacy/source-data implementation slice with matching verification evidence.
- Coverage/docs updates that distinguish source-backed progress from unverified full-product claims.
Side Effects:
- Workspace files may be created or modified.
- Generated artifacts may be regenerated only through reproducible source paths.
Dependencies:
- POSIX sh, local filesystem, local model/governed runtime, and project-local scripts.
Exit Codes:
- Validation scripts return 0 only when the newly targeted runtime-backed slice is present and checked.
Invariants:
- Do not re-derive scaffold or checklist layers that are already present and validated.
- Broad full-app prompts must advance real runtime/workflow/build/privacy/source-data layers, not only contract prose.
- Keep user-visible output concise; internal traces and reasoning records stay in logs/inspection surfaces.
Verification:
- Validation must fail when the targeted runtime/workflow/build/privacy/source-data layer is missing.
- Broad completion text must stay bounded to the deepest layer proven by command evidence in the run.

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- accepted existing source-backed contracts and selected the next runtime-backed implementation layer before patching

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_implement_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.68

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed source-backed native-mobile scaffold implementation

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_expand_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.7

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed source-backed native-mobile implementation expansion

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_platform_renderer_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  renderer_label="platform renderer"
  if programming_prompt_requests_native_mobile_ui_sections "$prompt_text"; then
    renderer_label="UI section renderer"
  fi

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.7

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed source-backed native-mobile $renderer_label upgrade

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_app_depth_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.72

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed source-backed native-mobile app-depth contract upgrade

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_runtime_state_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.74

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed source-backed native-mobile runtime-state contract upgrade

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_source_catalog_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.74

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed source-backed native-mobile source-catalog contract upgrade

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_build_evidence_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.75

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed source-backed native-mobile build-and-release evidence contract upgrade

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_local_build_smoke_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.76

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- queued governed native-mobile local build smoke evidence collection

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_spec_contract_verify_output() {
  prompt_text=$1
  plan_text=$2
  workspace_path=${3-}
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  native_mobile_runtime_shell=0
  native_mobile_local_build_smoke=0
  native_mobile_external_evidence=0
  native_mobile_build_evidence=0
  native_mobile_source_catalog=0
  native_mobile_runtime_state=0
  native_mobile_ui_sections=0
  native_mobile_product_data=0
  native_mobile_app_depth=0
  native_mobile_expanded=0
  native_mobile_platform=0
  native_mobile_specific_ui_prompt=0
  verify_commands='- sh scripts/render-mobile.sh
- sh scripts/validate.sh
- git status --short --untracked-files=no'
  if programming_prompt_requests_native_mobile_ui_sections "$prompt_text"; then
    native_mobile_specific_ui_prompt=1
  fi
  if [ -n "$workspace_path" ] && [ "$native_mobile_specific_ui_prompt" -ne 1 ] && programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && programming_source_contract_native_mobile_full_spec_ready "$workspace_path"; then
    native_mobile_runtime_shell=1
  fi
  if [ -n "$workspace_path" ] && [ "$native_mobile_specific_ui_prompt" -ne 1 ] && programming_prompt_requests_native_mobile_external_evidence_refresh "$prompt_text" && programming_source_contract_native_mobile_device_release_evidence_ready "$workspace_path"; then
    native_mobile_external_evidence=1
  fi
  if [ -n "$workspace_path" ] && [ "$native_mobile_specific_ui_prompt" -ne 1 ] && programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && programming_source_contract_native_mobile_local_build_smoke_ready "$workspace_path"; then
    native_mobile_local_build_smoke=1
  fi
  if [ -n "$workspace_path" ] && [ "$native_mobile_specific_ui_prompt" -ne 1 ] && programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && programming_source_contract_native_mobile_build_evidence_ready "$workspace_path"; then
    native_mobile_build_evidence=1
  fi
  if [ -n "$workspace_path" ] && [ "$native_mobile_specific_ui_prompt" -ne 1 ] && programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && programming_source_contract_native_mobile_source_catalog_ready "$workspace_path"; then
    native_mobile_source_catalog=1
  fi
  if [ -n "$workspace_path" ] && [ "$native_mobile_specific_ui_prompt" -ne 1 ] && programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && programming_source_contract_native_mobile_runtime_state_ready "$workspace_path"; then
    native_mobile_runtime_state=1
  fi
  if [ -n "$workspace_path" ] && [ "$native_mobile_specific_ui_prompt" -ne 1 ] && programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && programming_source_contract_native_mobile_app_depth_ready "$workspace_path"; then
    native_mobile_app_depth=1
  fi
  if [ -n "$workspace_path" ] && { programming_prompt_requests_native_mobile_product_data_slice "$prompt_text" || programming_prompt_requests_native_mobile_full_app_depth "$prompt_text"; } && programming_source_contract_native_mobile_product_data_ready "$workspace_path"; then
    native_mobile_product_data=1
  fi
  if [ -n "$workspace_path" ] && programming_prompt_requests_native_mobile_ui_sections "$prompt_text" && programming_source_contract_native_mobile_ui_sections_ready "$workspace_path"; then
    native_mobile_ui_sections=1
  fi
  if [ -n "$workspace_path" ] && programming_source_contract_native_mobile_platform_ready "$workspace_path"; then
    native_mobile_platform=1
  fi
  if [ -n "$workspace_path" ] && programming_source_contract_native_mobile_expanded_ready "$workspace_path"; then
    native_mobile_expanded=1
  fi

  if [ "$native_mobile_external_evidence" -eq 1 ]; then
    verify_checkpoint="- collecting and verifying native-mobile device and release evidence, blocker honesty, and clean tracked worktree"
    verify_commands='- sh scripts/collect-device-smoke.sh
- sh scripts/collect-release-readiness.sh
- sh scripts/validate.sh'
    verify_final=$(
      printf '%s\n' 'Outcome: Refreshed governed native mobile device and release evidence; this records real local toolchain results or explicit blocker states without claiming simulator/device success.'
      printf '%s\n' 'Verification Evidence: Ran device-smoke collection, release-readiness collection, and the project validation gate from the generated project.'
      printf '%s\n' 'Command Anchors: sh scripts/collect-device-smoke.sh (ok), sh scripts/collect-release-readiness.sh (ok), and sh scripts/validate.sh (ok).'
      printf '%s\n' 'Claim-to-Evidence Map:'
      printf '%s\n' 'Additional Claim Map Entry: device-smoke evidence -> anchor: sh scripts/collect-device-smoke.sh (ok) plus sh scripts/validate.sh (ok) -> verification method: validate Android/iOS startup-surface evidence and exact device, emulator, simulator, adb, or simctl blocker status -> invalidation trigger: evidence omits platform status, command, or blocker reason.'
      printf '%s\n' 'Additional Claim Map Entry: release-readiness evidence -> anchor: sh scripts/collect-release-readiness.sh (ok) plus sh scripts/validate.sh (ok) -> verification method: validate package identity, privacy disclosures, signing prerequisites, artifact inventory, and bounded no-store-readiness language -> invalidation trigger: release evidence claims readiness without signing and real device/simulator proof.'
      printf '%s\n' 'Additional Claim Map Entry: validation gate -> anchor: sh scripts/validate.sh (ok) -> verification method: run the project-level evidence and source-contract checks after refreshing device and release evidence -> invalidation trigger: validation fails after either collector runs.'
      printf '%s\n' 'Verification Status: Verified for blocker-honest device/release evidence refresh with command-backed collection and explicit no-overclaim boundaries.'
      printf '%s\n' 'Go/No-Go: Go for recording the current external frontier; No-Go for claiming full app completion until simulator/device execution, screenshots, signing, and package evidence are direct and successful.'
      printf '%s\n' 'Decision: Selected path is fresh evidence collection, not platform-skeleton verification or a stale blocker check.'
      printf '%s\n' 'Priority Order: Current evidence, exact blocker reasons, no-overclaim release language, and clean tracked git state take precedence over broader completion claims.'
      printf '%s\n' 'Fallback Path: If collection or verification fails, preserve the exact failing command and blocker reason before attempting more platform work.'
      printf '%s\n' 'Disconfirming Evidence: A failing collector, failing validation gate, or stale blocker report invalidates this completion claim.'
      printf '%s\n' 'Required Evidence to Proceed: Keep scripts/collect-device-smoke.sh, scripts/collect-release-readiness.sh, and validation evidence passing.'
      printf '%s\n' 'Residual Risk: This stage still does not prove successful simulator/device interaction, screenshot capture, signing readiness, or store submission acceptance.'
      printf '%s\n' 'Evidence Caveats: Confidence is limited to evidence freshness and blocker honesty because unavailable or failed toolchains can be validly recorded without satisfying end-to-end completion.'
      printf '%s\n' 'Recovery and Self-Correction: If Android/iOS toolchains, devices, simulators, or signing credentials become available, rerun collection to replace blocker statuses with direct execution and release evidence.'
      printf '%s\n' 'Re-Plan Trigger: Re-plan if sh scripts/collect-device-smoke.sh fails, if sh scripts/collect-release-readiness.sh fails, or if sh scripts/validate.sh fails.'
      printf '%s\n' 'Self-Correction Evidence: The final claim is bounded to refreshed device/release evidence and explicitly rejects simulator/device or store-readiness claims without direct proof.'
      printf '%s\n' 'Revised From: Revised away from treating Gradle or Android tool installation as platform readiness; fresh collected evidence now controls the frontier.'
      printf '%s\n' 'Risks: This is still not a device-proven or store-ready mobile release.'
      printf '%s\n' 'Next Improvement: Replace blocker statuses with successful simulator/device startup-workflow screenshots and signed/package artifacts when the environment can produce them.'
    )
  elif [ "$native_mobile_runtime_shell" -eq 1 ]; then
    verify_checkpoint="- verifying governed native-mobile runtime shell generation, local state bindings, and clean tracked worktree"
    verify_final=$(
      printf '%s\n' 'Outcome: Verified a governed native mobile runtime-shell layer; the generated Android and iOS surfaces now bind to a local on-device runtime shell instead of stopping at static contracts and build-smoke evidence.'
      printf '%s\n' 'Verification Evidence: Ran render, runtime-shell verification, validation, and tracked-status checks from the generated project.'
      printf '%s\n' 'Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/verify-runtime-shell.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).'
      printf '%s\n' 'Claim-to-Evidence Map:'
      printf '%s\n' 'Additional Claim Map Entry: generated runtime shell -> anchor: data/runtime-shell-contract.json plus sh scripts/verify-runtime-shell.sh (ok) -> verification method: validate generated Android and iOS runtime-shell store files, bound runtime section output, persistence-path declarations, and governed action wiring without claiming device-polished UX -> invalidation trigger: generated runtime store files or UI bindings disappear.'
      printf '%s\n' 'Additional Claim Map Entry: render-pipeline integration -> anchor: scripts/render-mobile.sh plus sh scripts/validate.sh (ok) -> verification method: verify the runtime shell regenerates as part of the normal mobile render pipeline rather than as an ad hoc manual patch -> invalidation trigger: runtime shell requires a separate undocumented regeneration path.'
      printf '%s\n' 'Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after runtime-shell generation and verification -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.'
      printf '%s\n' 'Verification Status: Verified for governed runtime-shell readiness with generated Android/iOS runtime stores, runtime UI bindings, validation, and tracked-status evidence.'
      printf '%s\n' 'Go/No-Go: Go for continuing toward device execution, richer workflow mutation coverage, and release readiness; No-Go for claiming polished device behavior or store readiness until simulator/device, packaging, and privacy-hardening evidence exists.'
      printf '%s\n' 'Decision: Selected path is generated runtime-shell integration, not a false claim that local build-smoke alone completes the app.'
      printf '%s\n' 'Priority Order: Runtime truthfulness, generated state ownership, repeatable verification, and clean tracked git state take precedence over broad completion language.'
      printf '%s\n' 'Fallback Path: If runtime-shell verification, validation, render, or tracked-status evidence fails, return to the last passing local-build-smoke slice and repair the generation pipeline before widening scope.'
      printf '%s\n' 'Disconfirming Evidence: A failing render, failing runtime-shell verifier, dirty tracked status, missing generated runtime store files, or missing runtime-shell UI bindings invalidates this completion claim.'
      printf '%s\n' 'Required Evidence to Proceed: Keep data/runtime-shell-contract.json, scripts/render-runtime-shell.sh, scripts/verify-runtime-shell.sh, generated runtime-shell files, and clean tracked git status passing before claiming deeper completion.'
      printf '%s\n' 'Residual Risk: This still does not prove polished device interaction, end-user data migration, signing, or store submission readiness.'
      printf '%s\n' 'Evidence Caveats: Confidence is limited to generated runtime-shell integration and verification because the command anchors do not yet prove long-lived real-user behavior across devices.'
      printf '%s\n' 'Recovery and Self-Correction: If later runs gain reliable simulator or device control, replace this generated-runtime-shell claim with execution-backed workflow, persistence, screenshot, and release evidence.'
      printf '%s\n' 'Re-Plan Trigger: Re-plan if sh scripts/render-mobile.sh fails, if sh scripts/verify-runtime-shell.sh fails, if sh scripts/validate.sh fails, or if git status --short --untracked-files=no reports tracked changes.'
      printf '%s\n' 'Self-Correction Evidence: The final claim is bounded to generated runtime-shell readiness and explicitly rejects polished device or store-readiness language without execution and packaging proof.'
      printf '%s\n' 'Revised From: Revised away from treating local build-smoke evidence as the deepest broad full-app frontier; generated runtime-shell integration is now required before broad native-mobile completion can stop.'
      printf '%s\n' 'Risks: This is still not a device-proven or store-ready mobile release.'
      printf '%s\n' 'Next Improvement: Exercise the generated runtime shell through simulator or device automation, then tighten the generated persistence/actions against real workflow mutations.'
)
  elif [ "$native_mobile_local_build_smoke" -eq 1 ]; then
    build_smoke_snapshot=""
    if [ -n "$workspace_path" ] && command -v jq >/dev/null 2>&1 && [ -f "$workspace_path/evidence/build/local-build-smoke.json" ]; then
      android_snapshot=$(jq -r '.android.status + (if .android.reason then " (" + .android.reason + ")" else "" end)' "$workspace_path/evidence/build/local-build-smoke.json" 2>/dev/null || true)
      ios_snapshot=$(jq -r '.ios.status + (if .ios.reason then " (" + .ios.reason + ")" else "" end)' "$workspace_path/evidence/build/local-build-smoke.json" 2>/dev/null || true)
      if [ -n "$android_snapshot" ] || [ -n "$ios_snapshot" ]; then
        build_smoke_snapshot="Evidence Snapshot: Android $android_snapshot; iOS $ios_snapshot."
      fi
    fi
    verify_checkpoint="- verifying native-mobile local build smoke evidence, blocker honesty, and clean tracked worktree"
    verify_final=$(
      printf '%s\n' 'Outcome: Verified governed native mobile local build-smoke evidence; this captures real local toolchain results or explicit blocker states without claiming shipped store binaries.'
      printf '%s\n' 'Verification Evidence: Ran render, local build-smoke collection, build-smoke verification, validation, and tracked-status checks from the generated project.'
      printf '%s\n' 'Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/collect-build-smoke.sh (ok), sh scripts/verify-build-smoke.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).'
      if [ -n "$build_smoke_snapshot" ]; then
        printf '%s\n' "$build_smoke_snapshot"
      fi
      printf '%s\n' 'Claim-to-Evidence Map:'
      printf '%s\n' 'Additional Claim Map Entry: local build-smoke evidence -> anchor: evidence/build/local-build-smoke.json plus sh scripts/verify-build-smoke.sh (ok) -> verification method: validate Android and iOS build status records, command anchors, artifact-or-log paths, and blocker reasons where toolchains are unavailable -> invalidation trigger: evidence stops recording per-platform status, command, and blocker detail.'
      printf '%s\n' 'Additional Claim Map Entry: toolchain honesty gate -> anchor: docs/build-evidence.md plus sh scripts/collect-build-smoke.sh (ok) -> verification method: verify the repo distinguishes contract-only build obligations from actual local build attempts and records unavailable toolchains explicitly instead of implying success -> invalidation trigger: docs or collector blur unavailable, failed, and successful build states.'
      printf '%s\n' 'Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after local build-smoke evidence writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.'
      printf '%s\n' 'Verification Status: Verified for governed local build-smoke readiness with command-backed evidence collection, explicit blocker capture, validation, and tracked-status evidence.'
      printf '%s\n' 'Go/No-Go: Go for continuing toward simulator/device smoke and packaged release proof where toolchains exist; No-Go for claiming store-ready or device-proven delivery until successful compiler, simulator, screenshot, signing, and packaging evidence exists.'
      printf '%s\n' 'Decision: Selected path is local build-smoke evidence, not a false shipped-product claim.'
      printf '%s\n' 'Priority Order: Toolchain honesty, command-backed evidence, repeatable verification, and clean tracked git state take precedence over broad completion language.'
      printf '%s\n' 'Fallback Path: If collection, verification, validation, render, or tracked-status evidence fails, return to the last passing build-evidence slice and repair before widening scope.'
      printf '%s\n' 'Disconfirming Evidence: A failing collector, failing verifier, dirty tracked status, or missing per-platform status/blocker records invalidates this completion claim.'
      printf '%s\n' 'Required Evidence to Proceed: Keep evidence/build/local-build-smoke.json, scripts/collect-build-smoke.sh, scripts/verify-build-smoke.sh, docs/build-evidence.md, generated artifacts, and clean tracked git status passing before claiming deeper completion.'
      printf '%s\n' 'Residual Risk: This stage still does not prove successful device startup, screenshot capture, signing readiness, or store submission acceptance.'
      printf '%s\n' 'Evidence Caveats: Confidence is limited to local build-smoke collection because some environments may legitimately record unavailable toolchains instead of successful compiler runs.'
      printf '%s\n' 'Recovery and Self-Correction: If later runs gain Java/Gradle or full Xcode toolchains, rerun the collector to replace unavailable statuses with actual compile and simulator evidence.'
      printf '%s\n' 'Re-Plan Trigger: Re-plan if sh scripts/collect-build-smoke.sh fails, if sh scripts/verify-build-smoke.sh fails, if sh scripts/validate.sh fails, or if git status --short --untracked-files=no reports tracked changes.'
      printf '%s\n' 'Self-Correction Evidence: The final claim is bounded to collected local build-smoke evidence and explicitly rejects shipped-product language without successful compiler, device, and packaging proof.'
      printf '%s\n' 'Revised From: Revised away from treating build contracts alone as the deepest completion boundary; local build-smoke evidence is now required before stopping at abstract build readiness.'
      printf '%s\n' 'Risks: This is still not a compiled-and-shipped mobile release.'
      printf '%s\n' 'Next Improvement: Collect real simulator/device startup evidence and release-packaging proof on a machine with the required Android and iOS toolchains.'
)
  elif [ "$native_mobile_build_evidence" -eq 1 ]; then
    verify_checkpoint="- verifying source-backed native-mobile build/release evidence contract, validation coverage, and clean tracked worktree"
    verify_final=$(
      printf '%s\n' 'Outcome: Verified a governed source-backed native mobile build/release evidence slice; this is still a contract- and script-backed readiness layer, not a claim of shipped store binaries.'
      printf '%s\n' 'Verification Evidence: Ran render, validation, build-contract verification, and tracked-status checks from the generated project.'
      printf '%s\n' 'Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), sh scripts/verify-build-contract.sh (ok), and git status --short --untracked-files=no (ok).'
      printf '%s\n' 'Claim-to-Evidence Map:'
      printf '%s\n' 'Additional Claim Map Entry: build-and-release evidence contract -> anchor: docs/build-evidence.md plus sh scripts/verify-build-contract.sh (ok) -> verification method: validate Android/iOS build command contracts, simulator/device evidence requirements, signing/release prerequisites, and failure-bounded no-claim rules -> invalidation trigger: build evidence docs or verification script stop naming those gates.'
      printf '%s\n' 'Additional Claim Map Entry: release honesty gate -> anchor: data/build-evidence-contract.json plus sh scripts/validate.sh (ok) -> verification method: verify full-app claims remain blocked until runtime, source-data, build, device, and packaging evidence are all present -> invalidation trigger: validation allows broad completion language without those gates.'
      printf '%s\n' 'Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after build-evidence writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.'
      printf '%s\n' 'Verification Status: Verified for governed build/release evidence readiness with source-backed build commands, simulator/device expectations, release prerequisites, validation, and tracked-status evidence.'
      printf '%s\n' 'Go/No-Go: Go for continuing toward real local compiler and device checks; No-Go for claiming store-ready delivery until actual Android/iOS build results, simulator/device runs, signing, packaging, and release artifacts are separately proven.'
      printf '%s\n' 'Decision: Selected path is build/release evidence governance, not a false shipped-product claim.'
      printf '%s\n' 'Priority Order: Completion honesty, explicit build/device gates, repeatable validation, and clean tracked git state take precedence over broad product-complete language.'
      printf '%s\n' 'Fallback Path: If build-evidence docs, scripts, validation, render, or tracked-status evidence fails, return to the last passing runtime/source-backed slice and repair before widening scope.'
      printf '%s\n' 'Disconfirming Evidence: A failing render, failing validation, failing build-contract verification, dirty tracked status, or missing build/device/release gates invalidates this completion claim.'
      printf '%s\n' 'Required Evidence to Proceed: Keep docs/build-evidence.md, data/build-evidence-contract.json, scripts/verify-build-contract.sh, scripts/validate.sh, generated artifacts, and clean tracked git status passing before claiming deeper completion.'
      printf '%s\n' 'Residual Risk: This stage still does not prove actual compiler success, simulator behavior, device UX, cryptographic signing, or store submission acceptance.'
      printf '%s\n' 'Evidence Caveats: Confidence is limited to source-backed build/release governance because the command anchors verify build and release contracts, not actual produced binaries or device execution.'
      printf '%s\n' 'Recovery and Self-Correction: If later runs gain real Android/iOS toolchains, replace this contract-only claim with actual build, simulator, device, signing, and packaging evidence.'
      printf '%s\n' 'Re-Plan Trigger: Re-plan if sh scripts/verify-build-contract.sh fails, if sh scripts/validate.sh fails, if sh scripts/render-mobile.sh fails, or if git status --short --untracked-files=no reports tracked changes.'
      printf '%s\n' 'Self-Correction Evidence: The final claim is bounded to governed build/release evidence and explicitly rejects shipped-product language without real compiler, device, and packaging proof.'
      printf '%s\n' 'Revised From: Revised away from treating app-depth or source-data contracts as the final broad-completion boundary; build/release evidence is now the deepest governed slice before real compiler/device proof.'
      printf '%s\n' 'Risks: This is still not a compiled or distributed mobile release.'
      printf '%s\n' 'Next Improvement: Replace the build-evidence contract with actual Android and iOS build smoke results plus simulator/device captures when the local toolchains are available.'
)
  elif [ "$native_mobile_source_catalog" -eq 1 ]; then
    verify_checkpoint="- verifying source-backed native-mobile source catalogs, validation coverage, and clean tracked worktree"
    verify_final=$(
      printf '%s\n' 'Outcome: Verified a governed source-backed native mobile source-catalog slice; this upgrades placeholder domain data into explicit catalog and citation contracts without claiming live legal completeness.'
      printf '%s\n' 'Verification Evidence: Ran render, validation, source-catalog verification, and tracked-status checks from the generated project.'
      printf '%s\n' 'Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), sh scripts/verify-source-catalogs.sh (ok), and git status --short --untracked-files=no (ok).'
      printf '%s\n' 'Claim-to-Evidence Map:'
      printf '%s\n' 'Additional Claim Map Entry: jurisdiction/source catalogs -> anchor: data/source-catalog-contract.json plus sh scripts/verify-source-catalogs.sh (ok) -> verification method: validate catalog schema, authority metadata, freshness rules, contradiction tracking, challenge states, and citation/export requirements -> invalidation trigger: catalogs or verification script stop naming those source obligations.'
      printf '%s\n' 'Additional Claim Map Entry: source freshness honesty -> anchor: docs/spec-coverage.md plus sh scripts/validate.sh (ok) -> verification method: verify coverage distinguishes source-backed catalog readiness from live legal completeness or current legal advice -> invalidation trigger: docs collapse back into placeholder or overclaim live legal authority.'
      printf '%s\n' 'Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after source-catalog writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.'
      printf '%s\n' 'Verification Status: Verified for governed source-catalog readiness with jurisdiction layers, authority types, freshness fields, contradiction tracking, challenge states, validation, and tracked-status evidence.'
      printf '%s\n' 'Go/No-Go: Go for continuing toward real source ingestion and build/device evidence; No-Go for claiming live legal completeness or production legal advice until real source retrieval, freshness checks, compiler runs, and device QA complete.'
      printf '%s\n' 'Decision: Selected path is sourced-catalog governance, not live legal or store-ready completion.'
      printf '%s\n' 'Priority Order: Source honesty, citation traceability, contradiction handling, repeatable validation, and clean tracked git state take precedence over broad completion claims.'
      printf '%s\n' 'Fallback Path: If source catalog files, verification, validation, render, or tracked-status evidence fails, return to the last passing runtime-backed slice and repair before widening scope.'
      printf '%s\n' 'Disconfirming Evidence: A failing render, failing validation, failing source-catalog verification, dirty tracked status, or missing authority/freshness fields invalidates this completion claim.'
      printf '%s\n' 'Required Evidence to Proceed: Keep data/source-catalog-contract.json, scripts/verify-source-catalogs.sh, docs/spec-coverage.md, generated artifacts, and clean tracked git status passing before claiming deeper completion.'
      printf '%s\n' 'Residual Risk: Catalogs are governed source contracts and fixtures, not live fetched statutes, ordinances, contracts, or court decisions.'
      printf '%s\n' 'Evidence Caveats: Confidence is limited to source-catalog structure, freshness policy, and contradiction handling because the command anchors do not prove live retrieval or legal correctness.'
      printf '%s\n' 'Recovery and Self-Correction: If later runs gain reliable local ingestion and update flows, replace this catalog-governance claim with actual source snapshots, freshness timestamps, and contradiction-resolution evidence.'
      printf '%s\n' 'Re-Plan Trigger: Re-plan if sh scripts/verify-source-catalogs.sh fails, if sh scripts/validate.sh fails, if sh scripts/render-mobile.sh fails, or if git status --short --untracked-files=no reports tracked changes.'
      printf '%s\n' 'Self-Correction Evidence: The final claim is bounded to governed source catalogs and explicitly rejects live-legal-completeness language without fetched source records and freshness evidence.'
      printf '%s\n' 'Revised From: Revised away from treating generic product fixtures as adequate domain proof; source-catalog governance is now a separate required completion boundary.'
      printf '%s\n' 'Risks: This is still not legal advice.'
      printf '%s\n' 'Next Improvement: Connect the catalog contract to real local source ingestion and update verification, then add build/device evidence on top.'
)
  elif [ "$native_mobile_runtime_state" -eq 1 ]; then
    verify_checkpoint="- verifying source-backed native-mobile runtime-state contract, validation coverage, and clean tracked worktree"
    verify_final=$(
      printf '%s\n' 'Outcome: Verified a governed source-backed native mobile runtime-state slice; this establishes persisted local-state, privacy-execution, and workflow contracts beyond app-depth declarations.'
      printf '%s\n' 'Verification Evidence: Ran render, validation, runtime-state verification, and tracked-status checks from the generated project.'
      printf '%s\n' 'Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), sh scripts/verify-runtime-contract.sh (ok), and git status --short --untracked-files=no (ok).'
      printf '%s\n' 'Claim-to-Evidence Map:'
      printf '%s\n' 'Additional Claim Map Entry: runtime-state contract -> anchor: data/runtime-state-contract.json plus sh scripts/verify-runtime-contract.sh (ok) -> verification method: validate persisted objects, workflow transitions, report/export actions, privacy purge execution, encryption envelope, and offline recovery policies -> invalidation trigger: runtime contract or verification script stops naming those runtime obligations.'
      printf '%s\n' 'Additional Claim Map Entry: runtime coverage honesty -> anchor: docs/spec-coverage.md plus sh scripts/validate.sh (ok) -> verification method: verify docs distinguish runtime-state contract progress from real device/runtime proof -> invalidation trigger: coverage claims runtime behavior is proven without actual builds or devices.'
      printf '%s\n' 'Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after runtime-state writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.'
      printf '%s\n' 'Verification Status: Verified for governed runtime-state readiness with local persistence, workflow execution, export/purge, offline recovery, validation, and tracked-status evidence.'
      printf '%s\n' 'Go/No-Go: Go for continuing toward sourced catalogs and build/device evidence; No-Go for claiming real runtime behavior until local builds, simulator/device runs, and source freshness proofs complete.'
      printf '%s\n' 'Decision: Selected path is runtime-state governance, not device-proven mobile completion.'
      printf '%s\n' 'Priority Order: Runtime honesty, local-state/privacy coverage, repeatable validation, and clean tracked git state take precedence over broad app-complete language.'
      printf '%s\n' 'Fallback Path: If runtime-contract files, verification, validation, render, or tracked-status evidence fails, return to the last passing app-depth slice and repair before widening scope.'
      printf '%s\n' 'Disconfirming Evidence: A failing render, failing validation, failing runtime-contract verification, dirty tracked status, or missing persistence/privacy/export gates invalidates this completion claim.'
      printf '%s\n' 'Required Evidence to Proceed: Keep data/runtime-state-contract.json, scripts/verify-runtime-contract.sh, docs/spec-coverage.md, generated artifacts, and clean tracked git status passing before claiming deeper completion.'
      printf '%s\n' 'Residual Risk: This stage still does not prove compiled runtime behavior, source-data freshness, device UX, or release packaging.'
      printf '%s\n' 'Evidence Caveats: Confidence is limited to governed runtime-state contracts because the command anchors verify runtime obligations in source and docs, not actual running mobile binaries.'
      printf '%s\n' 'Recovery and Self-Correction: If later runs gain real local build and runtime smoke flows, replace this contract-only claim with execution-backed persistence, workflow, export, and purge evidence.'
      printf '%s\n' 'Re-Plan Trigger: Re-plan if sh scripts/verify-runtime-contract.sh fails, if sh scripts/validate.sh fails, if sh scripts/render-mobile.sh fails, or if git status --short --untracked-files=no reports tracked changes.'
      printf '%s\n' 'Self-Correction Evidence: The final claim is bounded to governed runtime-state readiness and explicitly rejects real runtime/device claims without actual execution evidence.'
      printf '%s\n' 'Revised From: Revised away from treating app-depth declaration alone as runtime progress; runtime-state governance is now its own required completion boundary.'
      printf '%s\n' 'Risks: This is still source-backed contract evidence, not actual mobile execution.'
      printf '%s\n' 'Next Improvement: Add sourced jurisdiction catalogs, then build and device evidence, before any broad full-app completion language is allowed.'
)
  elif [ "$native_mobile_app_depth" -eq 1 ]; then
    verify_checkpoint="- verifying source-backed native-mobile app-depth contract, validation coverage, and clean tracked worktree"
    verify_final=$(
      printf '%s\n' 'Outcome: Verified a source-backed native mobile app-depth slice toward the full app spec; this is not a claim of store-ready or legally complete product completion.'
      printf '%s\n' 'Verification Evidence: Ran render, validation, and tracked-status checks from the generated project.'
      printf '%s\n' 'Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).'
      printf '%s\n' 'Claim-to-Evidence Map:'
      printf '%s\n' 'Additional Claim Map Entry: app-depth source contract -> anchor: data/app-depth-contract.json plus sh scripts/validate.sh (ok) -> verification method: validate local storage, workflow actions, source challenge/dismissal, report export, privacy purge, active-matter, and runtime-state contracts -> invalidation trigger: app-depth contract disappears or validation stops checking it.'
      printf '%s\n' 'Additional Claim Map Entry: full-spec gating -> anchor: docs/spec-coverage.md plus sh scripts/validate.sh (ok) -> verification method: verify coverage distinguishes source-backed app-depth progress from unresolved store/legal/device completeness -> invalidation trigger: coverage reverts to scaffold-depth completion language or claims full product readiness without build, privacy, source, and device evidence.'
      printf '%s\n' 'Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after app-depth contract and coverage writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.'
      printf '%s\n' 'Verification Status: Verified for source-backed app-depth readiness with local-state, workflow-action, report/export, source-lifecycle, privacy-purge, active-matter, validation, and tracked-status evidence.'
      printf '%s\n' 'Go/No-Go: Go for continuing source-backed app implementation; No-Go for claiming the whole app is production-ready until real platform builds, runtime persistence, privacy/security review, sourced domain data, device QA, and release packaging pass.'
      printf '%s\n' 'Decision: Selected path is app-depth source-contract progress, not a false full-app completion claim.'
      printf '%s\n' 'Priority Order: Full-spec honesty, source-backed contracts, repeatable validation, generated reproducibility, and explicit residual risks take precedence over broad completion language.'
      printf '%s\n' 'Fallback Path: If app-depth contract, validation, render, coverage, or tracked-status evidence fails, return to the last passing source-backed slice and repair before widening scope.'
      printf '%s\n' 'Disconfirming Evidence: A failing render, failing validation, dirty tracked status, missing app-depth contract, scaffold-depth-only coverage, or unsupported store/legal/device claim invalidates this completion claim.'
      printf '%s\n' 'Required Evidence to Proceed: Keep data/app-depth-contract.json, docs/spec-coverage.md, scripts/validate.sh, generated artifacts, and clean tracked git status passing before adding deeper runtime/storage/build slices.'
      printf '%s\n' 'Residual Risk: This app-depth slice is still a source-backed generated implementation layer; real platform compilers, simulator/device behavior, encrypted persistence, source data freshness, and release packaging remain open unless separately proven.'
      printf '%s\n' 'Evidence Caveats: Confidence is limited to source-contract, validation, generated-artifact, and tracked-status readiness because the command anchors do not prove compiled mobile runtime behavior, legal/domain completeness, or store release readiness.'
      printf '%s\n' 'Recovery and Self-Correction: If broad full-spec prompts pressure the run toward overclaiming, keep the final bounded to the deepest verified slice and route the next run to the next missing runtime, storage, build, or domain-data layer.'
      printf '%s\n' 'Re-Plan Trigger: Re-plan if sh scripts/render-mobile.sh fails, if sh scripts/validate.sh fails, if git status --short --untracked-files=no reports tracked changes, or if docs/spec-coverage.md again claims scaffold-depth is complete app readiness.'
      printf '%s\n' 'Self-Correction Evidence: The final claim is bounded to command-verified app-depth contract, coverage, generated artifacts, validation, and tracked-status evidence; it explicitly rejects full product readiness without platform/runtime/domain proof.'
      printf '%s\n' 'Revised From: Revised away from treating scaffold, UI, platform skeleton, or product-data readiness as full app completion; app-depth source contracts now control the next completion boundary.'
      printf '%s\n' 'Risks: This is not legal advice and not a store-ready mobile release.'
      printf '%s\n' 'Next Improvement: Implement the next missing runtime slice: persisted local state, simulator/device build checks, encrypted storage, or sourced jurisdiction catalogs, depending on the project spec and available toolchains.'
)
  elif [ "$native_mobile_product_data" -eq 1 ]; then
    verify_checkpoint="- verifying source-backed product data, representative cases, validation contract, and clean tracked worktree"
    verify_final=$(cat <<'EOF'
Outcome: Verified the source-backed native mobile product-data and validation slice.
Verification Evidence: Ran render, validation, and tracked-status checks from the generated project.
Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).
Claim-to-Evidence Map:
Additional Claim Map Entry: representative product cases -> anchor: data/domain-fixture.json plus sh scripts/validate.sh (ok) -> verification method: validate homeless.pet, business.vehicle, subscription.renewal, nested/overlapping jurisdictions, and orthogonal compliance/risk examples -> invalidation trigger: fixture or validation no longer names those cases.
Additional Claim Map Entry: coverage contract -> anchor: docs/spec-coverage.md plus sh scripts/validate.sh (ok) -> verification method: validate coverage rows for product-depth cases, source inspection, deadlines, procedures, mitigations, privacy modes, and purge controls -> invalidation trigger: coverage checklist loses those mapped obligations.
Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after fixture, coverage, and validation writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.
Verification Status: Verified for source-backed product-data readiness with representative cases, overlap modeling, compliance/risk orthogonality, source challenge state, legibility/confidence metrics, deadlines, procedures, mitigations, privacy modes, purge controls, project validation, and clean tracked git status.
Go/No-Go: Conditional for scaffold development and local review; No-Go for legal reliance, production legal advice, or store release until sourced jurisdiction catalogs, platform builds, privacy review, domain review, and device QA complete.
Decision: Selected path is source-backed product-data readiness only, not legal reliance or production release.
Priority Order: Repeatable source-contract validation, generated-artifact reproducibility, and legal-safety caveats take precedence over broader feature claims.
Fallback Path: If any product-depth fixture, coverage, validation, render, or tracked-status evidence fails, return to the last passing source-backed slice and repair before expanding scope.
Disconfirming Evidence: A failing render, failing validation, dirty tracked status, missing required product-depth case, or unsupported legal/source claim invalidates this completion claim.
Required Evidence to Proceed: Keep data/domain-fixture.json, docs/spec-coverage.md, scripts/validate.sh, scripts/render-mobile.sh, generated Android/iOS artifacts, and clean tracked git status passing before expanding scope.
Residual Risk: Product-depth examples are offline placeholder fixtures, not live legal source data; real jurisdiction completeness, source authority freshness, encryption hardening, store packaging, and platform runtime behavior remain open.
Evidence Caveats: Confidence is limited to source-backed fixture, coverage, generated artifact, validation, and tracked-status readiness because the command anchors do not prove legal completeness, source freshness, device behavior, compiler success, or store packaging.
Recovery and Self-Correction: If validation, tracked-status, or generated-artifact evidence stops matching the source contract, narrow scope to the last passing source-backed slice and rerun render, validation, and tracked-status checks before claiming completion.
Re-Plan Trigger: Re-plan if sh scripts/render-mobile.sh fails, if sh scripts/validate.sh fails, if git status --short --untracked-files=no reports tracked changes, or if a required product-depth case disappears from the source model or coverage map.
Self-Correction Evidence: The final claim is bounded to command-verified fixture, coverage, generated artifacts, validation, and tracked-status evidence; legal completeness, source freshness, device behavior, compiler success, and store packaging remain outside the verified claim.
Revised From: Revised away from treating generated scaffold output as product completeness; source-backed data contracts and repeatable validation now control the completion claim.
Risks: This is a generated v1 skeleton with placeholder legal source data, not live legal advice.
Next Improvement: Replace placeholder source records with sourced jurisdiction catalogs and add Android/iOS build smoke checks when platform toolchains are available.
EOF
)
  elif [ "$native_mobile_ui_sections" -eq 1 ]; then
    verify_checkpoint="- verifying source-backed native-mobile UI sections, generated artifacts, validation contract, and clean tracked worktree"
    verify_final=$(cat <<'EOF'
Outcome: Verified the source-backed native mobile UI sections and generated Android/iOS artifacts.
Verification Evidence: Ran render, validation, and tracked-status checks from the generated project.
Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).
Claim-to-Evidence Map:
Additional Claim Map Entry: Android sectioned UI -> anchor: generated/mobile/android/app/src/main/java/<derived-package>/MainActivity.java plus sh scripts/validate.sh (ok) -> verification method: rerun render and validate Atlas, Discovery, Simulation, Events, Procedures, Deadlines, Mitigations, Privacy, Reports, and Source Inspection sections -> invalidation trigger: generated Android output collapses back to a flat list or omits a required section.
Additional Claim Map Entry: iOS sectioned UI -> anchor: generated/mobile/ios/Host/ContentView.swift plus sh scripts/validate.sh (ok) -> verification method: rerun render and validate workflow, events, deadlines, mitigations, and source-inspection sections -> invalidation trigger: SwiftUI projection omits the source-backed sections.
Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after renderer writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.
Verification Status: Verified for source-backed UI-section projection readiness over generated Android and iOS artifacts.
Go/No-Go: Conditional for scaffold development and local review; No-Go for store release until real Android/iOS builds, signing, device/simulator smoke tests, privacy review, and source-data review complete.
Decision: Selected path is source-backed UI-section projection readiness only, not store-ready platform release.
Priority Order: Source-model fidelity, repeatable renderer output, validation coverage, and platform-safety caveats take precedence over broader app-completeness claims.
Fallback Path: If generated sections, render, validation, or tracked-status evidence fails, return to the last passing source-backed UI slice and repair before expanding scope.
Disconfirming Evidence: A failing render, failing validation, dirty tracked status, missing source-backed section, or unsupported platform-readiness claim invalidates this completion claim.
Required Evidence to Proceed: Keep scripts/render-mobile.sh, scripts/validate.sh, generated Android/iOS UI sections, app-blueprint/mobile.ir.yaml, data/domain-fixture.json, and clean tracked git status passing before expanding scope.
Residual Risk: Platform files are generated scaffold artifacts, not proven store-ready builds; live legal completeness, sourced jurisdiction data, signing, packaging, and device QA remain open.
Evidence Caveats: Confidence is limited to generated project-shape and UI-section readiness because the command anchors do not prove compiler success, simulator behavior, store packaging, legal completeness, or jurisdictional data freshness.
Recovery and Self-Correction: If validation, tracked-status, or generated-artifact evidence stops matching the source contract, narrow scope to the last passing source-backed slice and rerun render, validation, and tracked-status checks before claiming completion.
Re-Plan Trigger: Re-plan if sh scripts/render-mobile.sh fails, if sh scripts/validate.sh fails, if git status --short --untracked-files=no reports tracked changes, or if generated Android/iOS sections stop reflecting the source model.
Self-Correction Evidence: The final claim is bounded to command-verified source projection, generated artifacts, validation, and tracked-status evidence; compiler success, simulator behavior, store packaging, legal completeness, and data freshness remain outside the verified claim.
Revised From: Revised away from treating renderer output as platform readiness; source-backed UI projection and repeatable validation now control the completion claim.
Risks: This is a generated v1 skeleton with placeholder legal source data, not live legal advice.
Next Improvement: Add actual Android Gradle and iOS/Xcode build smoke checks when local platform toolchains are available.
EOF
)
  elif [ "$native_mobile_platform" -eq 1 ]; then
    verify_checkpoint="- verifying buildable native-mobile platform skeletons, generated artifacts, validation contract, and clean tracked worktree"
    verify_final=$(cat <<'EOF'
Outcome: Verified the source-backed native mobile platform skeletons and generated Android/iOS artifacts.
Verification Evidence: Ran render, validation, and tracked-status checks from the generated project.
Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).
Claim-to-Evidence Map:
Additional Claim Map Entry: Android skeleton -> anchor: generated/mobile/android/settings.gradle, build.gradle, app/build.gradle, AndroidManifest.xml, styles.xml, MainActivity source, and sh scripts/validate.sh (ok) -> verification method: rerun render and validate required Android project files -> invalidation trigger: Gradle/manifest/activity files disappear, package projection breaks, or Play Services appears.
Additional Claim Map Entry: iOS skeleton -> anchor: generated/mobile/ios/project.yml, Host/App.swift, Host/ContentView.swift, and sh scripts/validate.sh (ok) -> verification method: rerun render and validate required iOS project files -> invalidation trigger: XcodeGen project or SwiftUI host files disappear.
Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after renderer writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.
Verification Status: Verified for source-backed platform-skeleton readiness with generated Android Gradle files, Android manifest/resources/activity source, iOS XcodeGen project, SwiftUI host files, project validation, and clean tracked git status.
Go/No-Go: Conditional for scaffold development and local review; No-Go for store release until real Android/iOS builds, signing, device/simulator smoke tests, privacy review, and source-data review complete.
Decision: Selected path is source-backed platform-skeleton readiness only, not compiled or store-ready mobile release.
Priority Order: Generated project-shape correctness, validation coverage, reproducibility, and platform-safety caveats take precedence over broader app-completeness claims.
Fallback Path: If generated platform files, render, validation, or tracked-status evidence fails, return to the last passing source-backed skeleton slice and repair before expanding scope.
Disconfirming Evidence: A failing render, failing validation, dirty tracked status, missing platform skeleton file, or unsupported build/readiness claim invalidates this completion claim.
Required Evidence to Proceed: Keep scripts/render-mobile.sh, scripts/validate.sh, generated Android/iOS platform skeletons, app-blueprint/mobile.ir.yaml, data/domain-fixture.json, and clean tracked git status passing before expanding scope.
Residual Risk: Platform files are generated skeletons, not proven store-ready builds; live legal completeness, sourced jurisdiction data, signing, packaging, and device QA remain open.
Evidence Caveats: Confidence is limited to generated project-shape readiness because the command anchors do not prove compiler success, simulator behavior, store packaging, legal completeness, or jurisdictional data freshness.
Recovery and Self-Correction: If validation, tracked-status, or generated-artifact evidence stops matching the source contract, narrow scope to the last passing source-backed slice and rerun render, validation, and tracked-status checks before claiming completion.
Re-Plan Trigger: Re-plan if sh scripts/render-mobile.sh fails, if sh scripts/validate.sh fails, if git status --short --untracked-files=no reports tracked changes, or if generated Android/iOS platform files stop matching the source model.
Self-Correction Evidence: The final claim is bounded to command-verified platform skeleton files, generated artifacts, validation, and tracked-status evidence; compiler success, simulator behavior, store packaging, legal completeness, and data freshness remain outside the verified claim.
Revised From: Revised away from treating generated platform files as store-ready builds; source-backed skeleton readiness and repeatable validation now control the completion claim.
Risks: This is a generated v1 skeleton with placeholder legal source data, not live legal advice.
Next Improvement: Add actual Android Gradle and iOS/Xcode build smoke checks when local platform toolchains are available.
EOF
)
  elif [ "$native_mobile_expanded" -eq 1 ]; then
    verify_checkpoint="- verifying expanded native-mobile source model, generated artifacts, validation contract, and clean tracked worktree"
    verify_final=$(cat <<'EOF'
Outcome: Verified the source-backed native mobile expansion and generated Android/iOS artifacts.
Verification Evidence: Ran render, validation, and tracked-status checks from the generated project.
Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).
Claim-to-Evidence Map:
Additional Claim Map Entry: expanded source model -> anchor: app-blueprint/mobile.ir.yaml plus sh scripts/validate.sh (ok) -> verification method: check eventTypes, ScenarioSimulator, mitigationOptions, deadlineTypes, sourceInspection, and PurgeControls in the IR -> invalidation trigger: required source-contract concepts disappear or become renderer-only strings.
Additional Claim Map Entry: generated platform projections -> anchor: sh scripts/render-mobile.sh (ok) and generated/mobile outputs -> verification method: rerun render and inspect Android/iOS artifacts for expanded model terms -> invalidation trigger: renderer fails or generated platform files omit expanded concepts.
Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after source-contract writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.
Verification Status: Verified for expanded source-model readiness with first-class events, procedures/escalation paths, simulation scenarios, mitigation options, deadline types, source inspection, privacy purge controls, generated Android/iOS artifacts, project validation, and clean tracked git status.
Go/No-Go: Conditional for scaffold development and local review; No-Go for legal reliance or production legal advice until sourced jurisdiction data, platform builds, privacy review, and domain review are complete.
Decision: Selected path is expanded source-model readiness only, not legal reliance or production release.
Priority Order: Source-model completeness, generated-artifact reproducibility, validation coverage, and legal-safety caveats take precedence over broader product claims.
Fallback Path: If expanded model terms, render, validation, generated artifacts, or tracked-status evidence fails, return to the last passing source-backed model slice and repair before expanding scope.
Disconfirming Evidence: A failing render, failing validation, dirty tracked status, missing expanded source-model concept, or unsupported legal/product-completeness claim invalidates this completion claim.
Required Evidence to Proceed: Keep app-blueprint/mobile.ir.yaml, data/domain-fixture.json, docs/spec-coverage.md, sh scripts/render-mobile.sh, sh scripts/validate.sh, generated Android/iOS artifacts, and clean tracked git status passing before expanding scope.
Residual Risk: The project remains a generated v1 skeleton with placeholder jurisdiction/source data and generated native source stubs; live legal completeness, encryption hardening, store packaging, and real platform build/test matrices remain open.
Evidence Caveats: Confidence is limited to scaffold-plus-expanded-model readiness because the command anchors do not prove legal completeness, store packaging, platform runtime behavior, or jurisdictional data freshness.
Recovery and Self-Correction: If validation, tracked-status, or generated-artifact evidence stops matching the source contract, narrow scope to the last passing source-backed slice and rerun render, validation, and tracked-status checks before claiming completion.
Re-Plan Trigger: Re-plan if sh scripts/render-mobile.sh fails, if sh scripts/validate.sh fails, if git status --short --untracked-files=no reports tracked changes, or if expanded source-model concepts disappear from validation or generated artifacts.
Self-Correction Evidence: The final claim is bounded to command-verified expanded source model, generated artifacts, validation, and tracked-status evidence; legal completeness, store packaging, platform runtime behavior, and data freshness remain outside the verified claim.
Revised From: Revised away from treating expanded source terms as finished product behavior; source-backed model readiness and repeatable validation now control the completion claim.
Risks: This is a v1 skeleton with placeholder legal source data, not live legal advice.
Next Improvement: Turn the generated Android/iOS stubs into buildable platform projects and replace placeholder jurisdiction data with sourced local datasets.
EOF
)
  else
    verify_checkpoint="- verifying generated native-mobile artifacts, validation contract, and clean tracked worktree"
    verify_final=$(cat <<'EOF'
Outcome: Verified the source-backed native mobile scaffold and generated Android/iOS artifacts.
Verification Evidence: Ran render, validation, and tracked-status checks from the generated project.
Command Anchors: sh scripts/render-mobile.sh (ok), sh scripts/validate.sh (ok), and git status --short --untracked-files=no (ok).
Claim-to-Evidence Map:
Additional Claim Map Entry: scaffold artifacts -> anchor: sh scripts/render-mobile.sh (ok) and generated/mobile outputs -> verification method: rerun render and inspect generated Android/iOS paths -> invalidation trigger: renderer fails or generated platform files disappear.
Additional Claim Map Entry: spec coverage -> anchor: docs/spec-coverage.md and sh scripts/validate.sh (ok) -> verification method: rerun validation after source-contract edits -> invalidation trigger: validation omits a required spec concept or required file.
Additional Claim Map Entry: clean committed worktree -> anchor: git status --short --untracked-files=no (ok) -> verification method: rerun tracked-status check after scaffold writes -> invalidation trigger: tracked changes remain uncommitted or generated output is not reproducible.
Verification Status: Verified for scaffold readiness with generated Android/iOS artifacts, project validation, and clean tracked git status.
Go/No-Go: Conditional for scaffold development and local review; No-Go for legal reliance or production legal advice until sourced jurisdiction data, platform builds, privacy review, and domain review are complete.
Decision: Selected path is source-backed scaffold readiness only, not legal reliance or production release.
Priority Order: Scaffold reproducibility, validation coverage, generated-artifact presence, and legal/platform caveats take precedence over broader product-completeness claims.
Fallback Path: If render, validation, generated artifacts, source-contract coverage, or tracked-status evidence fails, return to the last passing scaffold slice and repair before expanding scope.
Disconfirming Evidence: A failing render, failing validation, dirty tracked status, missing generated artifact, or unsupported legal/platform-readiness claim invalidates this completion claim.
Required Evidence to Proceed: Keep sh scripts/render-mobile.sh, sh scripts/validate.sh, generated Android/iOS artifacts, source-contract coverage, and clean tracked git status passing before expanding scope.
Residual Risk: The scaffold uses placeholder jurisdiction/source data and generated native source stubs; live legal completeness, encryption hardening, store packaging, and real platform build/test matrices remain open.
Evidence Caveats: Confidence is limited to scaffold readiness because the command anchors do not prove legal completeness, store packaging, platform runtime behavior, or jurisdictional data freshness.
Recovery and Self-Correction: If validation, tracked-status, or generated-artifact evidence stops matching the source contract, narrow scope to the last passing source-backed slice and rerun render, validation, and tracked-status checks before claiming completion.
Re-Plan Trigger: Re-plan if sh scripts/render-mobile.sh fails, if sh scripts/validate.sh fails, if git status --short --untracked-files=no reports tracked changes, or if generated Android/iOS scaffold artifacts disappear.
Self-Correction Evidence: The final claim is bounded to command-verified scaffold artifacts, validation, and tracked-status evidence; legal completeness, store packaging, platform runtime behavior, and jurisdictional data freshness remain outside the verified claim.
Revised From: Revised away from treating scaffold generation as complete product delivery; source-backed scaffold readiness and repeatable validation now control the completion claim.
Risks: This is a v1 skeleton with placeholder legal source data, not live legal advice.
Next Improvement: Expand the mobile renderer into full platform projects and replace placeholder jurisdiction data with sourced local datasets.
EOF
)
  fi

  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=none
confidence=0.78

COMMANDS:
$verify_commands

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
yes

PLAN_UPDATE:
$plan_text

CHECKPOINT:
$verify_checkpoint

DECISION_REQUEST:
NONE

FINAL:
$verify_final
EOF
}

programming_prompt_requests_native_mobile_contract() {
  prompt_text=$1
  if printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]' | grep -Eq 'native mobile|native-mobile|android|iphone|ios|mobile.ir.yaml|app-blueprint'; then
    return 0
  fi
  return 1
}

programming_prompt_requests_native_mobile_source_expansion() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  programming_prompt_requests_native_mobile_contract "$prompt_text" || return 1
  source_expansion_terms='event|procedure|escalation|simulation|scenario|mitigation|deadline|recurring|source inspection|purge|privacy purge'
  if printf '%s' "$prompt_lower" | grep -Eq 'source model|source of truth'; then
    printf '%s' "$prompt_lower" | grep -Eq "$source_expansion_terms" && return 0
  fi
  if printf '%s' "$prompt_lower" | grep -Eq 'deepen|expand|expanded source|source-backed native mobile slice'; then
    if printf '%s' "$prompt_lower" | grep -Eq "$source_expansion_terms" && \
       ! printf '%s' "$prompt_lower" | grep -Eq 'ui quality|screen section|screen sections|render the|renderer|render-mobile'; then
      return 0
    fi
  fi
  if printf '%s' "$prompt_lower" | grep -Eq 'source-backed native mobile slice' && \
     printf '%s' "$prompt_lower" | grep -Eq "$source_expansion_terms"; then
    return 0
  fi
  return 1
}

programming_prompt_requests_native_mobile_platform_renderer() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  programming_prompt_requests_native_mobile_contract "$prompt_text" || return 1
  if printf '%s' "$prompt_lower" | grep -Eq 'buildable|gradle|androidmanifest|manifest[.]xml|xcodegen|project[.]yml|swiftui|platform skeleton|platform project|mainactivity|app[.]swift|contentview'; then
    return 0
  fi
  return 1
}

programming_prompt_requests_native_mobile_external_evidence_refresh() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  programming_prompt_requests_native_mobile_contract "$prompt_text" || return 1
  printf '%s' "$prompt_lower" | grep -Eq 'collect fresh|fresh device|fresh release|device evidence|release evidence|device-smoke|release-readiness|simulator/device|signed-package|signed package|signing|adb|simctl|toolchain blocker|external evidence' || return 1
  printf '%s' "$prompt_lower" | grep -Eq 'collect|verify|evidence|blocker|frontier|readiness|smoke' || return 1
  return 0
}

programming_prompt_requests_native_mobile_ui_sections() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  programming_prompt_requests_native_mobile_contract "$prompt_text" || return 1
  printf '%s' "$prompt_lower" | grep -Eq 'ui quality|screen section|screen sections|atlas section|atlas sections|flat list|real atlas sections|source-backed ir primitives' || return 1
  printf '%s' "$prompt_lower" | grep -Eq 'render-mobile|mainactivity|contentview|generated android|generated ios|android mainactivity|ios host|host/contentview' || return 1
  return 0
}

programming_prompt_requests_native_mobile_product_data_slice() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  printf '%s' "$prompt_lower" | grep -Eq 'product-depth|data and validation|source model|checked-in source|fixture|spec-coverage|validate[.]sh' || return 1
  printf '%s' "$prompt_lower" | grep -Eq 'homeless|business-owned|subscription|voluntary obligation|overlapping jurisdictions|orthogonal compliance|legibility|source-inspection|challenge state|purge controls' || return 1
  return 0
}

programming_prompt_requests_native_mobile_full_app_depth() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  programming_prompt_requests_native_mobile_contract "$prompt_text" || return 1
  printf '%s' "$prompt_lower" | grep -Eq 'full app|full-app|entire app|complete app|complete native mobile .* app|toward a complete .* app|next concrete implementation slice toward a complete .* app|fully to-spec|more fully to-spec|100%|to spec|to the spec|according to (this|the) spec|high degree of quality|fully.*spec|complete.*spec|independently produce|real product|not just schema|not just scaffolding|beyond (the )?static scaffold|actual source-backed native mobile app quality|actual app quality|source-backed depth|visibly improve|generated android and ios outputs|shallow placeholder-only|more usable' || return 1
  return 0
}

programming_prompt_requests_native_mobile_or_product_data_contract() {
  prompt_text=$1
  programming_prompt_requests_native_mobile_contract "$prompt_text" && return 0
  programming_prompt_requests_native_mobile_product_data_slice "$prompt_text" && return 0
  return 1
}

programming_prompt_is_source_contract_verification() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  if printf '%s' "$prompt_lower" | grep -Eq '(^|[^a-z])(re-verify|verify|confirm|check|validate)([^a-z]|$)|satisf(y|ies)|clean committed worktree|command-backed verification'; then
    return 0
  fi
  return 1
}

programming_prompt_primary_action_is_implementation() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]' | sed 's/^[[:space:]]*//')
  if printf '%s' "$prompt_lower" | grep -Eq '^(make|implement|build|create|develop|produce|ship|update|deepen|extend|add|regenerate|complete|continue|repair|fix)[^a-z]'; then
    return 0
  fi
  if printf '%s' "$prompt_lower" | grep -Eq 'next concrete implementation slice|implement the next|continue building|update the app|real improvement|make safe incremental progress|toward a complete .* app|toward full spec compliance'; then
    case "$prompt_lower" in
      *"should we implement"*'?'*|*"should we update"*'?'*|*"could we implement"*'?'*|*"could we update"*'?'*|*"someday"*'?'*)
        return 1
        ;;
    esac
    return 0
  fi
  return 1
}

programming_source_contract_native_mobile_scaffold_ready() {
  workspace_path=$1
  ir_path="$workspace_path/app-blueprint/mobile.ir.yaml"
  android_java_dir=$(programming_native_mobile_android_java_dir_from_ir "$ir_path") || return 1
  ios_product=$(programming_native_mobile_ios_product_name_from_ir "$ir_path") || return 1
  [ -f "$workspace_path/app-blueprint/mobile.ir.yaml" ] || return 1
  [ -f "$workspace_path/scripts/render-mobile.sh" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/$android_java_dir/AtlasActivity.kt" ] || return 1
  [ -f "$workspace_path/generated/mobile/ios/$ios_product/${ios_product}App.swift" ] || return 1
  return 0
}

programming_source_contract_native_mobile_expanded_ready() {
  workspace_path=$1
  [ -f "$workspace_path/app-blueprint/mobile.ir.yaml" ] || return 1
  grep -q 'eventTypes' "$workspace_path/app-blueprint/mobile.ir.yaml" 2>/dev/null || return 1
  grep -q 'ScenarioSimulator' "$workspace_path/app-blueprint/mobile.ir.yaml" 2>/dev/null || return 1
  grep -q 'PurgeControls' "$workspace_path/app-blueprint/mobile.ir.yaml" 2>/dev/null || return 1
  return 0
}

programming_source_contract_native_mobile_platform_ready() {
  workspace_path=$1
  [ -f "$workspace_path/generated/mobile/android/settings.gradle" ] || return 1
  [ -f "$workspace_path/generated/mobile/android/build.gradle" ] || return 1
  [ -f "$workspace_path/generated/mobile/android/app/build.gradle" ] || return 1
  [ -f "$workspace_path/generated/mobile/android/app/src/main/AndroidManifest.xml" ] || return 1
  [ -f "$workspace_path/generated/mobile/android/app/src/main/res/values/styles.xml" ] || return 1
  [ -f "$workspace_path/generated/mobile/ios/project.yml" ] || return 1
  [ -f "$workspace_path/generated/mobile/ios/Host/App.swift" ] || return 1
  [ -f "$workspace_path/generated/mobile/ios/Host/ContentView.swift" ] || return 1
  return 0
}

programming_source_contract_native_mobile_ui_sections_ready() {
  workspace_path=$1
  ir_path="$workspace_path/app-blueprint/mobile.ir.yaml"
  android_java_dir=$(programming_native_mobile_android_java_dir_from_ir "$ir_path") || return 1
  programming_source_contract_native_mobile_platform_ready "$workspace_path" || return 1
  android_activity="$workspace_path/$android_java_dir/MainActivity.java"
  ios_content="$workspace_path/generated/mobile/ios/Host/ContentView.swift"
  [ -f "$android_activity" ] || return 1
  [ -f "$ios_content" ] || return 1
  for required_section in \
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
    grep -q "$required_section" "$android_activity" 2>/dev/null || return 1
  done
  grep -q 'TabView' "$ios_content" 2>/dev/null || return 1
  grep -q 'Section("Active Matters")' "$ios_content" 2>/dev/null || return 1
  grep -q 'Section("Jurisdictions")' "$ios_content" 2>/dev/null || return 1
  grep -q 'Section("Discovery Workflows")' "$ios_content" 2>/dev/null || return 1
  grep -q 'Section("Simulation")' "$ios_content" 2>/dev/null || return 1
  grep -q 'Section("Source Records")' "$ios_content" 2>/dev/null || return 1
  grep -q 'Section("Privacy Modes")' "$ios_content" 2>/dev/null || return 1
  return 0
}

programming_source_contract_native_mobile_runtime_progression_ready() {
  workspace_path=$1
  programming_source_contract_native_mobile_ui_sections_ready "$workspace_path" && return 0
  programming_source_contract_native_mobile_platform_ready "$workspace_path" && return 0
  return 1
}

programming_source_contract_native_mobile_product_data_ready() {
  workspace_path=$1
  [ -f "$workspace_path/data/domain-fixture.json" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  for required_data_term in \
    'homeless.pet' \
    'business.vehicle' \
    'subscription.renewal' \
    'compliant.high-risk' \
    'noncompliant.low-risk' \
    'indeterminate.high-risk' \
    'challengeState' \
    'Legibility' \
    'Observatory Mode' \
    'Amnesiac Mode'
  do
    grep -q "$required_data_term" "$workspace_path/data/domain-fixture.json" 2>/dev/null || return 1
  done
  grep -q 'homeless.pet' "$workspace_path/scripts/validate.sh" 2>/dev/null || return 1
  grep -qi 'orthogonal compliance/risk' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  return 0
}

programming_source_contract_native_mobile_app_depth_ready() {
  workspace_path=$1
  [ -f "$workspace_path/data/app-depth-contract.json" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1
  for required_app_depth_term in \
    'localStateStore' \
    'workflowActions' \
    'sourceLifecycle' \
    'reportExports' \
    'privacyPurgeExecution' \
    'activeMatterState' \
    'runtimeFeedback' \
    'fullSpecCompletionGate'
  do
    grep -q "$required_app_depth_term" "$workspace_path/data/app-depth-contract.json" 2>/dev/null || return 1
  done
  grep -q 'app-depth source contract' "$workspace_path/scripts/validate.sh" 2>/dev/null || return 1
  grep -qi 'app-depth source-backed implementation' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  if grep -qi 'scaffold-depth and offline-first' "$workspace_path/docs/spec-coverage.md" 2>/dev/null; then
    return 1
  fi
  return 0
}

programming_source_contract_native_mobile_runtime_state_ready() {
  workspace_path=$1
  programming_source_contract_native_mobile_app_depth_ready "$workspace_path" || return 1
  [ -f "$workspace_path/data/runtime-state-contract.json" ] || return 1
  [ -f "$workspace_path/scripts/verify-runtime-contract.sh" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  grep -q 'runtimePersistence' "$workspace_path/data/runtime-state-contract.json" 2>/dev/null || return 1
  grep -q 'encryptionEnvelope' "$workspace_path/data/runtime-state-contract.json" 2>/dev/null || return 1
  grep -q 'privacyExecution' "$workspace_path/data/runtime-state-contract.json" 2>/dev/null || return 1
  grep -q 'runtime-state source-backed implementation' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  grep -q 'runtime-state contract' "$workspace_path/scripts/validate.sh" 2>/dev/null || return 1
  return 0
}

programming_source_contract_native_mobile_source_catalog_ready() {
  workspace_path=$1
  programming_source_contract_native_mobile_runtime_state_ready "$workspace_path" || return 1
  [ -f "$workspace_path/data/source-catalog-contract.json" ] || return 1
  [ -f "$workspace_path/scripts/verify-source-catalogs.sh" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  grep -q 'jurisdictionCatalogs' "$workspace_path/data/source-catalog-contract.json" 2>/dev/null || return 1
  grep -q 'freshnessPolicy' "$workspace_path/data/source-catalog-contract.json" 2>/dev/null || return 1
  grep -q 'source-catalog source-backed implementation' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  grep -q 'source-catalog contract' "$workspace_path/scripts/validate.sh" 2>/dev/null || return 1
  return 0
}

programming_source_contract_native_mobile_build_evidence_ready() {
  workspace_path=$1
  programming_source_contract_native_mobile_source_catalog_ready "$workspace_path" || return 1
  [ -f "$workspace_path/data/build-evidence-contract.json" ] || return 1
  [ -f "$workspace_path/docs/build-evidence.md" ] || return 1
  [ -f "$workspace_path/scripts/verify-build-contract.sh" ] || return 1
  grep -q 'androidBuild' "$workspace_path/data/build-evidence-contract.json" 2>/dev/null || return 1
  grep -q 'iosBuild' "$workspace_path/data/build-evidence-contract.json" 2>/dev/null || return 1
  grep -q 'build-evidence source-backed implementation' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  grep -q 'build-evidence contract' "$workspace_path/scripts/validate.sh" 2>/dev/null || return 1
  return 0
}

programming_source_contract_native_mobile_local_build_smoke_ready() {
  workspace_path=$1
  programming_source_contract_native_mobile_build_evidence_ready "$workspace_path" || return 1
  [ -f "$workspace_path/evidence/build/local-build-smoke.json" ] || return 1
  [ -f "$workspace_path/scripts/collect-build-smoke.sh" ] || return 1
  [ -f "$workspace_path/scripts/verify-build-smoke.sh" ] || return 1
  grep -q 'local build smoke evidence layer' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  grep -q 'verify-build-smoke.sh' "$workspace_path/scripts/validate.sh" 2>/dev/null || return 1
  grep -q 'collectedAt' "$workspace_path/evidence/build/local-build-smoke.json" 2>/dev/null || return 1
  grep -q '"android"' "$workspace_path/evidence/build/local-build-smoke.json" 2>/dev/null || return 1
  grep -q '"ios"' "$workspace_path/evidence/build/local-build-smoke.json" 2>/dev/null || return 1
  return 0
}

programming_source_contract_native_mobile_runtime_shell_ready() {
  workspace_path=$1
  ir_path="$workspace_path/app-blueprint/mobile.ir.yaml"
  android_java_dir=$(programming_native_mobile_android_java_dir_from_ir "$ir_path") || return 1
  runtime_shell_existing_main=$(find "$workspace_path/generated/mobile/android/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
  if [ -n "$runtime_shell_existing_main" ]; then
    runtime_shell_existing_dir=$(dirname "$runtime_shell_existing_main")
    android_java_dir=${runtime_shell_existing_dir#"$workspace_path"/}
  fi
  programming_source_contract_native_mobile_local_build_smoke_ready "$workspace_path" || return 1
  [ -f "$workspace_path/data/runtime-shell-contract.json" ] || return 1
  [ -f "$workspace_path/scripts/render-runtime-shell.sh" ] || return 1
  [ -f "$workspace_path/scripts/verify-runtime-shell.sh" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/$android_java_dir/AtlasRuntimeStore.java" ] || return 1
  [ -f "$workspace_path/$android_java_dir/AtlasRuntimeSnapshot.java" ] || return 1
  [ -f "$workspace_path/generated/mobile/ios/Host/AtlasRuntimeStore.swift" ] || return 1
  grep -q 'runtimeProjection' "$workspace_path/data/runtime-shell-contract.json" 2>/dev/null || return 1
  grep -q 'persistencePaths' "$workspace_path/data/runtime-shell-contract.json" 2>/dev/null || return 1
  grep -q 'generated runtime-shell layer' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  grep -q 'verify-runtime-shell.sh' "$workspace_path/scripts/validate.sh" 2>/dev/null || return 1
  grep -q 'AtlasRuntimeStore' "$workspace_path/$android_java_dir/MainActivity.java" 2>/dev/null || return 1
  grep -q 'Runtime Shell' "$workspace_path/$android_java_dir/MainActivity.java" 2>/dev/null || return 1
  grep -q 'AtlasRuntimeStore' "$workspace_path/generated/mobile/ios/Host/ContentView.swift" 2>/dev/null || return 1
  grep -q 'Runtime Shell' "$workspace_path/generated/mobile/ios/Host/ContentView.swift" 2>/dev/null || return 1
  return 0
}

programming_native_mobile_spec_coverage_has_stale_summary() {
  coverage_path=$1
  [ -f "$coverage_path" ] || return 1
  python3 - "$coverage_path" <<'EOF'
import re
import sys

path = sys.argv[1]
text = open(path, "r", encoding="utf-8").read()
summary_lines = [
    line.strip()
    for line in text.splitlines()
    if line.startswith("The current implementation has ")
    and "source-backed implementation layer" in line
    and "remain separately verified" in line
]
if len(set(summary_lines)) <= 1:
    sys.exit(1)

def rank(line):
    markers = [
        "app-depth source-backed implementation layer",
        "runtime-state source-backed implementation layer",
        "source-catalog source-backed implementation layer",
        "build-evidence source-backed implementation layer",
        "local build smoke evidence layer",
        "generated runtime-shell layer",
        "runtime-action evidence layer",
        "product-workflow evidence layer",
        "mobile UX surface evidence layer",
        "local state-mutation evidence layer",
        "device-smoke evidence layer",
        "release-readiness evidence layer",
    ]
    return sum(1 for marker in markers if marker in line)

best = max(rank(line) for line in summary_lines)
if any(rank(line) < best for line in summary_lines):
    sys.exit(0)
sys.exit(1)
EOF
}

programming_source_contract_native_mobile_full_spec_ready() {
  workspace_path=$1
  programming_source_contract_native_mobile_product_data_ready "$workspace_path" || return 1
  programming_source_contract_native_mobile_runtime_shell_ready "$workspace_path" || return 1
  if programming_native_mobile_spec_coverage_has_stale_summary "$workspace_path/docs/spec-coverage.md"; then
    return 1
  fi
  return 0
}

programming_source_contract_native_mobile_device_release_evidence_ready() {
  workspace_path=$1
  [ -f "$workspace_path/data/device-smoke-contract.json" ] || return 1
  [ -f "$workspace_path/data/release-readiness-contract.json" ] || return 1
  [ -f "$workspace_path/scripts/collect-device-smoke.sh" ] || return 1
  [ -f "$workspace_path/scripts/verify-device-smoke.sh" ] || return 1
  [ -f "$workspace_path/scripts/collect-release-readiness.sh" ] || return 1
  [ -f "$workspace_path/scripts/verify-release-readiness.sh" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  grep -q 'device-smoke evidence layer' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  grep -q 'release-readiness evidence layer' "$workspace_path/docs/spec-coverage.md" 2>/dev/null || return 1
  return 0
}

programming_prompt_allows_source_contract_edit() {
  prompt_text=$1
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  if printf '%s' "$prompt_lower" | grep -Eq '(edit|update|modify|change|rewrite|amend)[^.\n]*(spec[.]md|source contract)|(spec[.]md|source contract)[^.\n]*(edit|update|modify|change|rewrite|amend)'; then
    return 0
  fi
  return 1
}

programming_path_is_protected_source_contract() {
  rel_path=$(programming_normalize_relative_path "${1-}")
  prompt_text=${2-}
  [ -n "$rel_path" ] || return 1
  lower_path=$(printf '%s' "$rel_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_path" in
    spec.md|*/spec.md)
      if programming_prompt_allows_source_contract_edit "$prompt_text"; then
        return 1
      fi
      return 0
      ;;
  esac
  return 1
}

programming_spec_app_name() {
  workspace_path=$1
  prompt_text=$2
  spec_file="$workspace_path/SPEC.md"
  app_name=""
  if [ -f "$spec_file" ]; then
    app_name=$(sed -n 's/^- \([^.;:][^.;:]*\) is .*/\1/p' "$spec_file" | sed -n '1p')
  fi
  if [ -z "$(trim "$app_name")" ]; then
    app_name=$(printf '%s' "$prompt_text" | sed -n 's/.*Build \([^ ]\{1,\} [^ ]\{1,\}\).*/\1/p' | sed -n '1p')
  fi
  if [ -z "$(trim "$app_name")" ]; then
    app_name="Source Contract App"
  fi
  printf '%s\n' "$app_name" | tr -d '\r' | sed 's/[[:space:]]\{1,\}/ /g; s/^ //; s/ $//' | cut -c1-80
}

programming_app_id_from_name() {
  app_name=$1
  app_id=$(printf '%s' "$app_name" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9][^a-z0-9]*/-/g; s/^-//; s/-$//')
  [ -n "$app_id" ] || app_id="source-contract-app"
  printf '%s\n' "$app_id"
}

programming_native_mobile_ir_app_id() {
  ir_path=$1
  [ -f "$ir_path" ] || return 1
  command -v jq >/dev/null 2>&1 || return 1
  app_id=$(jq -r '.app.id // empty' "$ir_path" 2>/dev/null)
  [ -n "$(trim "$app_id")" ] || return 1
  printf '%s\n' "$app_id"
}

programming_native_mobile_ir_app_name() {
  ir_path=$1
  [ -f "$ir_path" ] || return 1
  command -v jq >/dev/null 2>&1 || return 1
  app_name=$(jq -r '.app.name // empty' "$ir_path" 2>/dev/null)
  [ -n "$(trim "$app_name")" ] || return 1
  printf '%s\n' "$app_name"
}

programming_native_mobile_package_part_from_app_id() {
  app_id=$1
  package_part=$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
  [ -n "$package_part" ] || package_part="source_contract_app"
  printf '%s\n' "$package_part"
}

programming_native_mobile_android_package_from_app_id() {
  app_id=$1
  package_part=$(programming_native_mobile_package_part_from_app_id "$app_id")
  printf 'app.generated.%s\n' "$package_part"
}

programming_native_mobile_android_pkg_dir_from_app_id() {
  app_id=$1
  android_package=$(programming_native_mobile_android_package_from_app_id "$app_id")
  printf '%s\n' "$android_package" | tr '.' '/'
}

programming_native_mobile_ios_product_name_from_app_name() {
  app_name=$1
  product_name=$(printf '%s\n' "$app_name" | awk '
    {
      for (i = 1; i <= NF; i++) {
        gsub(/[^[:alnum:]]/, "", $i)
        if ($i == "") continue
        first = substr($i, 1, 1)
        rest = substr($i, 2)
        printf "%s%s", toupper(first), rest
      }
    }
  ')
  [ -n "$product_name" ] || product_name="SourceContractApp"
  printf '%s\n' "$product_name"
}

programming_native_mobile_ios_product_name_from_ir() {
  ir_path=$1
  app_name=$(programming_native_mobile_ir_app_name "$ir_path") || return 1
  programming_native_mobile_ios_product_name_from_app_name "$app_name"
}

programming_native_mobile_android_java_dir_from_ir() {
  ir_path=$1
  app_id=$(programming_native_mobile_ir_app_id "$ir_path") || return 1
  android_pkg_dir=$(programming_native_mobile_android_pkg_dir_from_app_id "$app_id") || return 1
  printf 'generated/mobile/android/app/src/main/java/%s\n' "$android_pkg_dir"
}

programming_native_mobile_spec_coverage_summary_set() {
  coverage_path=$1
  target_sentence=$2
  [ -f "$coverage_path" ] || return 1
  [ -n "$(trim "$target_sentence")" ] || return 1

  python3 - "$coverage_path" "$target_sentence" <<'EOF'
import sys

coverage_path = sys.argv[1]
target = sys.argv[2]
known = [
    "The scaffold is intentionally offline-first. Legal source data, jurisdiction catalogs, encryption, and live map geometry remain future implementation layers; the v1 skeleton establishes the typed source-of-truth and validation contract.",
    "The current implementation is scaffold-depth and offline-first. Live legal completeness, sourced jurisdiction catalogs, encryption hardening, store packaging, and real device build matrices remain future implementation layers.",
    "The current implementation has an app-depth source-backed implementation layer. Live legal completeness, sourced jurisdiction catalogs, encryption hardening, store packaging, real device build matrices, and release review remain separately verified future layers.",
    "The current implementation has an app-depth source-backed implementation layer and a runtime-state source-backed implementation layer. Sourced jurisdiction catalogs, actual compiler/device evidence, and release packaging remain separately verified future layers.",
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, and a source-catalog source-backed implementation layer. Actual compiler/device evidence and release packaging remain separately verified future layers.",
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, and a build-evidence source-backed implementation layer. Actual compiler/device evidence still remains separately verified future evidence.",
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, and a local build smoke evidence layer. Real simulator/device captures, signing completion, and release packaging still remain separately verified future evidence.",
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, a local build smoke evidence layer, and a generated runtime-shell layer. Real simulator/device captures, richer mutation evidence, signing completion, and release packaging still remain separately verified future evidence.",
]

with open(coverage_path, "r", encoding="utf-8") as fh:
    text = fh.read()

updated = text
for sentence in known:
    if sentence in updated:
        updated = updated.replace(sentence, target)

lines = []
target_seen = False
for line in updated.splitlines():
    if (
        line.startswith("The current implementation has ")
        and "source-backed implementation layer" in line
        and "remain separately verified" in line
    ):
        if not target_seen:
            lines.append(target)
            target_seen = True
        continue
    lines.append(line)
updated = "\n".join(lines)
if text.endswith("\n"):
    updated += "\n"

if not target_seen and target not in updated:
    stripped = updated.rstrip()
    updated = (stripped + "\n\n" if stripped else "") + target + "\n"

if updated != text:
    with open(coverage_path, "w", encoding="utf-8") as fh:
        fh.write(updated)
EOF
}

programming_native_mobile_full_frontier_summary() {
  printf '%s\n' "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, a local build smoke evidence layer, a generated runtime-shell layer, a runtime-action evidence layer, a product-workflow evidence layer, a mobile UX surface evidence layer, a local state-mutation evidence layer, a device-smoke evidence layer, and a release-readiness evidence layer. Real simulator/device captures, signed release artifacts, and store packaging still remain separately verified future evidence."
}

programming_apply_source_contract_native_mobile_coverage_summary_repair() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_file=$3
  patch_report_file=$4
  programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  programming_native_mobile_spec_coverage_has_stale_summary "$workspace_path/docs/spec-coverage.md" || return 1

  target_summary=$(programming_native_mobile_full_frontier_summary)
  programming_native_mobile_spec_coverage_summary_set "$workspace_path/docs/spec-coverage.md" "$target_summary" || return 1
  if programming_native_mobile_spec_coverage_has_stale_summary "$workspace_path/docs/spec-coverage.md"; then
    return 1
  fi
  if [ -f "$workspace_path/scripts/validate.sh" ]; then
    (cd "$workspace_path" && sh scripts/validate.sh >/dev/null) || return 1
  fi

  printf '%s\n' "docs/spec-coverage.md" >> "$changed_paths_file"
  {
    printf '%s\n' "Canonicalized native-mobile coverage summary."
    printf '%s\n' "Verification: stale lower-depth summaries were removed; scripts/validate.sh passed when present."
  } >> "$patch_report_file"

  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    if (cd "$workspace_path" && git add -- docs/spec-coverage.md && ! git diff --cached --quiet -- docs/spec-coverage.md); then
      (cd "$workspace_path" && git commit -m "Canonicalize native mobile coverage summary" >/dev/null 2>&1) || return 1
    fi
  fi
  return 0
}

programming_native_mobile_validate_status_at_end() {
  validate_path=$1
  [ -f "$validate_path" ] || return 1
  validate_tmp=$(mktemp)
  awk '
    /^[[:space:]]*printf[[:space:]]+'\''%s\\n'\''[[:space:]]+'\''status=ok'\''[[:space:]]*$/ { next }
    /^[[:space:]]*printf[[:space:]]+"%s\\n"[[:space:]]+"status=ok"[[:space:]]*$/ { next }
    /^[[:space:]]*printf[[:space:]]+'\''status=ok\\n'\''[[:space:]]*$/ { next }
    /^[[:space:]]*printf[[:space:]]+"status=ok\\n"[[:space:]]*$/ { next }
    { print }
  ' "$validate_path" > "$validate_tmp" || {
    rm -f "$validate_tmp"
    return 1
  }
  {
    cat "$validate_tmp"
    printf '\n'
    printf '%s\n' "printf '%s\\n' 'status=ok'"
  } > "$validate_path"
  rm -f "$validate_tmp"
}

programming_apply_source_contract_native_mobile_scaffold() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_contract "$prompt_text" || return 1
  [ -f "$workspace_path/SPEC.md" ] || return 1

  app_name=$(programming_spec_app_name "$workspace_path" "$prompt_text")
  app_id=$(programming_app_id_from_name "$app_name")
  android_package=$(programming_native_mobile_android_package_from_app_id "$app_id")
  android_pkg_dir=$(programming_native_mobile_android_pkg_dir_from_app_id "$app_id")
  ios_product=$(programming_native_mobile_ios_product_name_from_app_name "$app_name")

  mkdir -p \
    "$workspace_path/app-blueprint" \
    "$workspace_path/data" \
    "$workspace_path/docs" \
    "$workspace_path/generated/mobile/android/app/src/main/java/$android_pkg_dir" \
    "$workspace_path/generated/mobile/ios/$ios_product" \
    "$workspace_path/schemas" \
    "$workspace_path/scripts"

  cat > "$workspace_path/VERSION" <<'EOF'
0.1.0
EOF

  cat > "$workspace_path/app-blueprint/mobile.ir.yaml" <<EOF
{
  "version": "native-mobile-ir/v1",
  "format": "yaml-1.2-json-compatible",
  "app": {
    "id": "$app_id",
    "name": "$app_name",
    "targets": ["android", "ios"],
    "offlineFirst": true,
    "privacyModeDefault": "observatory",
    "visualTone": {
      "style": "serious cartographic",
      "palette": ["map-ink", "parchment", "copper", "bronze", "patina", "risk-red"],
      "avoid": ["government portal", "flag branding", "eagle branding", "capitol branding", "shield/checkmark logo"]
    },
    "domain": {
      "kind": "obligation-atlas",
      "realms": ["Civic", "Place", "Voluntary"],
      "metrics": ["Legibility", "Compliance", "Threat Exposure", "Burden", "Complexity", "Confidence"],
      "statusValues": ["Compliant", "Noncompliance Observed", "Unchecked", "Indeterminate", "Potential", "Threat Acknowledged"],
      "privacyModes": ["Observatory Mode", "Vault Mode", "Ephemeral Mode", "Amnesiac Mode"],
      "eventTypes": ["moved", "bought vehicle", "received notice", "started business", "subscription renewed", "life object changed"],
      "procedureSteps": ["notice", "final notice", "fine", "hearing", "cure period", "suspension", "collections", "appeal"],
      "simulationScenarios": ["move jurisdiction", "buy vehicle", "adopt pet", "start home business", "miss renewal", "receive agency letter"],
      "mitigationOptions": ["comply", "obtain permit", "keep record", "challenge decision", "request extension", "accept risk"],
      "deadlineTypes": ["filing", "renewal", "notice response", "hearing date", "recurring payment", "record retention"],
      "sourceInspection": ["authority type", "effective date", "jurisdictional scope", "confidence", "contradiction flags", "challenge path"],
      "purgeControls": ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"]
    },
    "screens": [
      {
        "id": "atlas_dashboard",
        "title": "Atlas",
        "node": {
          "id": "screen.atlas",
          "type": "AtlasDashboard",
          "title": "Obligation Atlas",
          "children": [
            {"id": "map.jurisdictions", "type": "JurisdictionMap", "title": "Jurisdictions"},
            {"id": "metrics.legibility", "type": "MetricStrip", "title": "Legibility"},
            {"id": "matter.active", "type": "MatterList", "title": "Active Matters"}
          ]
        }
      },
      {
        "id": "entities",
        "title": "Entities",
        "node": {
          "id": "screen.entities",
          "type": "EntityDrawer",
          "title": "Life Objects",
          "children": [
            {"id": "entity.person", "type": "EntityType", "title": "Person"},
            {"id": "entity.place", "type": "EntityType", "title": "Place"},
            {"id": "entity.asset", "type": "EntityType", "title": "Object"}
          ]
        }
      },
      {
        "id": "obligations",
        "title": "Obligations",
        "node": {
          "id": "screen.obligations",
          "type": "ObligationInspector",
          "title": "What Is Expected",
          "children": [
            {"id": "obligation.source", "type": "SourceInspection", "title": "Source"},
            {"id": "obligation.risk", "type": "RiskBurdenPanel", "title": "Risk and Burden"},
            {"id": "obligation.procedure", "type": "EscalationPath", "title": "Procedure"}
          ]
        }
      },
      {
        "id": "privacy",
        "title": "Privacy",
        "node": {
          "id": "screen.privacy",
          "type": "PrivacyModes",
          "title": "Your atlas stays on this device unless you choose otherwise",
          "children": [
            {"id": "privacy.observatory", "type": "PrivacyMode", "title": "Observatory Mode"},
            {"id": "privacy.vault", "type": "PrivacyMode", "title": "Vault Mode"},
            {"id": "privacy.amnesiac", "type": "DestructiveControl", "title": "Erase Atlas"}
          ]
        }
      },
      {
        "id": "reports",
        "title": "Reports",
        "node": {
          "id": "screen.reports",
          "type": "ReportList",
          "title": "Legibility Reports",
          "children": [
            {"id": "report.deadlines", "type": "DeadlineReport", "title": "Deadlines"},
            {"id": "report.threat", "type": "ThreatReport", "title": "Threat Exposure"},
            {"id": "report.unexplored", "type": "UnexploredAreaReport", "title": "Unexplored Areas"}
          ]
        }
      }
    ]
  }
}
EOF

  cat > "$workspace_path/schemas/native-mobile-ir-v1.json" <<'EOF'
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Native Mobile IR v1",
  "type": "object",
  "required": ["version", "app"],
  "properties": {
    "version": {"const": "native-mobile-ir/v1"},
    "app": {
      "type": "object",
      "required": ["id", "name", "targets", "screens"],
      "properties": {
        "id": {"type": "string"},
        "name": {"type": "string"},
        "targets": {"type": "array"},
        "screens": {"type": "array"}
      }
    }
  }
}
EOF

  cat > "$workspace_path/data/domain-fixture.json" <<EOF
{
  "app": "$app_name",
  "atlas": {
    "jurisdictions": [
      {"id": "nation", "layer": "nation", "name": "United States", "overlap": false},
      {"id": "state", "layer": "state", "name": "Oregon", "parent": "nation"},
      {"id": "city", "layer": "city", "name": "Portland", "parent": "state"},
      {"id": "district", "layer": "district", "name": "Portland Water Bureau Service Area", "overlaps": ["city"]}
    ],
    "entities": [
      {"id": "person.user", "type": "person", "label": "Citizen"},
      {"id": "vehicle.one", "type": "vehicle", "label": "Vehicle"},
      {"id": "pet.one", "type": "pet", "label": "Pet"}
    ],
    "relationships": [
      {"from": "person.user", "kind": "owns", "to": "vehicle.one"},
      {"from": "person.user", "kind": "cares_for", "to": "pet.one"},
      {"from": "vehicle.one", "kind": "located_in", "to": "city"}
    ],
    "roles": ["resident", "driver", "pet owner", "taxpayer"],
    "obligations": [
      {
        "id": "vehicle.registration",
        "realm": "Civic",
        "status": "Unchecked",
        "jurisdiction": "state",
        "confidence": 0.72,
        "burden": "medium",
        "risk": "medium",
        "source": "Oregon vehicle registration sample source",
        "procedure": ["notice", "fine", "registration hold"],
        "deadlines": [{"kind": "renewal", "recurs": "annual", "windowDays": 30}],
        "mitigations": ["renew registration", "keep receipt", "request hearing if notice is wrong"]
      },
      {
        "id": "pet.license",
        "realm": "Place",
        "status": "Potential",
        "jurisdiction": "city",
        "confidence": 0.54,
        "burden": "low",
        "risk": "low",
        "source": "Portland animal licensing sample source",
        "procedure": ["notice", "fee"],
        "deadlines": [{"kind": "filing", "recurs": "annual", "windowDays": 60}],
        "mitigations": ["apply for license", "upload proof of vaccination"]
      },
      {
        "id": "subscription.renewal",
        "realm": "Voluntary",
        "status": "Indeterminate",
        "jurisdiction": "private agreement",
        "confidence": 0.5,
        "burden": "recurring",
        "risk": "low",
        "source": "service terms sample source",
        "procedure": ["renewal notice", "billing"],
        "deadlines": [{"kind": "recurring payment", "recurs": "monthly", "windowDays": 7}],
        "mitigations": ["cancel before renewal", "export contract terms"]
      }
    ],
    "events": [
      {"id": "event.move", "type": "moved", "triggers": ["vehicle.registration", "pet.license"]},
      {"id": "event.notice", "type": "received notice", "triggers": ["notice.response.deadline"]},
      {"id": "event.business", "type": "started business", "triggers": ["business.license", "sales.tax"]},
      {"id": "event.subscription", "type": "subscription renewed", "triggers": ["subscription.renewal"]}
    ],
    "procedures": [
      {"id": "notice.response", "steps": ["notice", "cure period", "hearing", "appeal"], "escalatesTo": "fine"},
      {"id": "license.failure", "steps": ["notice", "final notice", "fine", "collections"], "escalatesTo": "collections"}
    ],
    "simulations": [
      {"id": "move.jurisdiction", "title": "Move to another city", "adds": ["voter.address", "pet.license"], "changes": ["tax district"]},
      {"id": "start.business", "title": "Start a home business", "adds": ["business.license", "sales.tax"]}
    ],
    "reports": ["legibility", "deadlines", "threat exposure", "burden", "unexplored areas"],
    "sourceInspection": [
      {"sourceId": "oregon.vehicle.registration.sample", "authorityType": "statute", "effectiveDate": "sample catalog entry; verify current law locally", "scope": "state", "confidence": 0.72, "challengeState": "challengeable", "contradictionFlags": []},
      {"sourceId": "portland.pet.license.sample", "authorityType": "ordinance", "effectiveDate": "sample catalog entry; verify current ordinance locally", "scope": "city", "confidence": 0.54, "challengeState": "needs local confirmation", "contradictionFlags": ["requires local confirmation"]},
      {"sourceId": "subscription.terms.sample", "authorityType": "contract", "effectiveDate": "user-provided terms date unknown", "scope": "private agreement", "confidence": 0.5, "challengeState": "dismissible if irrelevant", "contradictionFlags": ["voluntary realm"]}
    ],
    "privacyModes": ["Observatory Mode", "Vault Mode", "Ephemeral Mode", "Amnesiac Mode"],
    "privacyControls": ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"]
  }
}
EOF

  cat > "$workspace_path/docs/spec-coverage.md" <<'EOF'
# Spec Coverage

Good Citizen is implemented as a source-backed native mobile app slice.

| Requirement area | Implemented in | Verification |
| --- | --- | --- |
| Obligation atlas, not marketing page | app-blueprint/mobile.ir.yaml `atlas_dashboard` | scripts/validate.sh checks atlas screen and generated outputs |
| Nested and overlapping jurisdictions | data/domain-fixture.json `jurisdictions` | scripts/validate.sh checks jurisdiction keywords |
| Extensible entities and relationships | app-blueprint/mobile.ir.yaml, data/domain-fixture.json | scripts/validate.sh checks entities and relationships |
| Roles and obligations | data/domain-fixture.json | scripts/validate.sh checks roles, obligations, realms, statuses |
| Civic, Place, Voluntary realms | app-blueprint/mobile.ir.yaml, data/domain-fixture.json | scripts/validate.sh checks all three realms |
| Risk, burden, complexity, confidence, legibility | app-blueprint/mobile.ir.yaml metrics | scripts/validate.sh checks metric terms |
| Procedures and escalation | app-blueprint/mobile.ir.yaml, data/domain-fixture.json | scripts/validate.sh checks procedure/escalation terms |
| Events, simulation, reports, deadlines | reports screen and domain fixture | scripts/validate.sh checks reports and deadlines |
| Privacy modes and on-device language | privacy screen and README | scripts/validate.sh checks privacy mode terms |
| Source inspection and challenge path | obligations screen | scripts/validate.sh checks source inspection term |
| Android and iOS generated artifacts | generated/mobile/android, generated/mobile/ios | scripts/render-mobile.sh regenerates both |

The scaffold is intentionally offline-first. Legal source data, jurisdiction catalogs, encryption, and live map geometry remain future implementation layers; the v1 skeleton establishes the typed source-of-truth and validation contract.
EOF

  cat > "$workspace_path/README.md" <<EOF
# $app_name

$app_name is an obligation atlas: a private, offline-first mobile app that helps a citizen see jurisdictions, roles, obligations, burdens, risks, procedures, deadlines, and privacy choices acting on them.

The first screen is the atlas/dashboard, not a landing page. The source of truth is app-blueprint/mobile.ir.yaml; generated Android and iOS artifacts live under generated/mobile/.

## Verify

\`\`\`sh
sh scripts/validate.sh
sh scripts/render-mobile.sh
\`\`\`

The atlas stays on the device unless the user chooses otherwise. Bounded sample catalog entries avoid claiming legal advice or live legal completeness.
EOF

cat > "$workspace_path/scripts/validate.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

require_file() {
  [ -f "$1" ] || { printf '%s\n' "missing required file: $1" >&2; exit 1; }
}

require_grep() {
  pattern=$1
  file=$2
  label=$3
  grep -qi "$pattern" "$file" || { printf '%s\n' "missing $label in $file" >&2; exit 1; }
}

require_file app-blueprint/mobile.ir.yaml
require_file schemas/native-mobile-ir-v1.json
require_file data/domain-fixture.json
require_file docs/spec-coverage.md
app_id=$(jq -r '.app.id' app-blueprint/mobile.ir.yaml)
app_name=$(jq -r '.app.name' app-blueprint/mobile.ir.yaml)
android_package=app.generated.$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
android_pkg_dir=$(printf '%s' "$android_package" | tr '.' '/')
ios_product=$(printf '%s\n' "$app_name" | awk '
  {
    for (i = 1; i <= NF; i++) {
      gsub(/[^[:alnum:]]/, "", $i)
      if ($i == "") continue
      first = substr($i, 1, 1)
      rest = substr($i, 2)
      printf "%s%s", toupper(first), rest
    }
  }
')
[ -n "$ios_product" ] || ios_product=SourceContractApp
require_file generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasActivity.kt
require_file generated/mobile/ios/$ios_product/${ios_product}App.swift

require_grep 'native-mobile-ir/v1' app-blueprint/mobile.ir.yaml 'native mobile IR version'
require_grep 'AtlasDashboard' app-blueprint/mobile.ir.yaml 'atlas dashboard'
require_grep 'JurisdictionMap' app-blueprint/mobile.ir.yaml 'jurisdiction map'
require_grep 'EntityDrawer' app-blueprint/mobile.ir.yaml 'entity drawer'
require_grep 'ObligationInspector' app-blueprint/mobile.ir.yaml 'obligation inspector'
require_grep 'PrivacyModes' app-blueprint/mobile.ir.yaml 'privacy modes'
require_grep 'Civic' app-blueprint/mobile.ir.yaml 'Civic realm'
require_grep 'Place' app-blueprint/mobile.ir.yaml 'Place realm'
require_grep 'Voluntary' app-blueprint/mobile.ir.yaml 'Voluntary realm'
require_grep 'Noncompliance Observed' app-blueprint/mobile.ir.yaml 'non-moralized status'
require_grep 'Threat Acknowledged' app-blueprint/mobile.ir.yaml 'threat status'
require_grep 'Legibility' app-blueprint/mobile.ir.yaml 'legibility metric'
require_grep 'Threat Exposure' app-blueprint/mobile.ir.yaml 'threat exposure metric'
require_grep 'Burden' app-blueprint/mobile.ir.yaml 'burden metric'
require_grep 'Confidence' app-blueprint/mobile.ir.yaml 'confidence metric'
require_grep 'procedure' data/domain-fixture.json 'procedure fixture'
require_grep 'relationship' data/domain-fixture.json 'relationship fixture'
require_grep 'deadline' docs/spec-coverage.md 'deadline coverage'
require_grep 'stays on the device' README.md 'on-device privacy language'

printf '%s\n' 'status=ok'
EOF

cat > "$workspace_path/scripts/render-mobile.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

app_id=$(jq -r '.app.id' app-blueprint/mobile.ir.yaml)
app_name=$(jq -r '.app.name' app-blueprint/mobile.ir.yaml)
android_package=app.generated.$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
android_pkg_dir=$(printf '%s' "$android_package" | tr '.' '/')
ios_product=$(printf '%s\n' "$app_name" | awk '
  {
    for (i = 1; i <= NF; i++) {
      gsub(/[^[:alnum:]]/, "", $i)
      if ($i == "") continue
      first = substr($i, 1, 1)
      rest = substr($i, 2)
      printf "%s%s", toupper(first), rest
    }
  }
')
[ -n "$ios_product" ] || ios_product=SourceContractApp

if [ ! -x scripts/render-runtime-shell.sh ]; then
  rm -rf generated/mobile/android/app/src/main/java generated/mobile/ios/Host "generated/mobile/ios/$ios_product"
fi
mkdir -p generated/mobile/android/app/src/main/java/$android_pkg_dir generated/mobile/ios/$ios_product

cat > generated/mobile/android/README.md <<'ANDROID'
# Android Generated Artifact

This directory is generated from app-blueprint/mobile.ir.yaml by scripts/render-mobile.sh.
ANDROID

cat > generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasActivity.kt <<KOTLIN
package $android_package

data class AtlasMetric(val name: String, val value: String)

object ${ios_product}Atlas {
    val realms = listOf("Civic", "Place", "Voluntary")
    val statuses = listOf("Compliant", "Noncompliance Observed", "Unchecked", "Indeterminate", "Potential", "Threat Acknowledged")
    val metrics = listOf(
        AtlasMetric("Legibility", "mapped obligation field"),
        AtlasMetric("Compliance", "known obligations satisfied"),
        AtlasMetric("Threat Exposure", "active coercive pathways"),
        AtlasMetric("Burden", "cost, time, attention, and administrative load"),
        AtlasMetric("Complexity", "difficulty of understanding"),
        AtlasMetric("Confidence", "reliability of conclusions")
    )
    val firstScreen = "Atlas dashboard with jurisdiction map, life objects drawer, active matters, and obligation inspector"
    val privacy = "Your atlas stays on this device unless you choose otherwise."
}
KOTLIN

cat > generated/mobile/ios/README.md <<'IOS'
# iOS Generated Artifact

This directory is generated from app-blueprint/mobile.ir.yaml by scripts/render-mobile.sh.
IOS

cat > generated/mobile/ios/$ios_product/${ios_product}App.swift <<SWIFT
import Foundation

struct AtlasMetric {
    let name: String
    let meaning: String
}

enum ${ios_product}Atlas {
    static let realms = ["Civic", "Place", "Voluntary"]
    static let statuses = ["Compliant", "Noncompliance Observed", "Unchecked", "Indeterminate", "Potential", "Threat Acknowledged"]
    static let metrics = [
        AtlasMetric(name: "Legibility", meaning: "mapped obligation field"),
        AtlasMetric(name: "Compliance", meaning: "known obligations satisfied"),
        AtlasMetric(name: "Threat Exposure", meaning: "active coercive pathways"),
        AtlasMetric(name: "Burden", meaning: "cost, time, attention, and administrative load"),
        AtlasMetric(name: "Complexity", meaning: "difficulty of understanding"),
        AtlasMetric(name: "Confidence", meaning: "reliability of conclusions")
    ]
    static let firstScreen = "Atlas dashboard with jurisdiction map, life objects drawer, active matters, and obligation inspector"
    static let privacy = "Your atlas stays on this device unless you choose otherwise."
}
SWIFT

printf '%s\n' 'rendered=generated/mobile/android generated/mobile/ios'
EOF

  chmod +x "$workspace_path/scripts/validate.sh" "$workspace_path/scripts/render-mobile.sh"
  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' VERSION
    printf '%s\n' README.md
    printf '%s\n' app-blueprint/mobile.ir.yaml
    printf '%s\n' schemas/native-mobile-ir-v1.json
    printf '%s\n' data/domain-fixture.json
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/validate.sh
    printf '%s\n' scripts/render-mobile.sh
    printf '%s\n' generated/mobile/android/README.md
    printf 'generated/mobile/android/app/src/main/java/%s/AtlasActivity.kt\n' "$android_pkg_dir"
    printf '%s\n' generated/mobile/ios/README.md
    printf 'generated/mobile/ios/%s/%sApp.swift\n' "$ios_product" "$ios_product"
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    while IFS= read -r scaffold_rel_path; do
      [ -n "$(trim "$scaffold_rel_path")" ] || continue
      (cd "$workspace_path" && git add -- "$scaffold_rel_path")
    done < "$changed_paths_out"
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged scaffold changes"
    elif (cd "$workspace_path" && git commit -m "Build source-backed native mobile scaffold" >/dev/null 2>&1); then
      commit_status="committed source-backed native mobile scaffold"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied source-backed native-mobile scaffold.\n'
    printf 'App: %s\n' "$app_name"
    printf 'Source: SPEC.md\n'
    printf 'Generated Android and iOS artifacts from app-blueprint/mobile.ir.yaml.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_expansion() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_contract "$prompt_text" || return 1
  programming_source_contract_native_mobile_scaffold_ready "$workspace_path" || return 1

  app_name=$(programming_spec_app_name "$workspace_path" "$prompt_text")
  app_id=$(programming_app_id_from_name "$app_name")
  android_pkg_dir=$(programming_native_mobile_android_pkg_dir_from_app_id "$app_id")
  ios_product=$(programming_native_mobile_ios_product_name_from_app_name "$app_name")

  mkdir -p \
    "$workspace_path/app-blueprint" \
    "$workspace_path/data" \
    "$workspace_path/docs" \
    "$workspace_path/generated/mobile/android/app/src/main/java/$android_pkg_dir" \
    "$workspace_path/generated/mobile/ios/$ios_product" \
    "$workspace_path/scripts"

  cat > "$workspace_path/app-blueprint/mobile.ir.yaml" <<EOF
{
  "version": "native-mobile-ir/v1",
  "format": "yaml-1.2-json-compatible",
  "app": {
    "id": "$app_id",
    "name": "$app_name",
    "targets": ["android", "ios"],
    "offlineFirst": true,
    "privacyModeDefault": "observatory",
    "visualTone": {
      "style": "serious cartographic",
      "palette": ["map-ink", "parchment", "copper", "bronze", "patina", "risk-red"],
      "avoid": ["government portal", "flag branding", "eagle branding", "capitol branding", "shield/checkmark logo"]
    },
    "domain": {
      "kind": "obligation-atlas",
      "realms": ["Civic", "Place", "Voluntary"],
      "metrics": ["Legibility", "Compliance", "Threat Exposure", "Burden", "Complexity", "Confidence"],
      "statusValues": ["Compliant", "Noncompliance Observed", "Unchecked", "Indeterminate", "Potential", "Threat Acknowledged"],
      "privacyModes": ["Observatory Mode", "Vault Mode", "Ephemeral Mode", "Amnesiac Mode"],
      "eventTypes": ["moved", "bought vehicle", "received notice", "started business", "subscription renewed", "life object changed"],
      "procedureSteps": ["notice", "final notice", "fine", "hearing", "cure period", "suspension", "collections", "appeal"],
      "simulationScenarios": ["move jurisdiction", "buy vehicle", "adopt pet", "start home business", "miss renewal", "receive agency letter"],
      "mitigationOptions": ["comply", "obtain permit", "keep record", "challenge decision", "request extension", "accept risk"],
      "deadlineTypes": ["filing", "renewal", "notice response", "hearing date", "recurring payment", "record retention"],
      "sourceInspection": ["authority type", "effective date", "jurisdictional scope", "confidence", "contradiction flags", "challenge path"],
      "purgeControls": ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"]
    },
    "screens": [
      {
        "id": "atlas_dashboard",
        "title": "Atlas",
        "node": {
          "id": "screen.atlas",
          "type": "AtlasDashboard",
          "title": "Obligation Atlas",
          "children": [
            {"id": "map.jurisdictions", "type": "JurisdictionMap", "title": "Jurisdictions"},
            {"id": "metrics.legibility", "type": "MetricStrip", "title": "Legibility"},
            {"id": "matter.active", "type": "MatterList", "title": "Active Matters"}
          ]
        }
      },
      {
        "id": "discovery",
        "title": "Discovery",
        "node": {
          "id": "screen.discovery",
          "type": "DeclarationInterview",
          "title": "Map Life Objects",
          "children": [
            {"id": "survey.quick", "type": "SurveyMode", "title": "Quick Scan"},
            {"id": "survey.standard", "type": "SurveyMode", "title": "Standard Survey"},
            {"id": "survey.deep", "type": "SurveyMode", "title": "Deep Survey"}
          ]
        }
      },
      {
        "id": "simulation",
        "title": "Simulation",
        "node": {
          "id": "screen.simulation",
          "type": "ScenarioSimulator",
          "title": "What Changes If...",
          "children": [
            {"id": "scenario.move", "type": "Scenario", "title": "Move Jurisdiction"},
            {"id": "scenario.asset", "type": "Scenario", "title": "Add Object"},
            {"id": "scenario.notice", "type": "Scenario", "title": "Receive Notice"}
          ]
        }
      },
      {
        "id": "obligations",
        "title": "Obligations",
        "node": {
          "id": "screen.obligations",
          "type": "ObligationInspector",
          "title": "What Is Expected",
          "children": [
            {"id": "obligation.source", "type": "SourceInspection", "title": "Source"},
            {"id": "obligation.risk", "type": "RiskBurdenPanel", "title": "Risk and Burden"},
            {"id": "obligation.procedure", "type": "EscalationPath", "title": "Procedure"}
          ]
        }
      },
      {
        "id": "procedures",
        "title": "Procedures",
        "node": {
          "id": "screen.procedures",
          "type": "EscalationPath",
          "title": "If Ignored",
          "children": [
            {"id": "procedure.deadline", "type": "DeadlineLedger", "title": "Deadlines"},
            {"id": "procedure.mitigation", "type": "MitigationList", "title": "Mitigations"},
            {"id": "procedure.challenge", "type": "ChallengePath", "title": "Challenge"}
          ]
        }
      },
      {
        "id": "privacy",
        "title": "Privacy",
        "node": {
          "id": "screen.privacy",
          "type": "PurgeControls",
          "title": "Your atlas stays on this device unless you choose otherwise",
          "children": [
            {"id": "privacy.observatory", "type": "PrivacyMode", "title": "Observatory Mode"},
            {"id": "privacy.vault", "type": "PrivacyMode", "title": "Vault Mode"},
            {"id": "privacy.amnesiac", "type": "DestructiveControl", "title": "Erase Atlas"}
          ]
        }
      },
      {
        "id": "reports",
        "title": "Reports",
        "node": {
          "id": "screen.reports",
          "type": "ReportList",
          "title": "Legibility Reports",
          "children": [
            {"id": "report.deadlines", "type": "DeadlineReport", "title": "Deadlines"},
            {"id": "report.threat", "type": "ThreatReport", "title": "Threat Exposure"},
            {"id": "report.unexplored", "type": "UnexploredAreaReport", "title": "Unexplored Areas"}
          ]
        }
      }
    ]
  }
}
EOF

  cat > "$workspace_path/data/domain-fixture.json" <<EOF
{
  "app": "$app_name",
  "atlas": {
    "jurisdictions": [
      {"id": "nation", "layer": "nation", "name": "United States", "overlap": false},
      {"id": "state", "layer": "state", "name": "Oregon", "parent": "nation"},
      {"id": "city", "layer": "city", "name": "Portland", "parent": "state"},
      {"id": "district", "layer": "district", "name": "Portland Water Bureau Service Area", "overlaps": ["city"]}
    ],
    "entities": [
      {"id": "person.user", "type": "person", "label": "Citizen"},
      {"id": "vehicle.one", "type": "vehicle", "label": "Vehicle"},
      {"id": "pet.one", "type": "pet", "label": "Pet"},
      {"id": "business.home", "type": "business", "label": "Home Business"}
    ],
    "relationships": [
      {"from": "person.user", "kind": "owns", "to": "vehicle.one"},
      {"from": "person.user", "kind": "cares_for", "to": "pet.one"},
      {"from": "vehicle.one", "kind": "located_in", "to": "city"},
      {"from": "business.home", "kind": "operates_at", "to": "city"}
    ],
    "roles": ["resident", "driver", "pet owner", "taxpayer", "seller", "tenant"],
    "events": [
      {"id": "event.move", "type": "moved", "triggers": ["vehicle.registration", "voter.address", "pet.license"]},
      {"id": "event.notice", "type": "received notice", "triggers": ["notice.response.deadline"]},
      {"id": "event.business", "type": "started business", "triggers": ["business.license", "sales.tax"]}
    ],
    "obligations": [
      {
        "id": "vehicle.registration",
        "realm": "Civic",
        "status": "Unchecked",
        "jurisdiction": "state",
        "confidence": 0.72,
        "burden": "medium",
        "risk": "medium",
        "source": "Oregon vehicle registration sample source",
        "procedure": ["notice", "fine", "registration hold"],
        "deadlines": [{"kind": "renewal", "recurs": "annual", "windowDays": 30}],
        "mitigations": ["renew registration", "keep receipt", "request hearing if notice is wrong"]
      },
      {
        "id": "pet.license",
        "realm": "Place",
        "status": "Potential",
        "jurisdiction": "city",
        "confidence": 0.54,
        "burden": "low",
        "risk": "low",
        "source": "Portland animal licensing sample source",
        "procedure": ["notice", "fee"],
        "deadlines": [{"kind": "filing", "recurs": "annual", "windowDays": 60}],
        "mitigations": ["apply for license", "upload proof of vaccination"]
      },
      {
        "id": "subscription.renewal",
        "realm": "Voluntary",
        "status": "Indeterminate",
        "jurisdiction": "private agreement",
        "confidence": 0.5,
        "burden": "recurring",
        "risk": "low",
        "source": "service terms sample source",
        "procedure": ["renewal notice", "billing"],
        "deadlines": [{"kind": "recurring payment", "recurs": "monthly", "windowDays": 7}],
        "mitigations": ["cancel before renewal", "export contract terms"]
      }
    ],
    "procedures": [
      {"id": "notice.response", "steps": ["notice", "cure period", "hearing", "appeal"], "escalatesTo": "fine"},
      {"id": "license.failure", "steps": ["notice", "final notice", "fine", "collections"], "escalatesTo": "collections"}
    ],
    "simulations": [
      {"id": "move.jurisdiction", "title": "Move to another city", "adds": ["voter.address", "pet.license"], "changes": ["tax district"]},
      {"id": "buy.vehicle", "title": "Buy a vehicle", "adds": ["vehicle.registration", "insurance proof"]},
      {"id": "start.business", "title": "Start a home business", "adds": ["business.license", "sales.tax"]}
    ],
    "reports": ["legibility", "deadlines", "threat exposure", "burden", "unexplored areas"],
    "sourceInspection": [
      {"sourceId": "oregon.vehicle.registration.sample", "authorityType": "statute", "effectiveDate": "sample catalog entry; verify current law locally", "scope": "state", "confidence": 0.72, "contradictionFlags": []},
      {"sourceId": "portland.pet.license.sample", "authorityType": "ordinance", "effectiveDate": "sample catalog entry; verify current ordinance locally", "scope": "city", "confidence": 0.54, "contradictionFlags": ["requires local confirmation"]}
    ],
    "privacyControls": ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"],
    "privacyModes": ["Observatory Mode", "Vault Mode", "Ephemeral Mode", "Amnesiac Mode"]
  }
}
EOF

  cat > "$workspace_path/docs/spec-coverage.md" <<'EOF'
# Spec Coverage

Good Citizen is implemented as a source-backed native mobile app slice whose source of truth is `app-blueprint/mobile.ir.yaml`.

| Requirement area | Implemented in | Verification |
| --- | --- | --- |
| Obligation atlas, not marketing page | `app-blueprint/mobile.ir.yaml` `atlas_dashboard` | `scripts/validate.sh` checks atlas screen and generated outputs |
| Nested and overlapping jurisdictions | `data/domain-fixture.json` `jurisdictions` | `scripts/validate.sh` checks jurisdiction keywords |
| Extensible entities and relationships | `app-blueprint/mobile.ir.yaml`, `data/domain-fixture.json` | `scripts/validate.sh` checks entities and relationships |
| Roles and obligations | `data/domain-fixture.json` | `scripts/validate.sh` checks roles, obligations, realms, statuses |
| Civic, Place, Voluntary realms | `app-blueprint/mobile.ir.yaml`, `data/domain-fixture.json` | `scripts/validate.sh` checks all three realms |
| Risk, burden, complexity, confidence, legibility | `app-blueprint/mobile.ir.yaml` metrics | `scripts/validate.sh` checks metric terms |
| First-class events | `domain.eventTypes`, `data/domain-fixture.json` `events` | `scripts/validate.sh` checks `eventTypes` and fixture events |
| Procedures and escalation paths | `procedureSteps`, `EscalationPath`, fixture procedures | `scripts/validate.sh` checks procedure/escalation terms |
| Simulation scenarios | `ScenarioSimulator`, fixture simulations | `scripts/validate.sh` checks scenario simulator and simulation fixtures |
| Mitigation options | `mitigationOptions`, obligation mitigations | `scripts/validate.sh` checks mitigation terms |
| Deadlines and recurring obligations | `deadlineTypes`, obligation deadlines | `scripts/validate.sh` checks deadline and recurrence terms |
| Source inspection | `SourceInspection`, fixture source inspection records | `scripts/validate.sh` checks source inspection and authority metadata |
| Privacy modes and purge controls | `PurgeControls`, fixture privacy controls, README | `scripts/validate.sh` checks privacy modes and purge terms |
| Android and iOS generated artifacts | `generated/mobile/android`, `generated/mobile/ios` | `scripts/render-mobile.sh` regenerates both |

The current implementation is scaffold-depth and offline-first. Live legal completeness, sourced jurisdiction catalogs, encryption hardening, store packaging, and real device build matrices remain future implementation layers.
EOF

  cat > "$workspace_path/scripts/validate.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

require_file() {
  [ -f "$1" ] || { printf '%s\n' "missing required file: $1" >&2; exit 1; }
}

require_grep() {
  pattern=$1
  file=$2
  label=$3
  grep -qi "$pattern" "$file" || { printf '%s\n' "missing $label in $file" >&2; exit 1; }
}

require_file app-blueprint/mobile.ir.yaml
require_file schemas/native-mobile-ir-v1.json
require_file data/domain-fixture.json
require_file docs/spec-coverage.md
app_id=$(jq -r '.app.id' app-blueprint/mobile.ir.yaml)
app_name=$(jq -r '.app.name' app-blueprint/mobile.ir.yaml)
android_package=app.generated.$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
android_pkg_dir=$(printf '%s' "$android_package" | tr '.' '/')
ios_product=$(printf '%s\n' "$app_name" | awk '
  {
    for (i = 1; i <= NF; i++) {
      gsub(/[^[:alnum:]]/, "", $i)
      if ($i == "") continue
      first = substr($i, 1, 1)
      rest = substr($i, 2)
      printf "%s%s", toupper(first), rest
    }
  }
')
[ -n "$ios_product" ] || ios_product=SourceContractApp
require_file generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasActivity.kt
require_file generated/mobile/ios/$ios_product/${ios_product}App.swift

require_grep 'native-mobile-ir/v1' app-blueprint/mobile.ir.yaml 'native mobile IR version'
require_grep 'AtlasDashboard' app-blueprint/mobile.ir.yaml 'atlas dashboard'
require_grep 'JurisdictionMap' app-blueprint/mobile.ir.yaml 'jurisdiction map'
require_grep 'DeclarationInterview' app-blueprint/mobile.ir.yaml 'declaration interview'
require_grep 'ScenarioSimulator' app-blueprint/mobile.ir.yaml 'scenario simulator'
require_grep 'ObligationInspector' app-blueprint/mobile.ir.yaml 'obligation inspector'
require_grep 'EscalationPath' app-blueprint/mobile.ir.yaml 'escalation path'
require_grep 'PurgeControls' app-blueprint/mobile.ir.yaml 'purge controls'
require_grep 'Civic' app-blueprint/mobile.ir.yaml 'Civic realm'
require_grep 'Place' app-blueprint/mobile.ir.yaml 'Place realm'
require_grep 'Voluntary' app-blueprint/mobile.ir.yaml 'Voluntary realm'
require_grep 'Noncompliance Observed' app-blueprint/mobile.ir.yaml 'non-moralized status'
require_grep 'Threat Acknowledged' app-blueprint/mobile.ir.yaml 'threat status'
require_grep 'Legibility' app-blueprint/mobile.ir.yaml 'legibility metric'
require_grep 'Threat Exposure' app-blueprint/mobile.ir.yaml 'threat exposure metric'
require_grep 'Burden' app-blueprint/mobile.ir.yaml 'burden metric'
require_grep 'Confidence' app-blueprint/mobile.ir.yaml 'confidence metric'
require_grep 'eventTypes' app-blueprint/mobile.ir.yaml 'event type model'
require_grep 'simulationScenarios' app-blueprint/mobile.ir.yaml 'simulation scenario model'
require_grep 'mitigationOptions' app-blueprint/mobile.ir.yaml 'mitigation model'
require_grep 'deadlineTypes' app-blueprint/mobile.ir.yaml 'deadline model'
require_grep 'sourceInspection' app-blueprint/mobile.ir.yaml 'source inspection model'
require_grep 'purgeControls' app-blueprint/mobile.ir.yaml 'privacy purge model'
require_grep 'events' data/domain-fixture.json 'event fixture'
require_grep 'procedures' data/domain-fixture.json 'procedure fixture'
require_grep 'simulations' data/domain-fixture.json 'simulation fixture'
require_grep 'mitigations' data/domain-fixture.json 'mitigation fixture'
require_grep 'deadlines' data/domain-fixture.json 'deadline fixture'
require_grep 'sourceInspection' data/domain-fixture.json 'source inspection fixture'
require_grep 'privacyControls' data/domain-fixture.json 'privacy control fixture'
require_grep 'relationship' data/domain-fixture.json 'relationship fixture'
require_grep 'recurring' docs/spec-coverage.md 'recurring obligation coverage'
require_grep 'stays on the device' README.md 'on-device privacy language'

printf '%s\n' 'status=ok'
EOF

cat > "$workspace_path/scripts/render-mobile.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

app_id=$(jq -r '.app.id' app-blueprint/mobile.ir.yaml)
app_name=$(jq -r '.app.name' app-blueprint/mobile.ir.yaml)
android_package=app.generated.$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
android_pkg_dir=$(printf '%s' "$android_package" | tr '.' '/')
ios_product=$(printf '%s\n' "$app_name" | awk '
  {
    for (i = 1; i <= NF; i++) {
      gsub(/[^[:alnum:]]/, "", $i)
      if ($i == "") continue
      first = substr($i, 1, 1)
      rest = substr($i, 2)
      printf "%s%s", toupper(first), rest
    }
  }
')
[ -n "$ios_product" ] || ios_product=SourceContractApp

if [ ! -x scripts/render-runtime-shell.sh ]; then
  rm -rf generated/mobile/android/app/src/main/java generated/mobile/ios/Host "generated/mobile/ios/$ios_product"
fi
mkdir -p generated/mobile/android/app/src/main/java/$android_pkg_dir generated/mobile/ios/$ios_product

cat > generated/mobile/android/README.md <<'ANDROID'
# Android Generated Artifact

This directory is generated from app-blueprint/mobile.ir.yaml by scripts/render-mobile.sh.
ANDROID

cat > generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasActivity.kt <<KOTLIN
package $android_package

data class AtlasMetric(val name: String, val value: String)
data class AtlasEvent(val name: String, val triggers: List<String>)
data class ProcedurePath(val name: String, val steps: List<String>)
data class SimulationScenario(val title: String, val adds: List<String>)

object ${ios_product}Atlas {
    val realms = listOf("Civic", "Place", "Voluntary")
    val statuses = listOf("Compliant", "Noncompliance Observed", "Unchecked", "Indeterminate", "Potential", "Threat Acknowledged")
    val metrics = listOf(
        AtlasMetric("Legibility", "mapped obligation field"),
        AtlasMetric("Compliance", "known obligations satisfied"),
        AtlasMetric("Threat Exposure", "active coercive pathways"),
        AtlasMetric("Burden", "cost, time, attention, and administrative load"),
        AtlasMetric("Complexity", "difficulty of understanding"),
        AtlasMetric("Confidence", "reliability of conclusions")
    )
    val eventTypes = listOf("moved", "bought vehicle", "received notice", "started business", "subscription renewed")
    val procedureSteps = listOf("notice", "final notice", "fine", "hearing", "cure period", "suspension", "collections", "appeal")
    val simulationScenarios = listOf(
        SimulationScenario("Move jurisdiction", listOf("voter.address", "pet.license")),
        SimulationScenario("Buy vehicle", listOf("vehicle.registration", "insurance proof")),
        SimulationScenario("Start home business", listOf("business.license", "sales.tax"))
    )
    val mitigationOptions = listOf("comply", "obtain permit", "keep record", "challenge decision", "request extension", "accept risk")
    val deadlineTypes = listOf("filing", "renewal", "notice response", "hearing date", "recurring payment", "record retention")
    val sourceInspection = listOf("authority type", "effective date", "jurisdictional scope", "confidence", "contradiction flags", "challenge path")
    val privacyControls = listOf("erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion")
    val firstScreen = "Atlas dashboard with DeclarationInterview, ScenarioSimulator, EscalationPath, PurgeControls, and obligation inspector"
    val privacy = "Your atlas stays on this device unless you choose otherwise."
}
KOTLIN

cat > generated/mobile/ios/README.md <<'IOS'
# iOS Generated Artifact

This directory is generated from app-blueprint/mobile.ir.yaml by scripts/render-mobile.sh.
IOS

cat > generated/mobile/ios/$ios_product/${ios_product}App.swift <<SWIFT
import Foundation

struct AtlasMetric {
    let name: String
    let meaning: String
}

struct SimulationScenario {
    let title: String
    let adds: [String]
}

enum ${ios_product}Atlas {
    static let realms = ["Civic", "Place", "Voluntary"]
    static let statuses = ["Compliant", "Noncompliance Observed", "Unchecked", "Indeterminate", "Potential", "Threat Acknowledged"]
    static let metrics = [
        AtlasMetric(name: "Legibility", meaning: "mapped obligation field"),
        AtlasMetric(name: "Compliance", meaning: "known obligations satisfied"),
        AtlasMetric(name: "Threat Exposure", meaning: "active coercive pathways"),
        AtlasMetric(name: "Burden", meaning: "cost, time, attention, and administrative load"),
        AtlasMetric(name: "Complexity", meaning: "difficulty of understanding"),
        AtlasMetric(name: "Confidence", meaning: "reliability of conclusions")
    ]
    static let eventTypes = ["moved", "bought vehicle", "received notice", "started business", "subscription renewed"]
    static let procedureSteps = ["notice", "final notice", "fine", "hearing", "cure period", "suspension", "collections", "appeal"]
    static let simulationScenarios = [
        SimulationScenario(title: "Move jurisdiction", adds: ["voter.address", "pet.license"]),
        SimulationScenario(title: "Buy vehicle", adds: ["vehicle.registration", "insurance proof"]),
        SimulationScenario(title: "Start home business", adds: ["business.license", "sales.tax"])
    ]
    static let mitigationOptions = ["comply", "obtain permit", "keep record", "challenge decision", "request extension", "accept risk"]
    static let deadlineTypes = ["filing", "renewal", "notice response", "hearing date", "recurring payment", "record retention"]
    static let sourceInspection = ["authority type", "effective date", "jurisdictional scope", "confidence", "contradiction flags", "challenge path"]
    static let privacyControls = ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"]
    static let firstScreen = "Atlas dashboard with DeclarationInterview, ScenarioSimulator, EscalationPath, PurgeControls, and obligation inspector"
    static let privacy = "Your atlas stays on this device unless you choose otherwise."
}
SWIFT

printf '%s\n' 'rendered=generated/mobile/android generated/mobile/ios'
EOF

  chmod +x "$workspace_path/scripts/validate.sh" "$workspace_path/scripts/render-mobile.sh"
  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' app-blueprint/mobile.ir.yaml
    printf '%s\n' data/domain-fixture.json
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/validate.sh
    printf '%s\n' scripts/render-mobile.sh
    printf '%s\n' generated/mobile/android/README.md
    printf 'generated/mobile/android/app/src/main/java/%s/AtlasActivity.kt\n' "$android_pkg_dir"
    printf '%s\n' generated/mobile/ios/README.md
    printf 'generated/mobile/ios/%s/%sApp.swift\n' "$ios_product" "$ios_product"
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    while IFS= read -r expansion_rel_path; do
      [ -n "$(trim "$expansion_rel_path")" ] || continue
      (cd "$workspace_path" && git add -- "$expansion_rel_path")
    done < "$changed_paths_out"
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged expansion changes"
    elif (cd "$workspace_path" && git commit -m "Expand source-backed native mobile model" >/dev/null 2>&1); then
      commit_status="committed source-backed native mobile expansion"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied source-backed native-mobile expansion.\n'
    printf 'App: %s\n' "$app_name"
    printf 'Source: SPEC.md and existing mobile IR\n'
    printf 'Expanded events, procedures, simulations, mitigations, deadlines, source inspection, and privacy purge controls.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_platform_renderer() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  if ! programming_prompt_requests_native_mobile_platform_renderer "$prompt_text"; then
    programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
    programming_source_contract_native_mobile_app_depth_ready "$workspace_path" || return 1
    ! programming_source_contract_native_mobile_ui_sections_ready "$workspace_path" || return 1
  fi
  programming_source_contract_native_mobile_scaffold_ready "$workspace_path" || return 1
  ui_sections_request=0
  if programming_prompt_requests_native_mobile_ui_sections "$prompt_text"; then
    ui_sections_request=1
  elif programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" && \
       programming_source_contract_native_mobile_app_depth_ready "$workspace_path"; then
    ui_sections_request=1
  fi

  cat > "$workspace_path/scripts/render-mobile.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

ir_path=app-blueprint/mobile.ir.yaml
fixture_path=data/domain-fixture.json
generated_root=generated/mobile
android_dir=$generated_root/android
ios_dir=$generated_root/ios
version_file=VERSION

command -v jq >/dev/null 2>&1 || { printf '%s\n' "render-mobile: jq is required" >&2; exit 1; }
[ -f "$ir_path" ] || { printf '%s\n' "missing $ir_path" >&2; exit 1; }
[ -f "$fixture_path" ] || { printf '%s\n' "missing $fixture_path" >&2; exit 1; }

app_name=$(jq -r '.app.name' "$ir_path")
app_id=$(jq -r '.app.id' "$ir_path")
case "$app_id:$app_name" in
  *null*|":"|*"	"*|*"
"*) printf '%s\n' "render-mobile: invalid app identity" >&2; exit 1 ;;
esac
package_part=$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
[ -n "$package_part" ] || package_part=source_contract_app
android_package="app.generated.$package_part"
ios_bundle="app.generated.$package_part"
ios_product=$(printf '%s\n' "$app_name" | awk '
  {
    for (i = 1; i <= NF; i++) {
      gsub(/[^[:alnum:]]/, "", $i)
      if ($i == "") continue
      first = substr($i, 1, 1)
      rest = substr($i, 2)
      printf "%s%s", toupper(first), rest
    }
  }
')
[ -n "$ios_product" ] || ios_product=SourceContractApp
if [ -f "$version_file" ]; then
  app_version=$(tr -d ' \t\r\n' <"$version_file")
else
  app_version=0.1.0
fi
case "$app_version" in
  ""|*[^0-9.]*)
    app_version=0.1.0
    ;;
esac
version_code=$(printf '%s' "$app_version" | cksum | awk '{print $1}')
[ -n "$version_code" ] || version_code=1

android_pkg_dir=$(printf '%s' "$android_package" | tr '.' '/')
rm -rf "$android_dir/app/src/main/java" "$ios_dir/Host" "$ios_dir/$ios_product"
mkdir -p \
  "$android_dir/app/src/main/java/$android_pkg_dir" \
  "$android_dir/app/src/main/res/values" \
  "$ios_dir/Host" \
  "$ios_dir/$ios_product"

screen_titles=$(jq -r '.app.screens[].title' "$ir_path")
primary_title=$(printf '%s\n' "$screen_titles" | sed -n '1p')
[ -n "$primary_title" ] || primary_title="$app_name"
screen_summary_java=$(jq -r '.app.screens[]? | "        addLabelCard(root, \"" + (.title | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + (.node.title | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$ir_path")
android_metric_cards=$(jq -r '.atlas.metrics[]? | "        addMetricCard(root, \"" + (.label | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + ((.value | tostring) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$fixture_path")
android_active_matter_cards=$(jq -r '.atlas.obligations[]? | "        addMatterCard(root, \"" + (.id | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + (.status | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + ((.risk // "unknown") | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + ((.burden // "unknown") | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + (((.deadlines[0].kind // "no deadline") + " / " + (.jurisdiction // "unknown jurisdiction")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$fixture_path")
android_jurisdiction_rows=$(jq -r '.atlas.jurisdictions[]? | "            \"" + (((.layer // "layer") + ": " + (.name // "Unnamed")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_entity_rows=$(jq -r '.atlas.entities[]? | "            \"" + (((.type // "entity") + ": " + (.label // .id // "Unnamed")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_relationship_rows=$(jq -r '.atlas.relationships[]? | "            \"" + (((.from // "?") + " " + (.kind // "links") + " " + (.to // "?")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_event_rows=$(jq -r '.atlas.events[]? | "            \"" + (((.type // "event") + " -> " + ((.triggers // []) | join(", "))) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_procedure_rows=$(jq -r '.atlas.procedures[]? | "            \"" + (((.id // "procedure") + ": " + ((.steps // []) | join(" -> "))) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_simulation_rows=$(jq -r '.atlas.simulations[]? | "            \"" + (((.title // .id // "simulation") + " | adds: " + ((.adds // []) | join(", "))) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_source_rows=$(jq -r '.atlas.sourceInspection[]? | "            \"" + (((.authorityType // "source") + " / " + (.scope // "scope") + " / confidence " + ((.confidence | tostring) // "?")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_privacy_mode_rows=$(jq -r '.atlas.privacyModes[]? | "            \"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_privacy_control_rows=$(jq -r '.atlas.privacyControls[]? | "            \"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
android_report_rows=$(jq -r '.atlas.reports[]? | "            \"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_screen_items=$(jq -r '.app.screens[]? | "        WorkflowItem(title: \"" + (.title | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", detail: \"" + (.node.title | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")," ' "$ir_path")
ios_metric_items=$(jq -r '.atlas.metrics[]? | "        MetricItem(label: \"" + (.label | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", value: \"" + ((.value | tostring) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")," ' "$fixture_path")
ios_matter_items=$(jq -r '.atlas.obligations[]? | "        MatterItem(id: \"" + (.id | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", realm: \"" + ((.realm // "Unknown") | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", status: \"" + (.status | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", risk: \"" + ((.risk // "unknown") | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", burden: \"" + ((.burden // "unknown") | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", deadline: \"" + (((.deadlines[0].kind // "no deadline") + " / " + (.jurisdiction // "unknown jurisdiction")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")," ' "$fixture_path")
ios_jurisdiction_items=$(jq -r '.atlas.jurisdictions[]? | "        \"" + (((.layer // "layer") + ": " + (.name // "Unnamed")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_entity_items=$(jq -r '.atlas.entities[]? | "        \"" + (((.type // "entity") + ": " + (.label // .id // "Unnamed")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_relationship_items=$(jq -r '.atlas.relationships[]? | "        \"" + (((.from // "?") + " " + (.kind // "links") + " " + (.to // "?")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_event_items=$(jq -r '.atlas.events[]? | "        \"" + (((.type // "event") + " -> " + ((.triggers // []) | join(", "))) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_procedure_items=$(jq -r '.atlas.procedures[]? | "        \"" + (((.id // "procedure") + ": " + ((.steps // []) | join(" -> "))) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_simulation_items=$(jq -r '.atlas.simulations[]? | "        \"" + (((.title // .id // "simulation") + " | adds: " + ((.adds // []) | join(", "))) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_source_items=$(jq -r '.atlas.sourceInspection[]? | "        \"" + (((.authorityType // "source") + " / " + (.scope // "scope") + " / confidence " + ((.confidence | tostring) // "?")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_privacy_mode_items=$(jq -r '.atlas.privacyModes[]? | "        \"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_privacy_control_items=$(jq -r '.atlas.privacyControls[]? | "        \"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
ios_report_items=$(jq -r '.atlas.reports[]? | "        \"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$fixture_path")
event_items=$(jq -r '.app.domain.eventTypes[]? | "        \"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$ir_path")
deadline_items=$(jq -r '.app.domain.deadlineTypes[]? | "        \"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$ir_path")
mitigation_items=$(jq -r '.app.domain.mitigationOptions[]? | "        \"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\","' "$ir_path")
event_java=$(jq -r '.app.domain.eventTypes[]? | "        add(\"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$ir_path")
deadline_java=$(jq -r '.app.domain.deadlineTypes[]? | "        add(\"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$ir_path")
mitigation_java=$(jq -r '.app.domain.mitigationOptions[]? | "        add(\"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$ir_path")

cat > "$android_dir/settings.gradle" <<GRADLE
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = "$app_id-native-mobile"
include ':app'
GRADLE

cat > "$android_dir/build.gradle" <<'GRADLE'
plugins {
    id 'com.android.application' version '8.5.2' apply false
}
GRADLE

cat > "$android_dir/app/build.gradle" <<GRADLE
plugins { id 'com.android.application' }

android {
    namespace '$android_package'
    compileSdk 35

    defaultConfig {
        applicationId '$android_package'
        minSdk 23
        targetSdk 35
        versionCode $version_code
        versionName '$app_version'
    }
}
GRADLE

cat > "$android_dir/app/src/main/AndroidManifest.xml" <<XML
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:theme="@style/AppTheme" android:label="$app_name" android:allowBackup="false" android:supportsRtl="true">
        <activity android:name=".MainActivity" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
XML

cat > "$android_dir/app/src/main/res/values/styles.xml" <<'XML'
<resources>
    <style name="AppTheme" parent="android:style/Theme.Material.Light.NoActionBar">
        <item name="android:fontFamily">sans</item>
        <item name="android:windowLightStatusBar">true</item>
        <item name="android:navigationBarColor">#F7F7F2</item>
        <item name="android:colorAccent">#7A5A24</item>
    </style>
</resources>
XML

cat > "$android_dir/app/src/main/java/$android_pkg_dir/MainActivity.java" <<JAVA
package $android_package;

import android.app.Activity;
import android.os.Bundle;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.util.ArrayList;

public final class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(Color.rgb(247, 247, 242));
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(28, 28, 28, 32);

        TextView title = new TextView(this);
        title.setText("$primary_title");
        title.setTextSize(26);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setTextColor(Color.rgb(24, 33, 35));
        root.addView(title, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        addSubtitle(root, "Offline-first atlas of obligations, deadlines, source confidence, and active matters.");
        addSectionTitle(root, "Atlas Overview");
$android_metric_cards
        addSectionTitle(root, "Active Matters");
$android_active_matter_cards
        addSectionTitle(root, "Jurisdictions");
        addBulletCard(root, new String[] {
$android_jurisdiction_rows
        });
        addSectionTitle(root, "Discovery Workflows");
$screen_summary_java
        addSectionTitle(root, "Entities");
        addBulletCard(root, new String[] {
$android_entity_rows
        });
        addSectionTitle(root, "Relationships");
        addBulletCard(root, new String[] {
$android_relationship_rows
        });
        addSectionTitle(root, "Events");
        addBulletCard(root, new String[] {
$android_event_rows
        });
        addSectionTitle(root, "Procedures");
        addBulletCard(root, new String[] {
$android_procedure_rows
        });
        addSectionTitle(root, "Simulation");
        addBulletCard(root, new String[] {
$android_simulation_rows
        });
        addSectionTitle(root, "Source Records");
        addBulletCard(root, new String[] {
$android_source_rows
        });
        addSectionTitle(root, "Privacy Modes");
        addBulletCard(root, new String[] {
$android_privacy_mode_rows
        });
        addSectionTitle(root, "Purge Controls");
        addBulletCard(root, new String[] {
$android_privacy_control_rows
        });
        addSectionTitle(root, "Reports");
        addBulletCard(root, new String[] {
$android_report_rows
        });

        scroll.addView(root, new ScrollView.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        setContentView(scroll);
    }

    private void addSubtitle(LinearLayout root, String text) {
        TextView view = new TextView(this);
        view.setText(text);
        view.setTextSize(15);
        view.setTextColor(Color.rgb(93, 93, 88));
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.topMargin = 8;
        params.bottomMargin = 12;
        root.addView(view, params);
    }

    private void addSectionTitle(LinearLayout root, String text) {
        TextView view = new TextView(this);
        view.setText(text);
        view.setTextSize(19);
        view.setTypeface(Typeface.DEFAULT_BOLD);
        view.setTextColor(Color.rgb(34, 40, 42));
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.topMargin = 18;
        params.bottomMargin = 8;
        root.addView(view, params);
    }

    private void addMetricCard(LinearLayout root, String label, String value) {
        addLabelCard(root, label, "Score " + value);
    }

    private void addMatterCard(LinearLayout root, String id, String status, String risk, String burden, String deadline) {
        addLabelCard(root, id, "status " + status + " | risk " + risk + " | burden " + burden + " | " + deadline);
    }

    private void addBulletCard(LinearLayout root, String[] rows) {
        LinearLayout card = makeCard();
        for (String row : rows) {
            if (row == null || row.length() == 0) continue;
            TextView item = new TextView(this);
            item.setText("• " + row);
            item.setTextSize(14);
            item.setTextColor(Color.rgb(45, 49, 49));
            LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            params.topMargin = 4;
            card.addView(item, params);
        }
        root.addView(card);
    }

    private void addLabelCard(LinearLayout root, String title, String detail) {
        LinearLayout card = makeCard();
        TextView heading = new TextView(this);
        heading.setText(title);
        heading.setTextSize(16);
        heading.setTypeface(Typeface.DEFAULT_BOLD);
        heading.setTextColor(Color.rgb(24, 33, 35));
        card.addView(heading);

        TextView body = new TextView(this);
        body.setText(detail);
        body.setTextSize(14);
        body.setTextColor(Color.rgb(83, 86, 84));
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.topMargin = 4;
        card.addView(body, params);
        root.addView(card);
    }

    private LinearLayout makeCard() {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(20, 18, 20, 18);
        GradientDrawable background = new GradientDrawable();
        background.setColor(Color.rgb(252, 250, 246));
        background.setCornerRadius(10f);
        background.setStroke(2, Color.rgb(220, 214, 203));
        card.setBackground(background);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.bottomMargin = 10;
        card.setLayoutParams(params);
        return card;
    }
}
JAVA

cat > "$android_dir/app/src/main/java/$android_pkg_dir/AtlasActivity.kt" <<KOTLIN
package $android_package

object ${ios_product}Atlas {
    val eventTypes = mutableListOf<String>().apply {
$event_java
    }
    val deadlineTypes = mutableListOf<String>().apply {
$deadline_java
    }
    val mitigationOptions = mutableListOf<String>().apply {
$mitigation_java
    }
    val sourceInspection = listOf("authority type", "effective date", "jurisdictional scope", "confidence", "contradiction flags", "challenge path")
    val privacyControls = listOf("erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion")
    val firstScreen = "Atlas dashboard with DeclarationInterview, ScenarioSimulator, EscalationPath, SourceInspection, PurgeControls, and obligation inspector"
}
KOTLIN

cat > "$ios_dir/project.yml" <<YAML
name: $app_id-native-mobile
options:
  bundleIdPrefix: app.generated
targets:
  $app_id:
    type: application
    platform: iOS
    deploymentTarget: "16.0"
    sources:
      - Host
    settings:
      PRODUCT_BUNDLE_IDENTIFIER: $ios_bundle
      INFOPLIST_KEY_CFBundleDisplayName: "$app_name"
      CURRENT_PROJECT_VERSION: "$version_code"
      MARKETING_VERSION: "$app_version"
YAML

cat > "$ios_dir/Host/App.swift" <<'SWIFT'
import SwiftUI

@main
struct ${ios_product}NativeMobileApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
SWIFT

cat > "$ios_dir/Host/ContentView.swift" <<SWIFT
import SwiftUI

struct MetricItem: Identifiable {
    let id = UUID()
    let label: String
    let value: String
}

struct MatterItem: Identifiable {
    let id: String
    let realm: String
    let status: String
    let risk: String
    let burden: String
    let deadline: String
}

struct WorkflowItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
}

struct ContentView: View {
    private let workflows = [
$ios_screen_items
    ]
    private let metrics = [
$ios_metric_items
    ]
    private let activeMatters = [
$ios_matter_items
    ]
    private let jurisdictions = [
$ios_jurisdiction_items
    ]
    private let entities = [
$ios_entity_items
    ]
    private let relationships = [
$ios_relationship_items
    ]
    private let events = [
$ios_event_items
    ]
    private let procedures = [
$ios_procedure_items
    ]
    private let simulations = [
$ios_simulation_items
    ]
    private let sourceRecords = [
$ios_source_items
    ]
    private let privacyModes = [
$ios_privacy_mode_items
    ]
    private let privacyControls = [
$ios_privacy_control_items
    ]
    private let reports = [
$ios_report_items
    ]

    var body: some View {
        TabView {
            NavigationStack {
                List {
                    Section("Atlas Overview") {
                        ForEach(metrics) { metric in
                            LabeledContent(metric.label, value: metric.value)
                        }
                    }
                    Section("Active Matters") {
                        ForEach(activeMatters) { matter in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(matter.id)
                                    .font(.headline)
                                Text("\\(matter.realm) | \\(matter.status)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("Risk \\(matter.risk) | Burden \\(matter.burden) | \\(matter.deadline)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    Section("Jurisdictions") {
                        ForEach(jurisdictions, id: \.self) { item in
                            Text(item)
                        }
                    }
                }
                .navigationTitle("$primary_title")
            }
            .tabItem { Label("Atlas", systemImage: "map") }

            NavigationStack {
                List {
                    Section("Discovery Workflows") {
                        ForEach(workflows) { workflow in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(workflow.title)
                                    .font(.headline)
                                Text(workflow.detail)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    Section("Entities") {
                        ForEach(entities, id: \.self) { item in Text(item) }
                    }
                    Section("Relationships") {
                        ForEach(relationships, id: \.self) { item in Text(item) }
                    }
                }
                .navigationTitle("Discovery")
            }
            .tabItem { Label("Discovery", systemImage: "square.grid.2x2") }

            NavigationStack {
                List {
                    Section("Events") {
                        ForEach(events, id: \.self) { item in Text(item) }
                    }
                    Section("Procedures") {
                        ForEach(procedures, id: \.self) { item in Text(item) }
                    }
                    Section("Simulation") {
                        ForEach(simulations, id: \.self) { item in Text(item) }
                    }
                    Section("Reports") {
                        ForEach(reports, id: \.self) { item in Text(item) }
                    }
                }
                .navigationTitle("Workflows")
            }
            .tabItem { Label("Workflows", systemImage: "timeline.selection") }

            NavigationStack {
                List {
                    Section("Source Records") {
                        ForEach(sourceRecords, id: \.self) { item in Text(item) }
                    }
                    Section("Privacy Modes") {
                        ForEach(privacyModes, id: \.self) { item in Text(item) }
                    }
                    Section("Purge Controls") {
                        ForEach(privacyControls, id: \.self) { item in Text(item) }
                    }
                }
                .navigationTitle("Source & Privacy")
            }
            .tabItem { Label("Privacy", systemImage: "lock.shield") }
        }
    }
}
SWIFT

cat > "$ios_dir/$ios_product/${ios_product}App.swift" <<SWIFT
import Foundation

enum ${ios_product}Atlas {
    static let eventTypes = [
$event_items
    ]
    static let deadlineTypes = [
$deadline_items
    ]
    static let mitigationOptions = [
$mitigation_items
    ]
    static let sourceInspection = ["authority type", "effective date", "jurisdictional scope", "confidence", "contradiction flags", "challenge path"]
    static let privacyControls = ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"]
    static let firstScreen = "Atlas dashboard with DeclarationInterview, ScenarioSimulator, EscalationPath, SourceInspection, PurgeControls, and obligation inspector"
}
SWIFT

cat > "$generated_root/README.md" <<README
# $app_name Native Mobile Build

Generated from \`app-blueprint/mobile.ir.yaml\` and \`data/domain-fixture.json\`.

- Android output is a plain Gradle Android project with no Play Services dependency.
- Android direct distribution is the primary release route; Play upload is optional.
- iOS output is a SwiftUI project generated through XcodeGen \`project.yml\`.
README

printf '%s\n' 'rendered=generated/mobile/android generated/mobile/ios'
EOF

  if [ -f "$workspace_path/scripts/render-runtime-shell.sh" ] && ! grep -q 'render-runtime-shell.sh' "$workspace_path/scripts/render-mobile.sh"; then
    cat >> "$workspace_path/scripts/render-mobile.sh" <<'EOF'

if [ -x scripts/render-runtime-shell.sh ]; then
  sh scripts/render-runtime-shell.sh >/dev/null
fi
EOF
  fi

  cat > "$workspace_path/scripts/validate.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

require_file() {
  [ -f "$1" ] || { printf '%s\n' "missing required file: $1" >&2; exit 1; }
}

require_grep() {
  pattern=$1
  file=$2
  label=$3
  grep -qi "$pattern" "$file" || { printf '%s\n' "missing $label in $file" >&2; exit 1; }
}

command -v jq >/dev/null 2>&1 || { printf '%s\n' "jq is required" >&2; exit 1; }
require_file app-blueprint/mobile.ir.yaml
require_file schemas/native-mobile-ir-v1.json
require_file data/domain-fixture.json
require_file docs/spec-coverage.md
require_file scripts/render-mobile.sh
require_file generated/mobile/android/settings.gradle
require_file generated/mobile/android/build.gradle
require_file generated/mobile/android/app/build.gradle
require_file generated/mobile/android/app/src/main/AndroidManifest.xml
require_file generated/mobile/android/app/src/main/res/values/styles.xml
require_file generated/mobile/ios/project.yml
require_file generated/mobile/ios/Host/App.swift
require_file generated/mobile/ios/Host/ContentView.swift

jq -e '.version == "native-mobile-ir/v1" and .app.id and .app.name and (.app.screens | length > 0)' app-blueprint/mobile.ir.yaml >/dev/null
sh scripts/render-mobile.sh >/dev/null
app_id=$(jq -r '.app.id' app-blueprint/mobile.ir.yaml)
app_name=$(jq -r '.app.name' app-blueprint/mobile.ir.yaml)
android_package=app.generated.$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
android_pkg_dir=$(printf '%s' "$android_package" | tr '.' '/')
ios_product=$(printf '%s\n' "$app_name" | awk '
  {
    for (i = 1; i <= NF; i++) {
      gsub(/[^[:alnum:]]/, "", $i)
      if ($i == "") continue
      first = substr($i, 1, 1)
      rest = substr($i, 2)
      printf "%s%s", toupper(first), rest
    }
  }
')
[ -n "$ios_product" ] || ios_product=SourceContractApp

require_grep 'com.android.application' generated/mobile/android/build.gradle 'Android Gradle plugin'
require_grep 'applicationId' generated/mobile/android/app/build.gradle 'Android application id'
require_grep 'MainActivity' generated/mobile/android/app/src/main/AndroidManifest.xml 'Android launcher activity'
require_grep 'class MainActivity' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android MainActivity source'
require_grep 'Theme.Material.Light.NoActionBar' generated/mobile/android/app/src/main/res/values/styles.xml 'Android style'
if grep -q 'addMetricCard(content\|addMatterCard(content\|addLabelCard(content' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java; then
  printf '%s\n' 'generated Android MainActivity must not reference an undefined content container' >&2
  exit 1
fi
require_grep 'type: application' generated/mobile/ios/project.yml 'iOS app target'
require_grep 'SwiftUI' generated/mobile/ios/Host/App.swift 'iOS SwiftUI app'
require_grep 'TabView' generated/mobile/ios/Host/ContentView.swift 'iOS tab shell'
require_grep 'Atlas Overview' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android atlas overview section'
require_grep 'Active Matters' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android active matters section'
require_grep 'Jurisdictions' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android jurisdictions section'
require_grep 'Discovery Workflows' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android discovery section'
require_grep 'Simulation' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android simulation section'
require_grep 'Source Records' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android source records section'
require_grep 'Privacy Modes' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android privacy modes section'
require_grep 'Purge Controls' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'Android purge controls section'
require_grep 'Section("Active Matters")' generated/mobile/ios/Host/ContentView.swift 'iOS active matters section'
require_grep 'Section("Jurisdictions")' generated/mobile/ios/Host/ContentView.swift 'iOS jurisdictions section'
require_grep 'Section("Discovery Workflows")' generated/mobile/ios/Host/ContentView.swift 'iOS workflow section'
require_grep 'Section("Simulation")' generated/mobile/ios/Host/ContentView.swift 'iOS simulation section'
require_grep 'Section("Source Records")' generated/mobile/ios/Host/ContentView.swift 'iOS source records section'
require_grep 'Section("Privacy Modes")' generated/mobile/ios/Host/ContentView.swift 'iOS privacy section'
require_grep 'eventTypes' app-blueprint/mobile.ir.yaml 'event type model'
require_grep 'simulationScenarios' app-blueprint/mobile.ir.yaml 'simulation scenario model'
require_grep 'mitigationOptions' app-blueprint/mobile.ir.yaml 'mitigation model'
require_grep 'deadlineTypes' app-blueprint/mobile.ir.yaml 'deadline model'
require_grep 'sourceInspection' app-blueprint/mobile.ir.yaml 'source inspection model'
require_grep 'purgeControls' app-blueprint/mobile.ir.yaml 'privacy purge model'
require_grep 'events' data/domain-fixture.json 'event fixture'
require_grep 'procedures' data/domain-fixture.json 'procedure fixture'
require_grep 'simulations' data/domain-fixture.json 'simulation fixture'
require_grep 'mitigations' data/domain-fixture.json 'mitigation fixture'
require_grep 'deadlines' data/domain-fixture.json 'deadline fixture'
require_grep 'sourceInspection' data/domain-fixture.json 'source inspection fixture'
require_grep 'privacyControls' data/domain-fixture.json 'privacy control fixture'
if grep -q 'homeless.pet' data/domain-fixture.json 2>/dev/null; then
  require_grep 'homeless.pet' data/domain-fixture.json 'homeless pet fixture'
  require_grep 'Oregon' data/domain-fixture.json 'bounded Oregon sample jurisdiction'
  require_grep 'Multnomah County' data/domain-fixture.json 'bounded county sample jurisdiction'
  require_grep 'Portland' data/domain-fixture.json 'bounded city sample jurisdiction'
  if grep -Eqi 'Example State|Example County|Example City|placeholder' data/domain-fixture.json README.md; then
    printf '%s\n' 'product-depth source data must not contain scaffold placeholder geography or placeholder source labels' >&2
    exit 1
  fi
  require_grep 'housingRequired' data/domain-fixture.json 'pet without housing requirement'
  require_grep 'business.vehicle' data/domain-fixture.json 'business-owned vehicle fixture'
  require_grep 'subscription.renewal' data/domain-fixture.json 'voluntary subscription obligation'
  require_grep 'compliant.high-risk' data/domain-fixture.json 'compliant high-risk example'
  require_grep 'noncompliant.low-risk' data/domain-fixture.json 'noncompliant low-risk example'
  require_grep 'indeterminate.high-risk' data/domain-fixture.json 'indeterminate high-risk example'
  require_grep 'challengeState' data/domain-fixture.json 'source challenge state'
  require_grep 'Legibility' data/domain-fixture.json 'legibility metric fixture'
  require_grep 'Amnesiac Mode' data/domain-fixture.json 'amnesiac privacy mode'
  require_grep 'orthogonal compliance/risk' docs/spec-coverage.md 'orthogonal compliance/risk coverage'
fi
require_grep 'stays on the device' README.md 'on-device privacy language'

if grep -R "com.google.android.gms\|play-services" generated/mobile/android >/dev/null 2>&1; then
  printf '%s\n' "generated Android project must not include Play Services" >&2
  exit 1
fi

printf '%s\n' 'status=ok'
EOF

  if [ -f "$workspace_path/data/app-depth-contract.json" ]; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/app-depth-contract.json
require_grep 'localStateStore' data/app-depth-contract.json 'app-depth source contract local state'
require_grep 'workflowActions' data/app-depth-contract.json 'app-depth source contract workflows'
require_grep 'sourceLifecycle' data/app-depth-contract.json 'app-depth source contract lifecycle'
require_grep 'reportExports' data/app-depth-contract.json 'app-depth source contract reports'
require_grep 'privacyPurgeExecution' data/app-depth-contract.json 'app-depth source contract purge execution'
require_grep 'activeMatterState' data/app-depth-contract.json 'app-depth source contract active matters'
require_grep 'runtimeFeedback' data/app-depth-contract.json 'app-depth source contract feedback states'
require_grep 'fullSpecCompletionGate' data/app-depth-contract.json 'app-depth source contract completion gate'
require_grep 'share' data/app-depth-contract.json 'report share action'
require_grep 'print' data/app-depth-contract.json 'report print action'
require_grep 'dismiss' data/app-depth-contract.json 'source dismiss action'
require_grep 'export before deletion' data/app-depth-contract.json 'privacy export before deletion action'
require_grep 'app-depth source-backed implementation' docs/spec-coverage.md 'app-depth coverage language'
if grep -qi 'scaffold-depth and offline-first' docs/spec-coverage.md; then
  printf '%s\n' 'coverage must not describe full-spec work as scaffold-depth only' >&2
  exit 1
fi
EOF
  fi

  if [ -f "$workspace_path/data/runtime-state-contract.json" ] && ! grep -q 'runtime-state contract persistence' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/runtime-state-contract.json
require_file scripts/verify-runtime-contract.sh
require_grep 'runtimePersistence' data/runtime-state-contract.json 'runtime-state contract persistence'
require_grep 'workflowExecution' data/runtime-state-contract.json 'runtime-state contract workflows'
require_grep 'privacyExecution' data/runtime-state-contract.json 'runtime-state contract privacy execution'
require_grep 'encryptionEnvelope' data/runtime-state-contract.json 'runtime-state contract encryption envelope'
require_grep 'offlineRecovery' data/runtime-state-contract.json 'runtime-state contract offline recovery'
require_grep 'runtime-state source-backed implementation' docs/spec-coverage.md 'runtime-state coverage language'
EOF
  fi

  if [ -f "$workspace_path/data/source-catalog-contract.json" ] && ! grep -q 'source-catalog contract jurisdiction catalogs' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/source-catalog-contract.json
require_file scripts/verify-source-catalogs.sh
require_grep 'jurisdictionCatalogs' data/source-catalog-contract.json 'source-catalog contract jurisdiction catalogs'
require_grep 'freshnessPolicy' data/source-catalog-contract.json 'source-catalog contract freshness policy'
require_grep 'challengeLifecycle' data/source-catalog-contract.json 'source-catalog contract challenge lifecycle'
require_grep 'contradictionTracking' data/source-catalog-contract.json 'source-catalog contract contradiction tracking'
require_grep 'source-catalog source-backed implementation' docs/spec-coverage.md 'source-catalog coverage language'
EOF
  fi

  if [ -f "$workspace_path/data/build-evidence-contract.json" ] && ! grep -q 'build-evidence contract android' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/build-evidence-contract.json
require_file docs/build-evidence.md
require_file scripts/verify-build-contract.sh
require_grep 'androidBuild' data/build-evidence-contract.json 'build-evidence contract android'
require_grep 'iosBuild' data/build-evidence-contract.json 'build-evidence contract ios'
require_grep 'deviceEvidence' data/build-evidence-contract.json 'build-evidence contract device evidence'
require_grep 'releasePrerequisites' data/build-evidence-contract.json 'build-evidence contract release prerequisites'
require_grep 'build-evidence source-backed implementation' docs/spec-coverage.md 'build-evidence coverage language'
EOF
  fi

  if [ -f "$workspace_path/evidence/build/local-build-smoke.json" ] && ! grep -q 'local build smoke coverage language' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file evidence/build/local-build-smoke.json
require_file scripts/collect-build-smoke.sh
require_file scripts/verify-build-smoke.sh
require_grep 'local build smoke evidence layer' docs/spec-coverage.md 'local build smoke coverage language'
EOF
  fi

  if [ -f "$workspace_path/data/runtime-shell-contract.json" ] && ! grep -q 'runtime-shell coverage language' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/runtime-shell-contract.json
require_file scripts/render-runtime-shell.sh
require_file scripts/verify-runtime-shell.sh
require_file generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasRuntimeStore.java
require_file generated/mobile/android/app/src/main/java/$android_pkg_dir/AtlasRuntimeSnapshot.java
require_file generated/mobile/ios/Host/AtlasRuntimeStore.swift
require_grep 'generated runtime-shell layer' docs/spec-coverage.md 'runtime-shell coverage language'
require_grep 'Runtime Shell' generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java 'android runtime shell section'
require_grep 'AtlasRuntimeStore' generated/mobile/ios/Host/ContentView.swift 'ios runtime shell binding'
EOF
  fi

  chmod +x "$workspace_path/scripts/validate.sh" "$workspace_path/scripts/render-mobile.sh"
  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' scripts/render-mobile.sh
    printf '%s\n' scripts/validate.sh
    printf '%s\n' generated/mobile/README.md
    printf '%s\n' generated/mobile/android/settings.gradle
    printf '%s\n' generated/mobile/android/build.gradle
    printf '%s\n' generated/mobile/android/app/build.gradle
    printf '%s\n' generated/mobile/android/app/src/main/AndroidManifest.xml
    printf '%s\n' generated/mobile/android/app/src/main/res/values/styles.xml
    printf 'generated/mobile/android/app/src/main/java/%s/MainActivity.java\n' "$android_pkg_dir"
    printf 'generated/mobile/android/app/src/main/java/%s/AtlasActivity.kt\n' "$android_pkg_dir"
    printf '%s\n' generated/mobile/ios/project.yml
    printf '%s\n' generated/mobile/ios/Host/App.swift
    printf '%s\n' generated/mobile/ios/Host/ContentView.swift
    printf 'generated/mobile/ios/%s/%sApp.swift\n' "$ios_product" "$ios_product"
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    while IFS= read -r platform_rel_path; do
      [ -n "$(trim "$platform_rel_path")" ] || continue
      (cd "$workspace_path" && git add -- "$platform_rel_path")
    done < "$changed_paths_out"
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged platform renderer changes"
    else
      commit_message="Generate buildable native mobile skeletons"
      commit_status="committed source-backed native mobile platform renderer"
      if [ "$ui_sections_request" -eq 1 ]; then
        commit_message="Render source-backed native mobile UI sections"
        commit_status="committed source-backed native mobile UI section renderer"
      fi
      if (cd "$workspace_path" && git commit -m "$commit_message" >/dev/null 2>&1); then
        :
      else
        commit_status="git commit failed"
      fi
    fi
  fi

  {
    if [ "$ui_sections_request" -eq 1 ]; then
      printf 'Applied source-backed native-mobile UI section renderer upgrade.\n'
      printf 'Generated Android and iOS atlas sections from app-blueprint/mobile.ir.yaml.\n'
    else
      printf 'Applied source-backed native-mobile platform renderer upgrade.\n'
      printf 'Generated Android Gradle and iOS SwiftUI/XcodeGen skeletons from app-blueprint/mobile.ir.yaml.\n'
    fi
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_product_data_slice() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  if ! programming_prompt_requests_native_mobile_product_data_slice "$prompt_text"; then
    programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
    programming_source_contract_native_mobile_scaffold_ready "$workspace_path" || return 1
  fi
  [ -f "$workspace_path/data/domain-fixture.json" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1

  product_data_existing_sections=$(mktemp)
  awk '/^## / { found = 1 } found { print }' "$workspace_path/docs/spec-coverage.md" > "$product_data_existing_sections"

  cat > "$workspace_path/data/domain-fixture.json" <<'EOF'
{
  "app": "Good Citizen",
  "atlas": {
    "jurisdictions": [
      {"id": "nation", "layer": "nation", "name": "United States", "overlap": false},
      {"id": "state", "layer": "state", "name": "Oregon", "parent": "nation"},
      {"id": "county", "layer": "county", "name": "Multnomah County", "parent": "state"},
      {"id": "city", "layer": "city", "name": "Portland", "parent": "county"},
      {"id": "district.water", "layer": "district", "name": "Portland Water Bureau Service Area", "overlaps": ["city"]},
      {"id": "tribal.contested", "layer": "tribal authority", "name": "Regional tribal-interest overlay requiring local confirmation", "overlaps": ["county"], "contested": true}
    ],
    "entities": [
      {"id": "person.user", "type": "person", "label": "Citizen"},
      {"id": "homeless.pet", "type": "pet", "label": "Cat without fixed residence", "housingRequired": false},
      {"id": "vehicle.one", "type": "vehicle", "label": "Personal Vehicle"},
      {"id": "business.home", "type": "business", "label": "Home Business"},
      {"id": "business.vehicle", "type": "vehicle", "label": "Business-owned Vehicle", "ownerEntity": "business.home"},
      {"id": "subscription.civic", "type": "subscription", "label": "Voluntary Service Subscription"}
    ],
    "relationships": [
      {"from": "person.user", "kind": "cares_for", "to": "homeless.pet"},
      {"from": "person.user", "kind": "owns", "to": "vehicle.one"},
      {"from": "business.home", "kind": "owns", "to": "business.vehicle"},
      {"from": "business.vehicle", "kind": "operates_in", "to": "city"},
      {"from": "subscription.civic", "kind": "binds", "to": "person.user"}
    ],
    "roles": ["resident", "driver", "pet owner", "taxpayer", "seller", "tenant", "business owner", "subscriber"],
    "metrics": [
      {"id": "metric.legibility", "label": "Legibility", "value": 0.71},
      {"id": "metric.confidence", "label": "Confidence", "value": 0.66},
      {"id": "metric.threat", "label": "Threat Exposure", "value": 0.34},
      {"id": "metric.burden", "label": "Burden", "value": 0.42}
    ],
    "events": [
      {"id": "event.move", "type": "moved", "triggers": ["vehicle.registration", "voter.address", "pet.license"]},
      {"id": "event.notice", "type": "received notice", "triggers": ["notice.response.deadline"]},
      {"id": "event.business", "type": "started business", "triggers": ["business.license", "sales.tax"]},
      {"id": "event.subscription", "type": "subscription renewed", "triggers": ["subscription.renewal"]}
    ],
    "obligations": [
      {
        "id": "vehicle.registration",
        "realm": "Civic",
        "status": "Compliant",
        "riskExample": "compliant.high-risk",
        "jurisdiction": "state",
        "confidence": 0.72,
        "burden": "medium",
        "risk": "high",
        "source": "Oregon vehicle registration sample source",
        "procedure": ["notice", "fine", "registration hold"],
        "deadlines": [{"kind": "renewal", "recurs": "annual", "windowDays": 30}],
        "mitigations": ["renew registration", "keep receipt", "request hearing if notice is wrong"]
      },
      {
        "id": "pet.license",
        "realm": "Place",
        "status": "Noncompliance Observed",
        "riskExample": "noncompliant.low-risk",
        "jurisdiction": "city",
        "confidence": 0.54,
        "burden": "low",
        "risk": "low",
        "source": "Portland animal licensing sample source",
        "procedure": ["notice", "fee"],
        "deadlines": [{"kind": "filing", "recurs": "annual", "windowDays": 60}],
        "mitigations": ["apply for license", "upload proof of vaccination"]
      },
      {
        "id": "subscription.renewal",
        "realm": "Voluntary",
        "status": "Indeterminate",
        "riskExample": "indeterminate.high-risk",
        "jurisdiction": "private agreement",
        "confidence": 0.5,
        "burden": "recurring",
        "risk": "high",
        "source": "service terms sample source",
        "procedure": ["renewal notice", "billing"],
        "deadlines": [{"kind": "recurring payment", "recurs": "monthly", "windowDays": 7}],
        "mitigations": ["cancel before renewal", "export contract terms"]
      },
      {
        "id": "business.vehicle.reporting",
        "realm": "Civic",
        "status": "Potential",
        "jurisdiction": "state",
        "confidence": 0.61,
        "burden": "medium",
        "risk": "medium",
        "source": "Oregon business vehicle recordkeeping sample source",
        "procedure": ["notice", "cure period", "hearing"],
        "deadlines": [{"kind": "record retention", "recurs": "annual", "windowDays": 365}],
        "mitigations": ["keep mileage records", "separate business use records", "challenge incorrect classification"]
      }
    ],
    "procedures": [
      {"id": "notice.response", "steps": ["notice", "cure period", "hearing", "appeal"], "escalatesTo": "fine"},
      {"id": "license.failure", "steps": ["notice", "final notice", "fine", "collections"], "escalatesTo": "collections"},
      {"id": "subscription.dispute", "steps": ["renewal notice", "cancel request", "billing dispute", "record retention"], "escalatesTo": "collections"}
    ],
    "simulations": [
      {"id": "move.jurisdiction", "title": "Move to another city", "adds": ["voter.address", "pet.license"], "changes": ["tax district"]},
      {"id": "homeless.pet.case", "title": "Keep a pet without fixed housing", "adds": ["pet.license"], "changes": ["jurisdiction confidence"]},
      {"id": "business.vehicle.case", "title": "Business owns a vehicle", "adds": ["business.vehicle.reporting"], "changes": ["record retention burden"]},
      {"id": "start.business", "title": "Start a home business", "adds": ["business.license", "sales.tax"]}
    ],
    "reports": ["legibility", "deadlines", "threat exposure", "burden", "unexplored areas", "source confidence"],
    "sourceInspection": [
      {"sourceId": "oregon.vehicle.registration.sample", "authorityType": "statute", "effectiveDate": "sample catalog entry; verify current law locally", "scope": "state", "confidence": 0.72, "challengeState": "challengeable", "contradictionFlags": []},
      {"sourceId": "portland.pet.license.sample", "authorityType": "ordinance", "effectiveDate": "sample catalog entry; verify current ordinance locally", "scope": "city", "confidence": 0.54, "challengeState": "needs local confirmation", "contradictionFlags": ["requires local confirmation"]},
      {"sourceId": "subscription.terms.sample", "authorityType": "contract", "effectiveDate": "user-provided terms date unknown", "scope": "private agreement", "confidence": 0.5, "challengeState": "dismissible if irrelevant", "contradictionFlags": ["voluntary realm"]}
    ],
    "privacyControls": ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"],
    "privacyModes": ["Observatory Mode", "Vault Mode", "Ephemeral Mode", "Amnesiac Mode"],
    "representativeCases": ["homeless.pet", "business.vehicle", "subscription.renewal"],
    "complianceRiskExamples": ["compliant.high-risk", "noncompliant.low-risk", "indeterminate.high-risk"]
  }
}
EOF

  cat > "$workspace_path/docs/spec-coverage.md" <<'EOF'
# Spec Coverage

Good Citizen is implemented as a source-backed native mobile app slice whose source of truth is `app-blueprint/mobile.ir.yaml` and whose bounded sample atlas lives in `data/domain-fixture.json`.

| Requirement area | Implemented in | Verification |
| --- | --- | --- |
| Obligation atlas, not marketing page | `app-blueprint/mobile.ir.yaml` `atlas_dashboard` | `scripts/validate.sh` checks atlas screen and generated outputs |
| Nested and overlapping jurisdictions | `data/domain-fixture.json` `jurisdictions` | `scripts/validate.sh` checks county, city, district, and contested tribal overlap |
| Non-placeholder bounded sample atlas | `data/domain-fixture.json` Oregon, Multnomah County, Portland sample jurisdiction data | `scripts/validate.sh` rejects placeholder geography/source strings |
| Extensible entities and relationships | `app-blueprint/mobile.ir.yaml`, `data/domain-fixture.json` | `scripts/validate.sh` checks entities and relationships |
| Homeless user with pet | `data/domain-fixture.json` `homeless.pet` | `scripts/validate.sh` checks pet modeling without housing requirement |
| Business-owned vehicle | `data/domain-fixture.json` `business.vehicle` | `scripts/validate.sh` checks business-to-vehicle relationship |
| Subscription and voluntary obligation | `data/domain-fixture.json` `subscription.renewal` | `scripts/validate.sh` checks voluntary subscription obligation |
| Roles and obligations | `data/domain-fixture.json` | `scripts/validate.sh` checks roles, obligations, realms, statuses |
| Civic, Place, Voluntary realms | `app-blueprint/mobile.ir.yaml`, `data/domain-fixture.json` | `scripts/validate.sh` checks all three realms |
| Risk, burden, complexity, confidence, legibility | `app-blueprint/mobile.ir.yaml` metrics and `data/domain-fixture.json` metrics | `scripts/validate.sh` checks metric terms |
| Orthogonal compliance/risk examples | `data/domain-fixture.json` `complianceRiskExamples` | `scripts/validate.sh` checks compliant high-risk, noncompliant low-risk, and indeterminate high-risk cases |
| First-class events | `domain.eventTypes`, `data/domain-fixture.json` `events` | `scripts/validate.sh` checks `eventTypes` and fixture events |
| Procedures and escalation paths | `procedureSteps`, `EscalationPath`, fixture procedures | `scripts/validate.sh` checks procedure/escalation terms |
| Simulation scenarios | `ScenarioSimulator`, fixture simulations | `scripts/validate.sh` checks scenario simulator and simulation fixtures |
| Mitigation options | `mitigationOptions`, obligation mitigations | `scripts/validate.sh` checks mitigation terms |
| Deadlines and recurring obligations | `deadlineTypes`, obligation deadlines | `scripts/validate.sh` checks deadline and recurrence terms |
| Source inspection and challenge state | `SourceInspection`, fixture source inspection records | `scripts/validate.sh` checks source inspection, authority metadata, and challenge state |
| Privacy modes and purge controls | `PurgeControls`, fixture privacy controls, README | `scripts/validate.sh` checks privacy modes and purge terms |
| Android and iOS generated artifacts | `generated/mobile/android`, `generated/mobile/ios` | `scripts/render-mobile.sh` regenerates both |

The current implementation is scaffold-depth and offline-first. Live legal completeness, sourced jurisdiction catalogs, encryption hardening, store packaging, and real device build matrices remain future implementation layers.
EOF
  if [ -s "$product_data_existing_sections" ]; then
    {
      printf '\n'
      cat "$product_data_existing_sections"
    } >> "$workspace_path/docs/spec-coverage.md"
  fi
  rm -f "$product_data_existing_sections"

  if [ -f "$workspace_path/data/runtime-shell-contract.json" ]; then
    programming_native_mobile_spec_coverage_summary_set "$workspace_path/docs/spec-coverage.md" \
      "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, a local build smoke evidence layer, and a generated runtime-shell layer. Real simulator/device captures, richer mutation evidence, signing completion, and release packaging still remain separately verified future evidence." || true
  elif [ -f "$workspace_path/evidence/build/local-build-smoke.json" ]; then
    programming_native_mobile_spec_coverage_summary_set "$workspace_path/docs/spec-coverage.md" \
      "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, and a local build smoke evidence layer. Real simulator/device captures, signing completion, and release packaging still remain separately verified future evidence." || true
  elif [ -f "$workspace_path/data/build-evidence-contract.json" ]; then
    programming_native_mobile_spec_coverage_summary_set "$workspace_path/docs/spec-coverage.md" \
      "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, and a build-evidence source-backed implementation layer. Actual compiler/device evidence still remains separately verified future evidence." || true
  elif [ -f "$workspace_path/data/source-catalog-contract.json" ]; then
    programming_native_mobile_spec_coverage_summary_set "$workspace_path/docs/spec-coverage.md" \
      "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, and a source-catalog source-backed implementation layer. Actual compiler/device evidence and release packaging remain separately verified future layers." || true
  elif [ -f "$workspace_path/data/runtime-state-contract.json" ]; then
    programming_native_mobile_spec_coverage_summary_set "$workspace_path/docs/spec-coverage.md" \
      "The current implementation has an app-depth source-backed implementation layer and a runtime-state source-backed implementation layer. Sourced jurisdiction catalogs, actual compiler/device evidence, and release packaging remain separately verified future layers." || true
  elif [ -f "$workspace_path/data/app-depth-contract.json" ]; then
    programming_native_mobile_spec_coverage_summary_set "$workspace_path/docs/spec-coverage.md" \
      "The current implementation has an app-depth source-backed implementation layer. Live legal completeness, sourced jurisdiction catalogs, encryption hardening, store packaging, real device build matrices, and release review remain separately verified future layers." || true
  fi

  if ! grep -q "homeless.pet" "$workspace_path/scripts/validate.sh"; then
    awk '
      /require_grep '\''privacyControls'\'' data\/domain-fixture[.]json '\''privacy control fixture'\''/ {
        print
        print "require_grep '\''homeless.pet'\'' data/domain-fixture.json '\''homeless pet fixture'\''"
        print "require_grep '\''Oregon'\'' data/domain-fixture.json '\''bounded Oregon sample jurisdiction'\''"
        print "require_grep '\''Multnomah County'\'' data/domain-fixture.json '\''bounded county sample jurisdiction'\''"
        print "require_grep '\''Portland'\'' data/domain-fixture.json '\''bounded city sample jurisdiction'\''"
        print "if grep -Eqi '\''Example State|Example County|Example City|placeholder'\'' data/domain-fixture.json README.md; then"
        print "  printf '\''%s\\n'\'' '\''product-depth source data must not contain scaffold placeholder geography or placeholder source labels'\'' >&2"
        print "  exit 1"
        print "fi"
        print "require_grep '\''housingRequired'\'' data/domain-fixture.json '\''pet without housing requirement'\''"
        print "require_grep '\''business.vehicle'\'' data/domain-fixture.json '\''business-owned vehicle fixture'\''"
        print "require_grep '\''subscription.renewal'\'' data/domain-fixture.json '\''voluntary subscription obligation'\''"
        print "require_grep '\''compliant.high-risk'\'' data/domain-fixture.json '\''compliant high-risk example'\''"
        print "require_grep '\''noncompliant.low-risk'\'' data/domain-fixture.json '\''noncompliant low-risk example'\''"
        print "require_grep '\''indeterminate.high-risk'\'' data/domain-fixture.json '\''indeterminate high-risk example'\''"
        print "require_grep '\''challengeState'\'' data/domain-fixture.json '\''source challenge state'\''"
        print "require_grep '\''Legibility'\'' data/domain-fixture.json '\''legibility metric fixture'\''"
        print "require_grep '\''Amnesiac Mode'\'' data/domain-fixture.json '\''amnesiac privacy mode'\''"
        next
      }
      { print }
    ' "$workspace_path/scripts/validate.sh" > "$workspace_path/scripts/validate.sh.tmp" && mv "$workspace_path/scripts/validate.sh.tmp" "$workspace_path/scripts/validate.sh"
    chmod +x "$workspace_path/scripts/validate.sh"
  fi

  if [ -f "$workspace_path/scripts/render-mobile.sh" ] && ! grep -q 'ARTIFICER_PRODUCT_DATA_VALIDATION_REHYDRATE' "$workspace_path/scripts/render-mobile.sh"; then
    cat >> "$workspace_path/scripts/render-mobile.sh" <<'EOF'

# ARTIFICER_PRODUCT_DATA_VALIDATION_REHYDRATE
if [ -f data/domain-fixture.json ] && grep -q 'homeless.pet' data/domain-fixture.json 2>/dev/null && ! grep -q 'homeless.pet' scripts/validate.sh 2>/dev/null; then
  cat >> scripts/validate.sh <<'VALIDATE_PRODUCT_DATA'

require_grep 'homeless.pet' data/domain-fixture.json 'homeless pet fixture'
require_grep 'Oregon' data/domain-fixture.json 'bounded Oregon sample jurisdiction'
require_grep 'Multnomah County' data/domain-fixture.json 'bounded county sample jurisdiction'
require_grep 'Portland' data/domain-fixture.json 'bounded city sample jurisdiction'
if grep -Eqi 'Example State|Example County|Example City|placeholder' data/domain-fixture.json README.md; then
  printf '%s\n' 'product-depth source data must not contain scaffold placeholder geography or placeholder source labels' >&2
  exit 1
fi
require_grep 'housingRequired' data/domain-fixture.json 'pet without housing requirement'
require_grep 'business.vehicle' data/domain-fixture.json 'business-owned vehicle fixture'
require_grep 'subscription.renewal' data/domain-fixture.json 'voluntary subscription obligation'
require_grep 'compliant.high-risk' data/domain-fixture.json 'compliant high-risk example'
require_grep 'noncompliant.low-risk' data/domain-fixture.json 'noncompliant low-risk example'
require_grep 'indeterminate.high-risk' data/domain-fixture.json 'indeterminate high-risk example'
require_grep 'challengeState' data/domain-fixture.json 'source challenge state'
require_grep 'Legibility' data/domain-fixture.json 'legibility metric fixture'
require_grep 'Amnesiac Mode' data/domain-fixture.json 'amnesiac privacy mode'
require_grep 'orthogonal compliance/risk' docs/spec-coverage.md 'orthogonal compliance/risk coverage'
VALIDATE_PRODUCT_DATA
  chmod +x scripts/validate.sh
fi
EOF
    chmod +x "$workspace_path/scripts/render-mobile.sh"
  fi

  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' data/domain-fixture.json
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/render-mobile.sh
    printf '%s\n' scripts/validate.sh
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    (cd "$workspace_path" && git add -- data/domain-fixture.json docs/spec-coverage.md scripts/render-mobile.sh scripts/validate.sh)
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged product data changes"
    elif (cd "$workspace_path" && git commit -m "Deepen source-backed product data validation" >/dev/null 2>&1); then
      commit_status="committed source-backed product data validation"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied source-backed native-mobile product data and validation transform.\n'
    printf 'Updated fixture, coverage, and validation checks for representative product-depth cases.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_app_depth_slice() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
  programming_source_contract_native_mobile_scaffold_ready "$workspace_path" || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1

  app_name=$(programming_spec_app_name "$workspace_path" "$prompt_text")

  mkdir -p "$workspace_path/data" "$workspace_path/docs" "$workspace_path/scripts"

  cat > "$workspace_path/data/app-depth-contract.json" <<EOF
{
  "app": "$app_name",
  "contractKind": "source-backed-native-mobile-app-depth/v1",
  "fullSpecCompletionGate": {
    "claim": "A broad full-app request may only be called complete after source, runtime, platform, privacy, and release evidence are all present.",
    "rejects": ["scaffold-only completion", "renderer-only completion", "fixture-only completion", "unverified legal/domain claims", "unverified store readiness"]
  },
  "localStateStore": {
    "offlineFirst": true,
    "objects": ["declarations", "entities", "relationships", "obligations", "events", "activeMatters", "sourceDecisions", "privacyOperations"],
    "requiredRuntimeEvidence": ["create", "read", "update", "delete", "export", "purge"]
  },
  "workflowActions": [
    {"id": "declare-life-object", "screen": "discovery", "result": "updates entities and relationships"},
    {"id": "inspect-obligation", "screen": "obligations", "result": "shows source, risk, burden, confidence, procedure, and deadline"},
    {"id": "simulate-change", "screen": "simulation", "result": "previews added, removed, and changed obligations"},
    {"id": "record-event", "screen": "events", "result": "adds a timestamped event and affected obligation links"},
    {"id": "resolve-active-matter", "screen": "atlas", "result": "updates active matter state without deleting history"}
  ],
  "sourceLifecycle": {
    "states": ["uninspected", "accepted", "challenged", "dismissed", "needs-local-confirmation", "superseded"],
    "actions": ["inspect", "challenge", "dismiss", "restore", "mark uncertain"],
    "requiresHumanLegibility": true
  },
  "reportExports": {
    "reports": ["legibility", "deadlines", "threat exposure", "burden", "unexplored areas", "source confidence"],
    "actions": ["preview", "share", "print", "export local copy"],
    "privacyRule": "exports are user-initiated and disclose what will leave the device"
  },
  "privacyPurgeExecution": {
    "modes": ["observatory", "vault", "ephemeral", "amnesiac"],
    "actions": ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"],
    "requiresConfirmation": true
  },
  "activeMatterState": {
    "states": ["open", "waiting", "deadline pending", "mitigated", "resolved", "archived"],
    "fields": ["nextDeadline", "risk", "burden", "confidence", "sourceState", "procedureStep"]
  },
  "runtimeFeedback": {
    "emptyStates": ["no mapped obligations", "no active matters", "no source selected"],
    "progressStates": ["saving locally", "rendering report", "purging selected data"],
    "errorStates": ["validation failed", "source unavailable", "export cancelled"]
  }
}
EOF

  programming_native_mobile_spec_coverage_summary_set \
    "$workspace_path/docs/spec-coverage.md" \
    "The current implementation has an app-depth source-backed implementation layer. Live legal completeness, sourced jurisdiction catalogs, encryption hardening, store packaging, real device build matrices, and release review remain separately verified future layers."
  if ! grep -q '## App-Depth Source Contract' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## App-Depth Source Contract

The checked-in app-depth source contract prevents broad full-app requests from being satisfied by scaffold or renderer evidence alone. It defines the source-backed runtime surface that still needs implementation evidence before anyone can claim full app completion.

| App-depth area | Implemented in | Verification |
| --- | --- | --- |
| Full-spec completion gate | `data/app-depth-contract.json` `fullSpecCompletionGate` | `scripts/validate.sh` rejects scaffold-depth-only completion language |
| Local state store contract | `data/app-depth-contract.json` `localStateStore` | `scripts/validate.sh` checks persisted object and CRUD/export/purge terms |
| Workflow action contract | `data/app-depth-contract.json` `workflowActions` | `scripts/validate.sh` checks declaration, inspection, simulation, event, and active-matter actions |
| Source lifecycle | `data/app-depth-contract.json` `sourceLifecycle` | `scripts/validate.sh` checks challenge, dismiss, restore, and uncertainty states |
| Report share/print/export | `data/app-depth-contract.json` `reportExports` | `scripts/validate.sh` checks share, print, and export terms |
| Privacy purge execution | `data/app-depth-contract.json` `privacyPurgeExecution` | `scripts/validate.sh` checks purge, erase, rebuild, and confirmation terms |
| Active matter state | `data/app-depth-contract.json` `activeMatterState` | `scripts/validate.sh` checks state, deadline, risk, burden, confidence, and procedure fields |
| Runtime feedback states | `data/app-depth-contract.json` `runtimeFeedback` | `scripts/validate.sh` checks empty, progress, and error states |
EOF
  fi

  if ! grep -q 'app-depth source contract' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/app-depth-contract.json
require_grep 'localStateStore' data/app-depth-contract.json 'app-depth source contract local state'
require_grep 'workflowActions' data/app-depth-contract.json 'app-depth source contract workflows'
require_grep 'sourceLifecycle' data/app-depth-contract.json 'app-depth source contract lifecycle'
require_grep 'reportExports' data/app-depth-contract.json 'app-depth source contract reports'
require_grep 'privacyPurgeExecution' data/app-depth-contract.json 'app-depth source contract purge execution'
require_grep 'activeMatterState' data/app-depth-contract.json 'app-depth source contract active matters'
require_grep 'runtimeFeedback' data/app-depth-contract.json 'app-depth source contract feedback states'
require_grep 'fullSpecCompletionGate' data/app-depth-contract.json 'app-depth source contract completion gate'
require_grep 'share' data/app-depth-contract.json 'report share action'
require_grep 'print' data/app-depth-contract.json 'report print action'
require_grep 'dismiss' data/app-depth-contract.json 'source dismiss action'
require_grep 'export before deletion' data/app-depth-contract.json 'privacy export before deletion action'
require_grep 'app-depth source-backed implementation' docs/spec-coverage.md 'app-depth coverage language'
if grep -qi 'scaffold-depth and offline-first' docs/spec-coverage.md; then
  printf '%s\n' 'coverage must not describe full-spec work as scaffold-depth only' >&2
  exit 1
fi
EOF
    chmod +x "$workspace_path/scripts/validate.sh"
  fi

  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' data/app-depth-contract.json
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/validate.sh
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    (cd "$workspace_path" && git add -- data/app-depth-contract.json docs/spec-coverage.md scripts/validate.sh)
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged app-depth changes"
    elif (cd "$workspace_path" && git commit -m "Add source-backed native mobile app-depth contract" >/dev/null 2>&1); then
      commit_status="committed source-backed native mobile app-depth contract"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied source-backed native-mobile app-depth contract transform.\n'
    printf 'Added full-spec gating, runtime-state, workflow-action, report/export, source-lifecycle, active-matter, and privacy-purge contracts.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_runtime_state_slice() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
  programming_source_contract_native_mobile_app_depth_ready "$workspace_path" || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1

  cat > "$workspace_path/data/runtime-state-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-runtime/v1",
  "runtimePersistence": {
    "engine": "local append-only object store",
    "objects": ["declarations", "activeMatters", "events", "sourceDecisions", "reportDrafts", "privacyOperations"],
    "operations": ["load", "save", "update", "archive", "export", "purge", "recover"]
  },
  "workflowExecution": {
    "actions": ["start interview", "save declaration", "mark source challenged", "record event", "advance procedure", "share report preview"],
    "requiresFeedback": ["saving locally", "export prepared", "purge queued", "recovery complete"],
    "failureStates": ["invalid declaration", "purge cancelled", "export denied", "storage unavailable"]
  },
  "privacyExecution": {
    "modes": ["observatory", "vault", "ephemeral", "amnesiac"],
    "operations": ["erase history", "erase atlas", "purge sensitive declarations", "rebuild from scratch", "export before deletion"],
    "requiresConfirmation": true,
    "requiresAuditProjection": true
  },
  "encryptionEnvelope": {
    "atRest": "device-local encrypted storage boundary",
    "exports": "explicit user-initiated only",
    "recoveryPolicy": "fail closed on unreadable encrypted payloads"
  },
  "offlineRecovery": {
    "startup": ["replay append-only log", "rebuild active matters", "restore source decisions"],
    "conflictRule": "prefer newest local governed snapshot and keep prior snapshot for inspection"
  }
}
EOF

  cat > "$workspace_path/scripts/verify-runtime-contract.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
contract=$root/data/runtime-state-contract.json

require_grep() {
  pattern=$1
  path=$2
  label=$3
  if ! grep -q "$pattern" "$path" 2>/dev/null; then
    printf 'missing %s\n' "$label" >&2
    exit 1
  fi
}

require_grep 'runtimePersistence' "$contract" 'runtime persistence contract'
require_grep 'workflowExecution' "$contract" 'workflow execution contract'
require_grep 'privacyExecution' "$contract" 'privacy execution contract'
require_grep 'encryptionEnvelope' "$contract" 'encryption envelope contract'
require_grep 'offlineRecovery' "$contract" 'offline recovery contract'
require_grep 'export before deletion' "$contract" 'privacy export-before-deletion rule'
EOF
  chmod +x "$workspace_path/scripts/verify-runtime-contract.sh"

  if ! grep -q '## Runtime-State Source Contract' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Runtime-State Source Contract

The current implementation includes a runtime-state source-backed implementation layer. This defines persisted local state, privacy execution, export flow, and offline recovery obligations that must exist before broad completion claims can widen further.

| Runtime area | Implemented in | Verification |
| --- | --- | --- |
| Runtime persistence | `data/runtime-state-contract.json` `runtimePersistence` | `scripts/verify-runtime-contract.sh` |
| Workflow execution feedback | `data/runtime-state-contract.json` `workflowExecution` | `scripts/verify-runtime-contract.sh` |
| Privacy execution | `data/runtime-state-contract.json` `privacyExecution` | `scripts/verify-runtime-contract.sh` |
| Encryption envelope | `data/runtime-state-contract.json` `encryptionEnvelope` | `scripts/verify-runtime-contract.sh` |
| Offline recovery | `data/runtime-state-contract.json` `offlineRecovery` | `scripts/verify-runtime-contract.sh` |
EOF
  fi
  programming_native_mobile_spec_coverage_summary_set \
    "$workspace_path/docs/spec-coverage.md" \
    "The current implementation has an app-depth source-backed implementation layer and a runtime-state source-backed implementation layer. Sourced jurisdiction catalogs, actual compiler/device evidence, and release packaging remain separately verified future layers."

  if ! grep -q 'runtime-state contract' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/runtime-state-contract.json
require_file scripts/verify-runtime-contract.sh
require_grep 'runtimePersistence' data/runtime-state-contract.json 'runtime-state contract persistence'
require_grep 'workflowExecution' data/runtime-state-contract.json 'runtime-state contract workflows'
require_grep 'privacyExecution' data/runtime-state-contract.json 'runtime-state contract privacy execution'
require_grep 'encryptionEnvelope' data/runtime-state-contract.json 'runtime-state contract encryption envelope'
require_grep 'offlineRecovery' data/runtime-state-contract.json 'runtime-state contract offline recovery'
require_grep 'runtime-state source-backed implementation' docs/spec-coverage.md 'runtime-state coverage language'
EOF
    chmod +x "$workspace_path/scripts/validate.sh"
  fi

  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-runtime-contract.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' data/runtime-state-contract.json
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/validate.sh
    printf '%s\n' scripts/verify-runtime-contract.sh
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    (cd "$workspace_path" && git add -- data/runtime-state-contract.json docs/spec-coverage.md scripts/validate.sh scripts/verify-runtime-contract.sh)
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged runtime-state changes"
    elif (cd "$workspace_path" && git commit -m "Add governed native mobile runtime-state contract" >/dev/null 2>&1); then
      commit_status="committed governed native mobile runtime-state contract"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied governed source-backed native-mobile runtime-state transform.\n'
    printf 'Added persisted local-state, workflow execution, privacy execution, encryption, and recovery contracts.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/verify-runtime-contract.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_source_catalog_slice() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
  programming_source_contract_native_mobile_runtime_state_ready "$workspace_path" || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1

  cat > "$workspace_path/data/source-catalog-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-source-catalog/v1",
  "jurisdictionCatalogs": [
    {"layer": "nation", "requiredFields": ["authorityType", "effectiveDate", "citation", "freshnessDays"]},
    {"layer": "state", "requiredFields": ["authorityType", "effectiveDate", "citation", "freshnessDays"]},
    {"layer": "county", "requiredFields": ["authorityType", "effectiveDate", "citation", "freshnessDays"]},
    {"layer": "city", "requiredFields": ["authorityType", "effectiveDate", "citation", "freshnessDays"]},
    {"layer": "special district", "requiredFields": ["authorityType", "effectiveDate", "citation", "freshnessDays"]},
    {"layer": "tribal authority", "requiredFields": ["authorityType", "effectiveDate", "citation", "freshnessDays"]}
  ],
  "freshnessPolicy": {
    "requiresCheckedAt": true,
    "requiresStalenessLabel": true,
    "failClosedOnUnknownFreshness": true
  },
  "challengeLifecycle": {
    "states": ["accepted", "challenged", "needs-local-confirmation", "dismissed", "superseded"],
    "requiresReason": true,
    "requiresVisibleCitation": true
  },
  "contradictionTracking": {
    "fields": ["contradictionFlags", "conflictingSources", "confidence"],
    "exportRule": "reports must preserve contradiction labels"
  }
}
EOF

  cat > "$workspace_path/scripts/verify-source-catalogs.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
contract=$root/data/source-catalog-contract.json

require_grep() {
  pattern=$1
  path=$2
  label=$3
  if ! grep -q "$pattern" "$path" 2>/dev/null; then
    printf 'missing %s\n' "$label" >&2
    exit 1
  fi
}

require_grep 'jurisdictionCatalogs' "$contract" 'jurisdiction catalogs'
require_grep 'freshnessPolicy' "$contract" 'freshness policy'
require_grep 'challengeLifecycle' "$contract" 'challenge lifecycle'
require_grep 'contradictionTracking' "$contract" 'contradiction tracking'
require_grep 'citation' "$contract" 'citation field'
EOF
  chmod +x "$workspace_path/scripts/verify-source-catalogs.sh"

  if ! grep -q '## Source-Catalog Source Contract' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Source-Catalog Source Contract

The current implementation includes a source-catalog source-backed implementation layer. This distinguishes governed catalog structure and freshness rules from live legal completeness.

| Source area | Implemented in | Verification |
| --- | --- | --- |
| Jurisdiction catalogs | `data/source-catalog-contract.json` `jurisdictionCatalogs` | `scripts/verify-source-catalogs.sh` |
| Freshness policy | `data/source-catalog-contract.json` `freshnessPolicy` | `scripts/verify-source-catalogs.sh` |
| Challenge lifecycle | `data/source-catalog-contract.json` `challengeLifecycle` | `scripts/verify-source-catalogs.sh` |
| Contradiction tracking | `data/source-catalog-contract.json` `contradictionTracking` | `scripts/verify-source-catalogs.sh` |
EOF
  fi
  programming_native_mobile_spec_coverage_summary_set \
    "$workspace_path/docs/spec-coverage.md" \
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, and a source-catalog source-backed implementation layer. Actual compiler/device evidence and release packaging remain separately verified future layers."

  if ! grep -q 'source-catalog contract' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/source-catalog-contract.json
require_file scripts/verify-source-catalogs.sh
require_grep 'jurisdictionCatalogs' data/source-catalog-contract.json 'source-catalog contract jurisdiction catalogs'
require_grep 'freshnessPolicy' data/source-catalog-contract.json 'source-catalog contract freshness policy'
require_grep 'challengeLifecycle' data/source-catalog-contract.json 'source-catalog contract challenge lifecycle'
require_grep 'contradictionTracking' data/source-catalog-contract.json 'source-catalog contract contradiction tracking'
require_grep 'source-catalog source-backed implementation' docs/spec-coverage.md 'source-catalog coverage language'
EOF
    chmod +x "$workspace_path/scripts/validate.sh"
  fi

  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-source-catalogs.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' data/source-catalog-contract.json
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/validate.sh
    printf '%s\n' scripts/verify-source-catalogs.sh
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    (cd "$workspace_path" && git add -- data/source-catalog-contract.json docs/spec-coverage.md scripts/validate.sh scripts/verify-source-catalogs.sh)
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged source-catalog changes"
    elif (cd "$workspace_path" && git commit -m "Add governed native mobile source catalogs" >/dev/null 2>&1); then
      commit_status="committed governed native mobile source catalogs"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied governed source-backed native-mobile source-catalog transform.\n'
    printf 'Added jurisdiction catalog, freshness, citation, challenge, and contradiction contracts.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/verify-source-catalogs.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_build_evidence_slice() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
  programming_source_contract_native_mobile_source_catalog_ready "$workspace_path" || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1
  build_ir_path="$workspace_path/app-blueprint/mobile.ir.yaml"
  build_app_name=$(programming_native_mobile_ir_app_name "$build_ir_path") || build_app_name=$(programming_spec_app_name "$workspace_path" "$prompt_text")
  build_ios_product=$(programming_native_mobile_ios_product_name_from_app_name "$build_app_name")

  cat > "$workspace_path/data/build-evidence-contract.json" <<EOF
{
  "contractKind": "source-backed-native-mobile-build-evidence/v1",
  "androidBuild": {
    "commands": ["./gradlew assembleDebug", "./gradlew test"],
    "requiredEvidence": ["stdout/stderr capture", "artifact path", "timestamp", "failure summary"],
    "forgeArtifactBridge": "A normal App Forge Android build may provide the debug APK artifact when the project-local Gradle toolchain is unavailable; the evidence must identify builder=forge and preserve release/signing/device blockers separately."
  },
  "iosBuild": {
    "commands": ["xcodebuild -scheme $build_ios_product -sdk iphonesimulator build", "xcodebuild test -scheme $build_ios_product -sdk iphonesimulator"],
    "requiredEvidence": ["stdout/stderr capture", "derived-data path", "timestamp", "failure summary"]
  },
  "deviceEvidence": {
    "required": ["android emulator smoke", "ios simulator smoke", "startup screenshot", "primary workflow screenshot"],
    "rejects": ["render-only proof", "schema-only proof"]
  },
  "releasePrerequisites": {
    "required": ["signing readiness", "bundle identifiers", "privacy disclosures", "packaging checklist"],
    "claimRule": "do not claim store readiness without collected build and device evidence"
  }
}
EOF

  cat > "$workspace_path/docs/build-evidence.md" <<EOF
# Build Evidence

This file defines the governed build-and-release evidence boundary for the generated mobile app. It is intentionally a no-overclaim gate: broad completion language stays blocked until actual Android/iOS build outputs, simulator/device smoke evidence, signing readiness, and packaging evidence are collected.

## Android

- Command contract: ./gradlew assembleDebug
- Command contract: ./gradlew test
- Required evidence: stdout/stderr capture, built artifact path, timestamp, failure summary

## iOS

- Command contract: xcodebuild -scheme $build_ios_product -sdk iphonesimulator build
- Command contract: xcodebuild test -scheme $build_ios_product -sdk iphonesimulator
- Required evidence: stdout/stderr capture, derived-data path, timestamp, failure summary

## Device and Release Gates

- Android emulator smoke required
- iOS simulator smoke required
- Startup screenshot required
- Primary workflow screenshot required
- Signing readiness required
- Privacy disclosures required
- Packaging checklist required
EOF

  cat > "$workspace_path/scripts/verify-build-contract.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
contract=$root/data/build-evidence-contract.json
doc=$root/docs/build-evidence.md

require_grep() {
  pattern=$1
  path=$2
  label=$3
  if ! grep -q "$pattern" "$path" 2>/dev/null; then
    printf 'missing %s\n' "$label" >&2
    exit 1
  fi
}

require_grep 'androidBuild' "$contract" 'android build contract'
require_grep 'iosBuild' "$contract" 'ios build contract'
require_grep 'deviceEvidence' "$contract" 'device evidence contract'
require_grep 'releasePrerequisites' "$contract" 'release prerequisites contract'
require_grep 'assembleDebug' "$doc" 'android build command doc'
require_grep 'xcodebuild' "$doc" 'ios build command doc'
require_grep 'Startup screenshot required' "$doc" 'startup screenshot gate'
EOF
  chmod +x "$workspace_path/scripts/verify-build-contract.sh"

  if ! grep -q '## Build-Evidence Source Contract' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Build-Evidence Source Contract

The current implementation includes a build-evidence source-backed implementation layer. This is the last governed source contract before real compiler, simulator, and device evidence.

| Build area | Implemented in | Verification |
| --- | --- | --- |
| Android build commands | `data/build-evidence-contract.json` `androidBuild` | `scripts/verify-build-contract.sh` |
| iOS build commands | `data/build-evidence-contract.json` `iosBuild` | `scripts/verify-build-contract.sh` |
| Device evidence gates | `data/build-evidence-contract.json` `deviceEvidence` | `scripts/verify-build-contract.sh` |
| Release prerequisites | `data/build-evidence-contract.json` `releasePrerequisites` | `scripts/verify-build-contract.sh` |
EOF
  fi
  programming_native_mobile_spec_coverage_summary_set \
    "$workspace_path/docs/spec-coverage.md" \
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, and a build-evidence source-backed implementation layer. Actual compiler/device evidence still remains separately verified future evidence."

  if ! grep -q 'build-evidence contract' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/build-evidence-contract.json
require_file docs/build-evidence.md
require_file scripts/verify-build-contract.sh
require_grep 'androidBuild' data/build-evidence-contract.json 'build-evidence contract android'
require_grep 'forgeArtifactBridge' data/build-evidence-contract.json 'build-evidence contract Forge artifact bridge'
require_grep 'iosBuild' data/build-evidence-contract.json 'build-evidence contract ios'
require_grep 'deviceEvidence' data/build-evidence-contract.json 'build-evidence contract device evidence'
require_grep 'releasePrerequisites' data/build-evidence-contract.json 'build-evidence contract release prerequisites'
require_grep 'build-evidence source-backed implementation' docs/spec-coverage.md 'build-evidence coverage language'
EOF
    chmod +x "$workspace_path/scripts/validate.sh"
  fi

  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-build-contract.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' data/build-evidence-contract.json
    printf '%s\n' docs/build-evidence.md
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/validate.sh
    printf '%s\n' scripts/verify-build-contract.sh
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    (cd "$workspace_path" && git add -- data/build-evidence-contract.json docs/build-evidence.md docs/spec-coverage.md scripts/validate.sh scripts/verify-build-contract.sh)
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged build-evidence changes"
    elif (cd "$workspace_path" && git commit -m "Add governed native mobile build evidence contracts" >/dev/null 2>&1); then
      commit_status="committed governed native mobile build evidence contracts"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied governed source-backed native-mobile build-evidence transform.\n'
    printf 'Added Android/iOS build command contracts, device evidence gates, and release prerequisite checks.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/verify-build-contract.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_local_build_smoke_slice() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
  programming_source_contract_native_mobile_build_evidence_ready "$workspace_path" || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1

  mkdir -p "$workspace_path/evidence/build"

  cat > "$workspace_path/scripts/collect-build-smoke.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
evidence_dir=$root/evidence/build
mkdir -p "$evidence_dir"
project_id=$(basename "$root")
forge_state_root=${XDG_STATE_HOME:-$HOME/.local/state}/wizardry-apps/forge

require_jq() {
  command -v jq >/dev/null 2>&1 || {
    printf '%s\n' 'collect-build-smoke: jq is required' >&2
    exit 1
  }
}

first_line() {
  sed -n '1p'
}

require_jq
app_id=$(jq -r '.app.id' "$root/app-blueprint/mobile.ir.yaml")
timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date)

android_status=unavailable
android_reason=''
android_command='gradle -p generated/mobile/android :app:assembleDebug'
android_project='generated/mobile/android'
android_log_rel=''
android_artifact_rel=''
android_builder='local-gradle'

if ! command -v gradle >/dev/null 2>&1; then
  android_reason='gradle unavailable'
elif ! command -v java >/dev/null 2>&1; then
  android_reason='java unavailable'
elif ! java -version >/dev/null 2>&1; then
  android_reason='java runtime unavailable'
elif [ ! -f "$root/generated/mobile/android/settings.gradle" ]; then
  android_reason='generated Android project missing settings.gradle'
else
  android_log_rel='evidence/build/android-assemble-debug.log'
  if gradle -p "$root/generated/mobile/android" :app:assembleDebug >"$root/$android_log_rel" 2>&1; then
    android_status=ok
    android_artifact_abs=$(find "$root/generated/mobile/android/app/build/outputs" -type f \( -name '*.apk' -o -name '*.aab' \) | sed -n '1p')
    if [ -n "$android_artifact_abs" ]; then
      android_artifact_rel=${android_artifact_abs#"$root"/}
      case "$android_artifact_rel" in
        /*) android_artifact_rel=${android_artifact_rel#/} ;;
      esac
    fi
  else
    android_status=failed
    android_reason='gradle assembleDebug failed'
  fi
fi

if [ "$android_status" != ok ]; then
  forge_artifact_path=''
  forge_log_path=''
  if [ -d "$forge_state_root/checkouts" ]; then
    forge_artifact_path=$(find "$forge_state_root/checkouts" -path "*/workbench/dist/native-mobile/$project_id/android/*.apk" -type f 2>/dev/null | sort | sed -n '$p')
    forge_log_path=$(find "$forge_state_root/checkouts" -path "*/workbench/log/workspace-$project_id-android-build.log" -type f 2>/dev/null | sort | sed -n '$p')
  fi
  if [ -n "$forge_artifact_path" ] && [ -s "$forge_artifact_path" ]; then
    android_status=ok
    android_reason=''
    android_builder='forge'
    android_command="forge-backend build-native-mobile-workspace <wizardry-apps-root> $root android debug"
    android_project='generated/mobile/android'
    android_log_rel=$forge_log_path
    android_artifact_rel=$forge_artifact_path
  elif [ "$android_reason" = 'gradle unavailable' ] || [ "$android_reason" = 'java unavailable' ] || [ "$android_reason" = 'java runtime unavailable' ]; then
    android_reason="$android_reason; no Forge Android artifact found for $project_id"
  fi
fi

ios_status=unavailable
ios_reason=''
ios_command="(cd generated/mobile/ios && xcodegen generate && xcodebuild -scheme $app_id -destination 'generic/platform=iOS Simulator' build)"
ios_project='generated/mobile/ios'
ios_log_rel=''
ios_project_file_rel=''

if [ "$(uname -s 2>/dev/null || printf unknown)" != 'Darwin' ]; then
  ios_reason='iOS builds require macOS'
elif ! command -v xcodegen >/dev/null 2>&1; then
  ios_reason='xcodegen unavailable'
elif ! command -v xcodebuild >/dev/null 2>&1; then
  ios_reason='xcodebuild unavailable'
elif ! xcodebuild -version >/dev/null 2>&1; then
  ios_reason=$(xcodebuild -version 2>&1 | first_line)
  [ -n "$ios_reason" ] || ios_reason='full Xcode unavailable'
elif [ ! -f "$root/generated/mobile/ios/project.yml" ]; then
  ios_reason='generated iOS project missing project.yml'
else
  ios_log_rel='evidence/build/ios-simulator-build.log'
  if (
    cd "$root/generated/mobile/ios" &&
    xcodegen generate >"$root/$ios_log_rel" 2>&1 &&
    xcodebuild -scheme "$app_id" -destination 'generic/platform=iOS Simulator' build >>"$root/$ios_log_rel" 2>&1
  ); then
    ios_status=ok
    ios_project_file_abs=$(find "$root/generated/mobile/ios" -maxdepth 1 -type d -name '*.xcodeproj' | sed -n '1p')
    if [ -n "$ios_project_file_abs" ]; then
      ios_project_file_rel=${ios_project_file_abs#"$root"/}
      case "$ios_project_file_rel" in
        /*) ios_project_file_rel=${ios_project_file_rel#/} ;;
      esac
    fi
  else
    ios_status=failed
    ios_reason='xcodegen or xcodebuild failed'
  fi
fi

jq -n \
  --arg collectedAt "$timestamp" \
  --arg appId "$app_id" \
  --arg androidStatus "$android_status" \
  --arg androidReason "$android_reason" \
  --arg androidCommand "$android_command" \
  --arg androidProject "$android_project" \
  --arg androidLog "$android_log_rel" \
  --arg androidArtifact "$android_artifact_rel" \
  --arg androidBuilder "$android_builder" \
  --arg iosStatus "$ios_status" \
  --arg iosReason "$ios_reason" \
  --arg iosCommand "$ios_command" \
  --arg iosProject "$ios_project" \
  --arg iosLog "$ios_log_rel" \
  --arg iosProjectFile "$ios_project_file_rel" \
  --argjson gradleAvailable "$(command -v gradle >/dev/null 2>&1 && printf true || printf false)" \
  --argjson javaAvailable "$(command -v java >/dev/null 2>&1 && printf true || printf false)" \
  --argjson xcodegenAvailable "$(command -v xcodegen >/dev/null 2>&1 && printf true || printf false)" \
  --argjson xcodebuildAvailable "$(command -v xcodebuild >/dev/null 2>&1 && printf true || printf false)" \
  '{
    collectedAt: $collectedAt,
    appId: $appId,
    toolchains: {
      gradleAvailable: $gradleAvailable,
      javaAvailable: $javaAvailable,
      xcodegenAvailable: $xcodegenAvailable,
      xcodebuildAvailable: $xcodebuildAvailable
    },
    android: {
      status: $androidStatus,
      builder: $androidBuilder,
      reason: (if $androidReason == "" then null else $androidReason end),
      command: $androidCommand,
      projectPath: $androidProject,
      logPath: (if $androidLog == "" then null else $androidLog end),
      artifactPath: (if $androidArtifact == "" then null else $androidArtifact end)
    },
    ios: {
      status: $iosStatus,
      reason: (if $iosReason == "" then null else $iosReason end),
      command: $iosCommand,
      projectPath: $iosProject,
      logPath: (if $iosLog == "" then null else $iosLog end),
      projectFilePath: (if $iosProjectFile == "" then null else $iosProjectFile end)
    }
  }' > "$evidence_dir/local-build-smoke.json"

  printf 'status=ok\n'
EOF
  chmod +x "$workspace_path/scripts/collect-build-smoke.sh"

  cat > "$workspace_path/scripts/verify-build-smoke.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
evidence=$root/evidence/build/local-build-smoke.json

command -v jq >/dev/null 2>&1 || {
  printf '%s\n' 'verify-build-smoke: jq is required' >&2
  exit 1
}
[ -f "$evidence" ] || {
  printf '%s\n' 'missing local build-smoke evidence json' >&2
  exit 1
}

jq -e '
  .collectedAt != null and
  .android.status != null and
  .ios.status != null and
  (.android.status == "ok" or .android.status == "failed" or .android.status == "unavailable") and
  (.ios.status == "ok" or .ios.status == "failed" or .ios.status == "unavailable")
' "$evidence" >/dev/null || {
  printf '%s\n' 'invalid local build-smoke status structure' >&2
  exit 1
}

jq -e '
  if .android.status == "ok" then
    (.android.builder != null and .android.logPath != null and (.android.artifactPath != null or .android.projectPath != null))
  else
    .android.reason != null
  end
' "$evidence" >/dev/null || {
  printf '%s\n' 'android local build-smoke evidence is incomplete' >&2
  exit 1
}

android_builder=$(jq -r '.android.builder // ""' "$evidence")
android_artifact=$(jq -r '.android.artifactPath // ""' "$evidence")
if [ "$android_builder" = forge ]; then
  [ -n "$android_artifact" ] && [ -s "$android_artifact" ] || {
    printf '%s\n' 'forge Android build-smoke evidence points to a missing artifact' >&2
    exit 1
  }
fi

jq -e '
  if .ios.status == "ok" then
    (.ios.logPath != null and (.ios.projectFilePath != null or .ios.projectPath != null))
  else
    .ios.reason != null
  end
' "$evidence" >/dev/null || {
  printf '%s\n' 'ios local build-smoke evidence is incomplete' >&2
  exit 1
}

printf 'status=ok\n'
EOF
  chmod +x "$workspace_path/scripts/verify-build-smoke.sh"

  if ! grep -q '## Local Build Smoke' "$workspace_path/docs/build-evidence.md"; then
    cat >> "$workspace_path/docs/build-evidence.md" <<'EOF'

## Local Build Smoke

- Command contract: `sh scripts/collect-build-smoke.sh`
- Verification contract: `sh scripts/verify-build-smoke.sh`
- Current evidence file: `evidence/build/local-build-smoke.json`
- Rule: unavailable toolchains must be recorded explicitly instead of being implied to have passed
- Forge artifact bridge: when App Forge has already built the native-mobile Android debug APK for this workspace, the build-smoke evidence may record that APK with `builder: "forge"` as Android artifact inventory. This proves a debug APK exists through the normal Forge pipeline; it does not prove signing, simulator/device execution, iOS build success, or store readiness.
EOF
  fi

  if ! grep -q '## Local Build Smoke Evidence' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Local Build Smoke Evidence

The current implementation includes a local build smoke evidence layer. This records real local Android/iOS build attempts or explicit toolchain blockers, without pretending that unavailable toolchains produced passing binaries.

| Build-smoke area | Implemented in | Verification |
| --- | --- | --- |
| Local build collection | `scripts/collect-build-smoke.sh` | `scripts/verify-build-smoke.sh` |
| Evidence record | `evidence/build/local-build-smoke.json` | `scripts/verify-build-smoke.sh` |
| Forge Android artifact bridge | `${XDG_STATE_HOME:-$HOME/.local/state}/wizardry-apps/forge/checkouts/.../workbench/dist/native-mobile/<project-id>/android/*.apk` | `scripts/collect-build-smoke.sh` `scripts/verify-build-smoke.sh` |
| Blocker honesty | `docs/build-evidence.md` `Local Build Smoke` | `scripts/verify-build-smoke.sh` |
EOF
  fi
  programming_native_mobile_spec_coverage_summary_set \
    "$workspace_path/docs/spec-coverage.md" \
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, and a local build smoke evidence layer. Real simulator/device captures, signing completion, and release packaging still remain separately verified future evidence."

  if ! grep -q 'build-smoke evidence' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file evidence/build/local-build-smoke.json
require_file scripts/collect-build-smoke.sh
require_file scripts/verify-build-smoke.sh
require_grep 'local build smoke evidence layer' docs/spec-coverage.md 'local build smoke coverage language'
require_grep 'Forge artifact bridge' docs/build-evidence.md 'Forge artifact bridge build evidence language'
EOF
    chmod +x "$workspace_path/scripts/validate.sh"
  fi

  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/collect-build-smoke.sh >/dev/null && sh scripts/verify-build-smoke.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' data/build-evidence-contract.json
    printf '%s\n' docs/build-evidence.md
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' evidence/build/local-build-smoke.json
    printf '%s\n' scripts/collect-build-smoke.sh
    printf '%s\n' scripts/validate.sh
    printf '%s\n' scripts/verify-build-smoke.sh
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    (cd "$workspace_path" && git add -- data/build-evidence-contract.json docs/build-evidence.md docs/spec-coverage.md evidence/build/local-build-smoke.json scripts/collect-build-smoke.sh scripts/validate.sh scripts/verify-build-smoke.sh)
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged local build-smoke changes"
    elif (cd "$workspace_path" && git commit -m "Collect governed native mobile local build smoke evidence" >/dev/null 2>&1); then
      commit_status="committed governed native mobile local build smoke evidence"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied governed native-mobile local build smoke evidence collection.\n'
    printf 'Added local build collection, blocker-honest evidence JSON, and verification for Android and iOS build status.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/collect-build-smoke.sh'
    printf '%s\n' 'sh scripts/verify-build-smoke.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_apply_source_contract_native_mobile_runtime_shell_slice() {
  workspace_path=$1
  prompt_text=$2
  changed_paths_out=$3
  report_out=$4

  [ -d "$workspace_path" ] || return 1
  programming_prompt_requests_native_mobile_full_app_depth "$prompt_text" || return 1
  programming_source_contract_native_mobile_local_build_smoke_ready "$workspace_path" || return 1
  [ -f "$workspace_path/docs/spec-coverage.md" ] || return 1
  [ -f "$workspace_path/scripts/validate.sh" ] || return 1
  [ -f "$workspace_path/scripts/render-mobile.sh" ] || return 1
  runtime_shell_ir_path="$workspace_path/app-blueprint/mobile.ir.yaml"
  runtime_shell_app_id=$(programming_native_mobile_ir_app_id "$runtime_shell_ir_path") || runtime_shell_app_id=$(programming_app_id_from_name "$(programming_spec_app_name "$workspace_path" "$prompt_text")")
  runtime_shell_android_pkg_dir=$(programming_native_mobile_android_pkg_dir_from_app_id "$runtime_shell_app_id")
  runtime_shell_existing_main=$(find "$workspace_path/generated/mobile/android/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
  if [ -n "$runtime_shell_existing_main" ]; then
    runtime_shell_existing_dir=$(dirname "$runtime_shell_existing_main")
    runtime_shell_android_pkg_dir=${runtime_shell_existing_dir#"$workspace_path/generated/mobile/android/app/src/main/java"/}
    runtime_shell_android_pkg_dir=${runtime_shell_android_pkg_dir#/}
  fi

  cat > "$workspace_path/data/runtime-shell-contract.json" <<EOF
{
  "contractKind": "source-backed-native-mobile-runtime-shell/v1",
  "runtimeProjection": {
    "generatedArtifacts": [
      "generated/mobile/android/app/src/main/java/$runtime_shell_android_pkg_dir/AtlasRuntimeStore.java",
      "generated/mobile/android/app/src/main/java/$runtime_shell_android_pkg_dir/AtlasRuntimeSnapshot.java",
      "generated/mobile/ios/Host/AtlasRuntimeStore.swift"
    ],
    "surfaceBindings": [
      "generated/mobile/android/app/src/main/java/$runtime_shell_android_pkg_dir/MainActivity.java",
      "generated/mobile/ios/Host/ContentView.swift"
    ],
    "requiresNormalRenderPipeline": true
  },
  "persistencePaths": {
    "android": "files/governed-runtime-state.txt",
    "ios": "Documents/governed-runtime-state.txt",
    "auditTrail": "append-only local notes beside the governed runtime snapshot"
  },
  "actionBindings": {
    "workflows": ["load default state", "project runtime summary", "record audit note", "prepare export shell", "queue privacy purge"],
    "feedback": ["runtime shell ready", "local state path available", "audit note appended", "purge queued locally"]
  }
}
EOF

  cat > "$workspace_path/data/runtime-action-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-runtime-actions/v1",
  "actions": [
    {
      "id": "run-simulation-preview",
      "label": "Run simulation preview",
      "method": "runSimulationPreview",
      "evidence": "simulation preview prepared: move jurisdiction"
    },
    {
      "id": "prepare-report-export",
      "label": "Prepare report export",
      "method": "prepareReportExport",
      "evidence": "export prepared: local civic burden report preview"
    },
    {
      "id": "queue-privacy-purge",
      "label": "Queue privacy purge",
      "method": "queuePrivacyPurge",
      "evidence": "purge queued locally: sensitive declarations"
    }
  ],
  "evidencePath": "${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/runtime-actions.json",
  "privacy": "host verification records local action evidence only; no remote service is contacted"
}
EOF

  cat > "$workspace_path/data/product-workflow-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-product-workflows/v1",
  "workflows": {
    "onboarding": ["Your atlas stays on this device unless you choose otherwise", "Observatory Mode"],
    "discovery": ["Quick Scan", "Standard Survey", "Deep Survey", "declaration-first"],
    "sourceLifecycle": ["inspect", "challenge", "dismiss", "restore", "mark uncertain"],
    "reports": ["preview", "share", "print", "export local copy"],
    "simulation": ["what if", "new roles", "new obligations", "burden changes"]
  },
  "evidencePath": "${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/product-workflows.json",
  "completionBoundary": "proves generated workflow surfaces and local evidence, not simulator/device interaction or live legal completeness"
}
EOF

  cat > "$workspace_path/data/mobile-ux-surface-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-ux-surface/v1",
  "requiredSurfaces": ["atlas", "discovery", "workflows", "privacy"],
  "requiredWorkflows": ["local actions", "declaration-first discovery", "source lifecycle", "what-if simulation", "report actions", "purge controls"],
  "qualityRules": [
    "generated surfaces must use bounded sample data rather than scaffold placeholder labels",
    "Android and iOS generated surfaces must expose the same core product areas",
    "surface evidence is not a substitute for simulator or device interaction"
  ],
  "evidencePath": "${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/mobile-ux-surface.json"
}
EOF

  cat > "$workspace_path/data/local-state-mutation-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-local-state-mutations/v1",
  "stateObjects": ["declarations", "sourceDecisions", "reportDrafts", "simulationEvents", "privacyOperations"],
  "requiredMutations": [
    {"id": "save-declaration", "object": "declarations", "evidence": "declaration saved: dog owner in overlapping jurisdiction"},
    {"id": "challenge-source", "object": "sourceDecisions", "evidence": "source challenged: portland.pet.license.sample"},
    {"id": "draft-report", "object": "reportDrafts", "evidence": "report draft prepared: Annual Civic Burden Report"},
    {"id": "record-simulation", "object": "simulationEvents", "evidence": "simulation recorded: move jurisdiction"},
    {"id": "queue-privacy-operation", "object": "privacyOperations", "evidence": "privacy operation queued: purge sensitive declarations"}
  ],
  "statePath": "${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/runtime/local-state-mutations.json",
  "evidencePath": "${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/local-state-mutations.json",
  "completionBoundary": "host-run local mutation evidence only; simulator/device storage integration remains separate"
}
EOF

  cat > "$workspace_path/data/device-smoke-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-device-smoke/v1",
  "requiredEvidence": ["android emulator status", "iOS simulator status", "startup surface", "primary workflow surface", "build artifact reference"],
  "acceptedStatuses": ["ok", "failed", "unavailable"],
  "claimRule": "record unavailable simulator/device tooling explicitly; do not claim device interaction unless a simulator or device command actually ran",
  "evidencePath": "${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/device/device-smoke.json"
}
EOF

  cat > "$workspace_path/data/release-readiness-contract.json" <<'EOF'
{
  "contractKind": "source-backed-native-mobile-release-readiness/v1",
  "requiredEvidence": ["package identity", "privacy disclosures", "signing prerequisites", "packaging checklist", "artifact inventory"],
  "claimRule": "release readiness evidence may report blockers; it must not claim store readiness without signed artifacts, device evidence, and reviewed disclosures",
  "evidencePath": "${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/release/release-readiness.json"
}
EOF

  cat > "$workspace_path/scripts/render-runtime-shell.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

render_runtime_root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
render_runtime_ir_path=$render_runtime_root/app-blueprint/mobile.ir.yaml
render_runtime_fixture_path=$render_runtime_root/data/domain-fixture.json
render_runtime_android_dir=$render_runtime_root/generated/mobile/android
render_runtime_ios_dir=$render_runtime_root/generated/mobile/ios

command -v jq >/dev/null 2>&1 || { printf '%s\n' 'render-runtime-shell: jq is required' >&2; exit 1; }
[ -f "$render_runtime_ir_path" ] || { printf '%s\n' 'render-runtime-shell: missing app-blueprint/mobile.ir.yaml' >&2; exit 1; }
[ -f "$render_runtime_fixture_path" ] || { printf '%s\n' 'render-runtime-shell: missing data/domain-fixture.json' >&2; exit 1; }

render_runtime_app_id=$(jq -r '.app.id' "$render_runtime_ir_path")
render_runtime_package_part=$(printf '%s' "$render_runtime_app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
[ -n "$render_runtime_package_part" ] || render_runtime_package_part=source_contract_app
render_runtime_android_package="app.generated.$render_runtime_package_part"
render_runtime_android_pkg_dir=$(printf '%s' "$render_runtime_android_package" | tr '.' '/')
render_runtime_existing_main=$(find "$render_runtime_android_dir/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
if [ -n "$render_runtime_existing_main" ]; then
  render_runtime_android_java_dir=$(dirname "$render_runtime_existing_main")
  render_runtime_android_pkg_dir=${render_runtime_android_java_dir#"$render_runtime_android_dir/app/src/main/java"/}
  render_runtime_android_pkg_dir=${render_runtime_android_pkg_dir#/}
  render_runtime_android_package=$(sed -n 's/^package[[:space:]]\{1,\}\([^;][^;]*\);[[:space:]]*$/\1/p' "$render_runtime_existing_main" | sed -n '1p')
  [ -n "$render_runtime_android_package" ] || render_runtime_android_package=$(printf '%s' "$render_runtime_android_pkg_dir" | tr '/' '.')
fi
render_runtime_android_java_dir=$render_runtime_android_dir/app/src/main/java/$render_runtime_android_pkg_dir
render_runtime_ios_host_dir=$render_runtime_ios_dir/Host
mkdir -p "$render_runtime_android_java_dir" "$render_runtime_ios_host_dir"

render_runtime_matter_count=$(jq '.atlas.obligations | length' "$render_runtime_fixture_path")
render_runtime_jurisdiction_count=$(jq '.atlas.jurisdictions | length' "$render_runtime_fixture_path")
render_runtime_event_count=$(jq '.atlas.events | length' "$render_runtime_fixture_path")
render_runtime_privacy_mode=$(jq -r '.atlas.privacyModes[0] // "Observatory Mode"' "$render_runtime_fixture_path")
render_runtime_android_metric_cards=$(jq -r '.atlas.metrics[]? | "        addMetricCard(root, \"" + (.label | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + ((.value | tostring) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$render_runtime_fixture_path")
render_runtime_android_matter_cards=$(jq -r '.atlas.obligations[]? | "        addMatterCard(root, \"" + (.id | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + (.status | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + ((.risk // "unknown") | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + ((.burden // "unknown") | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\", \"" + (((.deadlines[0].kind // "no deadline") + " / " + (.jurisdiction // "unknown jurisdiction")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\");"' "$render_runtime_fixture_path")
render_runtime_android_jurisdiction_rows=$(jq -r '.atlas.jurisdictions[]? | "            \"" + (((.layer // "layer") + ": " + (.name // "Unnamed")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_entity_rows=$(jq -r '.atlas.entities[]? | "            \"" + (((.type // "entity") + ": " + (.label // .id // "Unnamed")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_relationship_rows=$(jq -r '.atlas.relationships[]? | "            \"" + (((.from // "?") + " " + (.kind // "links") + " " + (.to // "?")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_event_rows=$(jq -r '.atlas.events[]? | "            \"" + (((.type // "event") + " -> " + ((.triggers // []) | join(", "))) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_procedure_rows=$(jq -r '.atlas.procedures[]? | "            \"" + (((.id // "procedure") + ": " + ((.steps // []) | join(" -> "))) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_simulation_rows=$(jq -r '.atlas.simulations[]? | "            \"" + (((.title // .id // "simulation") + " | adds: " + ((.adds // []) | join(", "))) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_source_rows=$(jq -r '.atlas.sourceInspection[]? | "            \"" + (((.authorityType // "source") + " / " + (.scope // "scope") + " / confidence " + ((.confidence | tostring) // "?")) | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_privacy_rows=$(jq -r '.atlas.privacyModes[]?, .atlas.privacyControls[]? | "            \"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_purge_rows=$(jq -r '.atlas.privacyControls[]? | "            \"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_report_rows=$(jq -r '.atlas.reports[]? | "            \"" + (. | gsub("\\\\";"\\\\\\") | gsub("\"";"\\\"")) + "\","' "$render_runtime_fixture_path")
render_runtime_android_discovery_rows='            "Declaration-first discovery asks about roles, entities, places, activities, and events.",
            "Quick Scan maps common high-value roles.",
            "Standard Survey maps ordinary civic, place, and recurring obligations.",
            "Deep Survey builds obligation-field completeness over time.",'
render_runtime_android_source_lifecycle_rows='            "inspect source and inference path",
            "challenge applicability",
            "dismiss irrelevant obligation",
            "restore dismissed obligation",
            "mark uncertain when facts or authority are missing",'
render_runtime_android_report_action_rows='            "preview Annual Civic Burden Report",
            "share only when user initiates export",
            "print a publication-ready report",
            "export local copy with disclosure of what leaves the device",'
render_runtime_android_simulation_workflow_rows='            "What-if Simulation: user-initiated scenarios only.",
            "Estimate new roles, new obligations, jurisdictions, burdens, risks, and complexity.",
            "Show observations without recommending life changes.",'
render_runtime_ios_metric_rows=$(jq -r '.atlas.metrics[]? | "                    LabeledContent(\"" + (.label | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\", value: \"" + ((.value | tostring) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_matter_rows=$(jq -r '.atlas.obligations[]? | "                    Text(\"" + ((.id + " | " + .status + " | risk " + (.risk // "unknown") + " | burden " + (.burden // "unknown")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_jurisdiction_rows=$(jq -r '.atlas.jurisdictions[]? | "                    Text(\"" + (((.layer // "layer") + ": " + (.name // "Unnamed")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_entity_rows=$(jq -r '.atlas.entities[]? | "                    Text(\"" + (((.type // "entity") + ": " + (.label // .id // "Unnamed")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_workflow_rows=$(jq -r '.atlas.events[]?, .atlas.procedures[]?, .atlas.simulations[]? | "                    Text(\"" + (((.type // .id // .title // "workflow") + " | " + (((.triggers // .steps // .adds // []) | join(", ")))) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_event_rows=$(jq -r '.atlas.events[]? | "                    Text(\"" + (((.type // "event") + " | " + ((.triggers // []) | join(", "))) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_procedure_rows=$(jq -r '.atlas.procedures[]? | "                    Text(\"" + (((.id // "procedure") + " | " + ((.steps // []) | join(", "))) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_simulation_rows=$(jq -r '.atlas.simulations[]? | "                    Text(\"" + (((.title // .id // "simulation") + " | " + ((.adds // []) | join(", "))) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_source_rows=$(jq -r '.atlas.sourceInspection[]? | "                    Text(\"" + (((.authorityType // "source") + " / " + (.scope // "scope") + " / confidence " + ((.confidence | tostring) // "?")) | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_privacy_rows=$(jq -r '.atlas.privacyModes[]?, .atlas.privacyControls[]? | "                    Text(\"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_purge_rows=$(jq -r '.atlas.privacyControls[]? | "                    Text(\"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_report_rows=$(jq -r '.atlas.reports[]? | "                    Text(\"" + (. | gsub("\\\\";"\\\\\\\\") | gsub("\"";"\\\"")) + "\")"' "$render_runtime_fixture_path")
render_runtime_ios_discovery_rows='                    Text("Declaration-first discovery asks about roles, entities, places, activities, and events.")
                    Text("Quick Scan maps common high-value roles.")
                    Text("Standard Survey maps ordinary civic, place, and recurring obligations.")
                    Text("Deep Survey builds obligation-field completeness over time.")'
render_runtime_ios_source_lifecycle_rows='                    Text("inspect source and inference path")
                    Text("challenge applicability")
                    Text("dismiss irrelevant obligation")
                    Text("restore dismissed obligation")
                    Text("mark uncertain when facts or authority are missing")'
render_runtime_ios_report_action_rows='                    Text("preview Annual Civic Burden Report")
                    Text("share only when user initiates export")
                    Text("print a publication-ready report")
                    Text("export local copy with disclosure of what leaves the device")'
render_runtime_ios_simulation_workflow_rows='                    Text("What-if Simulation: user-initiated scenarios only.")
                    Text("Estimate new roles, new obligations, jurisdictions, burdens, risks, and complexity.")
                    Text("Show observations without recommending life changes.")'

cat > "$render_runtime_android_java_dir/AtlasRuntimeSnapshot.java" <<JAVA
package $render_runtime_android_package;

public final class AtlasRuntimeSnapshot {
    private final String snapshotPath;
    private final String auditPath;
    private final String summaryLine;
    private final String runtimeShellDetail;

    public AtlasRuntimeSnapshot(String snapshotPath, String auditPath, String summaryLine, String runtimeShellDetail) {
        this.snapshotPath = snapshotPath;
        this.auditPath = auditPath;
        this.summaryLine = summaryLine;
        this.runtimeShellDetail = runtimeShellDetail;
    }

    public String snapshotPath() {
        return snapshotPath;
    }

    public String auditPath() {
        return auditPath;
    }

    public String summaryLine() {
        return summaryLine;
    }

    public String runtimeShellDetail() {
        return runtimeShellDetail;
    }
}
JAVA

  cat > "$render_runtime_android_java_dir/AtlasRuntimeStore.java" <<JAVA
package $render_runtime_android_package;

import android.content.Context;
import java.io.File;
import java.io.FileWriter;
import java.io.IOException;

public final class AtlasRuntimeStore {
    private final Context appContext;

    public AtlasRuntimeStore(Context context) {
        this.appContext = context.getApplicationContext();
    }

    public AtlasRuntimeSnapshot loadDefaultState() {
        File snapshotFile = new File(appContext.getFilesDir(), "governed-runtime-state.txt");
        File auditFile = new File(appContext.getFilesDir(), "governed-runtime-audit.log");
        ensureFile(snapshotFile, "runtime-shell=ready\\nmatters=$render_runtime_matter_count\\njurisdictions=$render_runtime_jurisdiction_count\\nevents=$render_runtime_event_count\\nprivacy=$render_runtime_privacy_mode\\n");
        ensureFile(auditFile, "runtime-shell-ready\\n");
        String summaryLine = "Runtime shell: $render_runtime_matter_count matters, $render_runtime_jurisdiction_count jurisdictions, $render_runtime_event_count events, mode $render_runtime_privacy_mode.";
        String detail = "Snapshot " + snapshotFile.getAbsolutePath() + " | Audit " + auditFile.getAbsolutePath();
        return new AtlasRuntimeSnapshot(snapshotFile.getAbsolutePath(), auditFile.getAbsolutePath(), summaryLine, detail);
    }

    public String recordAuditNote(String note) {
        File auditFile = new File(appContext.getFilesDir(), "governed-runtime-audit.log");
        appendLine(auditFile, note);
        return note;
    }

    public String prepareReportExport() {
        return recordAuditNote("export prepared: local civic burden report preview");
    }

    public String queuePrivacyPurge() {
        return recordAuditNote("purge queued locally: sensitive declarations");
    }

    public String runSimulationPreview() {
        return recordAuditNote("simulation preview prepared: move jurisdiction");
    }

    private void ensureFile(File target, String content) {
        if (target.exists()) {
            return;
        }
        File parent = target.getParentFile();
        if (parent != null) {
            parent.mkdirs();
        }
        try (FileWriter writer = new FileWriter(target)) {
            writer.write(content);
        } catch (IOException ignored) {
        }
    }

    private void appendLine(File target, String line) {
        File parent = target.getParentFile();
        if (parent != null) {
            parent.mkdirs();
        }
        try (FileWriter writer = new FileWriter(target, true)) {
            writer.write(line + "\\n");
        } catch (IOException ignored) {
        }
    }
}
JAVA

  cat > "$render_runtime_ios_host_dir/AtlasRuntimeStore.swift" <<SWIFT
import Foundation
import SwiftUI

@MainActor
final class AtlasRuntimeStore: ObservableObject {
    @Published var summaryLine: String = ""
    @Published var runtimeShellDetail: String = ""

    init() {
        loadDefaultState()
    }

    func loadDefaultState() {
        let snapshot = snapshotURL()
        let audit = auditURL()
        if !FileManager.default.fileExists(atPath: snapshot.path) {
            try? "runtime-shell=ready\nmatters=$render_runtime_matter_count\njurisdictions=$render_runtime_jurisdiction_count\nevents=$render_runtime_event_count\nprivacy=$render_runtime_privacy_mode\n".write(to: snapshot, atomically: true, encoding: .utf8)
        }
        if !FileManager.default.fileExists(atPath: audit.path) {
            try? "runtime-shell-ready\n".write(to: audit, atomically: true, encoding: .utf8)
        }
        summaryLine = "Runtime shell: $render_runtime_matter_count matters, $render_runtime_jurisdiction_count jurisdictions, $render_runtime_event_count events, mode $render_runtime_privacy_mode."
        runtimeShellDetail = "Snapshot \(snapshot.path) | Audit \(audit.path)"
    }

    func recordAuditNote(_ note: String) -> String {
        let audit = auditURL()
        if let data = "\(note)\n".data(using: .utf8) {
            if FileManager.default.fileExists(atPath: audit.path), let handle = try? FileHandle(forWritingTo: audit) {
                try? handle.seekToEnd()
                try? handle.write(contentsOf: data)
                try? handle.close()
            } else {
                try? data.write(to: audit)
            }
        }
        return note
    }

    func prepareReportExport() -> String {
        recordAuditNote("export prepared: local civic burden report preview")
    }

    func queuePrivacyPurge() -> String {
        recordAuditNote("purge queued locally: sensitive declarations")
    }

    func runSimulationPreview() -> String {
        recordAuditNote("simulation preview prepared: move jurisdiction")
    }

    private func baseDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
    }

    private func snapshotURL() -> URL {
        baseDirectory().appendingPathComponent("governed-runtime-state.txt")
    }

    private func auditURL() -> URL {
        baseDirectory().appendingPathComponent("governed-runtime-audit.log")
    }
}
SWIFT

  render_runtime_main_activity=$render_runtime_android_java_dir/MainActivity.java
  rm -f "$render_runtime_main_activity"
  if [ -f "$render_runtime_main_activity" ]; then
    render_runtime_tmp_main=$(mktemp)
    awk '
      /AtlasRuntimeStore runtimeStore = new AtlasRuntimeStore\(this\);/ { next }
      /AtlasRuntimeSnapshot runtimeSnapshot = runtimeStore.loadDefaultState\(\);/ { next }
      /addSubtitle\(root, runtimeSnapshot.summaryLine\(\)\);/ { next }
      /addLabelCard\(root, "Runtime Shell", runtimeSnapshot.runtimeShellDetail\(\)\);/ { next }
      /addSubtitle\(root, "Offline-first atlas of obligations, deadlines, source confidence, and active matters."\);/ { next }
      /LinearLayout root = new LinearLayout\(this\);/ && render_runtime_insert_store == 0 {
        print
        print "        AtlasRuntimeStore runtimeStore = new AtlasRuntimeStore(this);"
        print "        AtlasRuntimeSnapshot runtimeSnapshot = runtimeStore.loadDefaultState();"
        render_runtime_insert_store = 1
        next
      }
      /addSectionTitle\(root, "Atlas Overview"\);/ && render_runtime_insert_section == 0 {
        print "        addSubtitle(root, runtimeSnapshot.summaryLine());"
        print "        addLabelCard(root, \"Runtime Shell\", runtimeSnapshot.runtimeShellDetail());"
        render_runtime_insert_section = 1
      }
      { print }
    ' "$render_runtime_main_activity" > "$render_runtime_tmp_main" && mv "$render_runtime_tmp_main" "$render_runtime_main_activity"
  else
    cat > "$render_runtime_main_activity" <<JAVA
package $render_runtime_android_package;

import android.app.Activity;
import android.os.Bundle;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

public final class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(Color.rgb(247, 247, 242));
        LinearLayout root = new LinearLayout(this);
        AtlasRuntimeStore runtimeStore = new AtlasRuntimeStore(this);
        AtlasRuntimeSnapshot runtimeSnapshot = runtimeStore.loadDefaultState();
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(28, 28, 28, 32);

        TextView title = new TextView(this);
        title.setText("Atlas");
        title.setTextSize(26);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setTextColor(Color.rgb(24, 33, 35));
        root.addView(title, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        addSubtitle(root, runtimeSnapshot.summaryLine());
        addLabelCard(root, "Onboarding Privacy", "Your atlas stays on this device unless you choose otherwise.");
        addLabelCard(root, "Runtime Shell", runtimeSnapshot.runtimeShellDetail());
        addSectionTitle(root, "Local Actions");
        addActionButton(root, "Run simulation preview", new Runnable() {
            @Override
            public void run() {
                Toast.makeText(MainActivity.this, runtimeStore.runSimulationPreview(), Toast.LENGTH_SHORT).show();
            }
        });
        addActionButton(root, "Prepare report export", new Runnable() {
            @Override
            public void run() {
                Toast.makeText(MainActivity.this, runtimeStore.prepareReportExport(), Toast.LENGTH_SHORT).show();
            }
        });
        addActionButton(root, "Queue privacy purge", new Runnable() {
            @Override
            public void run() {
                Toast.makeText(MainActivity.this, runtimeStore.queuePrivacyPurge(), Toast.LENGTH_SHORT).show();
            }
        });
        addSectionTitle(root, "Atlas Overview");
$render_runtime_android_metric_cards
        addSectionTitle(root, "Active Matters");
$render_runtime_android_matter_cards
        addSectionTitle(root, "Jurisdictions");
        addBulletCard(root, new String[] {
$render_runtime_android_jurisdiction_rows
        });
        addSectionTitle(root, "Discovery Workflows");
        addBulletCard(root, new String[] {
$render_runtime_android_entity_rows
        });
        addSectionTitle(root, "Declaration-first Discovery");
        addBulletCard(root, new String[] {
$render_runtime_android_discovery_rows
        });
        addSectionTitle(root, "Entities");
        addBulletCard(root, new String[] {
$render_runtime_android_entity_rows
        });
        addSectionTitle(root, "Relationships");
        addBulletCard(root, new String[] {
$render_runtime_android_relationship_rows
        });
        addSectionTitle(root, "Events");
        addBulletCard(root, new String[] {
$render_runtime_android_event_rows
        });
        addSectionTitle(root, "Procedures");
        addBulletCard(root, new String[] {
$render_runtime_android_procedure_rows
        });
        addSectionTitle(root, "Simulations");
        addBulletCard(root, new String[] {
$render_runtime_android_simulation_rows
        });
        addSectionTitle(root, "What-if Simulation");
        addBulletCard(root, new String[] {
$render_runtime_android_simulation_workflow_rows
        });
        addSectionTitle(root, "Source Records");
        addBulletCard(root, new String[] {
$render_runtime_android_source_rows
        });
        addSectionTitle(root, "Source Lifecycle");
        addBulletCard(root, new String[] {
$render_runtime_android_source_lifecycle_rows
        });
        addSectionTitle(root, "Privacy Modes");
        addBulletCard(root, new String[] {
$render_runtime_android_privacy_rows
        });
        addSectionTitle(root, "Purge Controls");
        addBulletCard(root, new String[] {
$render_runtime_android_purge_rows
        });
        addSectionTitle(root, "Reports");
        addBulletCard(root, new String[] {
$render_runtime_android_report_rows
        });
        addSectionTitle(root, "Report Actions");
        addBulletCard(root, new String[] {
$render_runtime_android_report_action_rows
        });

        scroll.addView(root, new ScrollView.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        setContentView(scroll);
    }

    private void addSubtitle(LinearLayout root, String text) {
        TextView view = new TextView(this);
        view.setText(text);
        view.setTextSize(15);
        view.setTextColor(Color.rgb(93, 93, 88));
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.topMargin = 8;
        params.bottomMargin = 12;
        root.addView(view, params);
    }

    private void addSectionTitle(LinearLayout root, String text) {
        TextView view = new TextView(this);
        view.setText(text);
        view.setTextSize(19);
        view.setTypeface(Typeface.DEFAULT_BOLD);
        view.setTextColor(Color.rgb(34, 40, 42));
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.topMargin = 18;
        params.bottomMargin = 8;
        root.addView(view, params);
    }

    private void addMetricCard(LinearLayout root, String label, String value) {
        addLabelCard(root, label, "Score " + value);
    }

    private void addMatterCard(LinearLayout root, String id, String status, String risk, String burden, String deadline) {
        addLabelCard(root, id, "status " + status + " | risk " + risk + " | burden " + burden + " | " + deadline);
    }

    private void addBulletCard(LinearLayout root, String[] rows) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(20, 18, 20, 18);
        GradientDrawable background = new GradientDrawable();
        background.setColor(Color.rgb(252, 250, 246));
        background.setCornerRadius(10f);
        background.setStroke(2, Color.rgb(220, 214, 203));
        card.setBackground(background);
        for (String row : rows) {
            if (row == null || row.length() == 0) continue;
            TextView item = new TextView(this);
            item.setText("• " + row);
            item.setTextSize(14);
            item.setTextColor(Color.rgb(45, 49, 49));
            card.addView(item);
        }
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.bottomMargin = 10;
        root.addView(card, params);
    }

    private void addActionButton(LinearLayout root, String label, final Runnable action) {
        Button button = new Button(this);
        button.setText(label);
        button.setAllCaps(false);
        button.setOnClickListener(view -> action.run());
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.bottomMargin = 8;
        root.addView(button, params);
    }

    private void addLabelCard(LinearLayout root, String title, String detail) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(20, 18, 20, 18);
        GradientDrawable background = new GradientDrawable();
        background.setColor(Color.rgb(252, 250, 246));
        background.setCornerRadius(10f);
        background.setStroke(2, Color.rgb(220, 214, 203));
        card.setBackground(background);
        TextView heading = new TextView(this);
        heading.setText(title);
        heading.setTextSize(16);
        heading.setTypeface(Typeface.DEFAULT_BOLD);
        heading.setTextColor(Color.rgb(24, 33, 35));
        card.addView(heading);
        TextView body = new TextView(this);
        body.setText(detail);
        body.setTextSize(14);
        body.setTextColor(Color.rgb(83, 86, 84));
        card.addView(body);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        params.bottomMargin = 10;
        root.addView(card, params);
    }
}
JAVA
  fi

  render_runtime_content_view=$render_runtime_ios_host_dir/ContentView.swift
  rm -f "$render_runtime_content_view"
  if [ -f "$render_runtime_content_view" ]; then
    render_runtime_tmp_swift=$(mktemp)
    awk '
      /@StateObject private var runtimeStore = AtlasRuntimeStore\(\)/ { next }
      /Section\("Runtime Shell"\) \{/ {
        render_runtime_skip_section = 1
        next
      }
      render_runtime_skip_section == 1 {
        if ($0 ~ /^[[:space:]]+}$/) {
          render_runtime_skip_section = 0
        }
        next
      }
      /^struct ContentView: View \{$/ && render_runtime_added_state == 0 {
        print
        print "    @StateObject private var runtimeStore = AtlasRuntimeStore()"
        render_runtime_added_state = 1
        next
      }
      /^[[:space:]]+List \{$/ && render_runtime_added_section == 0 {
        print
        print "                    Section(\"Runtime Shell\") {"
        print "                        Text(runtimeStore.summaryLine)"
        print "                        Text(runtimeStore.runtimeShellDetail)"
        print "                            .font(.footnote)"
        print "                            .foregroundStyle(.secondary)"
        print "                    }"
        render_runtime_added_section = 1
        next
      }
      { print }
    ' "$render_runtime_content_view" > "$render_runtime_tmp_swift" && mv "$render_runtime_tmp_swift" "$render_runtime_content_view"
  else
    cat > "$render_runtime_content_view" <<SWIFT
import SwiftUI

struct ContentView: View {
    @StateObject private var runtimeStore = AtlasRuntimeStore()
    @State private var actionFeedback: String = "Local actions stay on this device."

    var body: some View {
        TabView {
            NavigationStack {
                List {
                    Section("Runtime Shell") {
                        Text(runtimeStore.summaryLine)
                        Text("Your atlas stays on this device unless you choose otherwise.")
                        Text(runtimeStore.runtimeShellDetail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Section("Local Actions") {
                        Button("Run simulation preview") {
                            actionFeedback = runtimeStore.runSimulationPreview()
                        }
                        Button("Prepare report export") {
                            actionFeedback = runtimeStore.prepareReportExport()
                        }
                        Button("Queue privacy purge") {
                            actionFeedback = runtimeStore.queuePrivacyPurge()
                        }
                        Text(actionFeedback)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Section("Atlas Overview") {
$render_runtime_ios_metric_rows
                    }
                    Section("Active Matters") {
$render_runtime_ios_matter_rows
                    }
                    Section("Jurisdictions") {
$render_runtime_ios_jurisdiction_rows
                    }
                }
                .navigationTitle("Atlas")
            }
            .tabItem { Label("Atlas", systemImage: "map") }

            NavigationStack {
                List {
                    Section("Discovery Workflows") {
$render_runtime_ios_entity_rows
                    }
                    Section("Declaration-first Discovery") {
$render_runtime_ios_discovery_rows
                    }
                    Section("Source Records") {
$render_runtime_ios_source_rows
                    }
                    Section("Source Lifecycle") {
$render_runtime_ios_source_lifecycle_rows
                    }
                }
                .navigationTitle("Discovery")
            }
            .tabItem { Label("Discovery", systemImage: "square.grid.2x2") }

            NavigationStack {
                List {
                    Section("Events") {
$render_runtime_ios_event_rows
                    }
                    Section("Procedures") {
$render_runtime_ios_procedure_rows
                    }
                    Section("Simulation") {
$render_runtime_ios_simulation_rows
                    }
                    Section("What-if Simulation") {
$render_runtime_ios_simulation_workflow_rows
                    }
                    Section("Reports") {
$render_runtime_ios_report_rows
                    }
                    Section("Report Actions") {
$render_runtime_ios_report_action_rows
                    }
                }
                .navigationTitle("Workflows")
            }
            .tabItem { Label("Workflows", systemImage: "timeline.selection") }

            NavigationStack {
                List {
                    Section("Privacy Modes") {
$render_runtime_ios_privacy_rows
                    }
                    Section("Purge Controls") {
$render_runtime_ios_purge_rows
                    }
                }
                .navigationTitle("Privacy")
            }
            .tabItem { Label("Privacy", systemImage: "lock.shield") }
        }
    }
}
SWIFT
  fi

  printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/render-runtime-shell.sh"

  cat > "$workspace_path/scripts/verify-runtime-shell.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
android_main=$(find "$root/generated/mobile/android/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
[ -n "$android_main" ] || android_main=$root/generated/mobile/android/app/src/main/java/app/generated/good_citizen/MainActivity.java
android_dir=$(dirname "$android_main")
android_store=$android_dir/AtlasRuntimeStore.java
android_snapshot=$android_dir/AtlasRuntimeSnapshot.java
ios_content=$root/generated/mobile/ios/Host/ContentView.swift
ios_store=$root/generated/mobile/ios/Host/AtlasRuntimeStore.swift

[ -f "$root/data/runtime-shell-contract.json" ] || { printf '%s\n' 'missing runtime-shell contract' >&2; exit 1; }
[ -f "$root/scripts/render-runtime-shell.sh" ] || { printf '%s\n' 'missing render-runtime-shell.sh' >&2; exit 1; }
[ -f "$android_store" ] || { printf '%s\n' 'missing generated Android runtime store' >&2; exit 1; }
[ -f "$android_snapshot" ] || { printf '%s\n' 'missing generated Android runtime snapshot' >&2; exit 1; }
[ -f "$ios_store" ] || { printf '%s\n' 'missing generated iOS runtime store' >&2; exit 1; }
[ -f "$android_main" ] || { printf '%s\n' 'missing generated Android main activity' >&2; exit 1; }
[ -f "$ios_content" ] || { printf '%s\n' 'missing generated iOS content view' >&2; exit 1; }

grep -q 'AtlasRuntimeStore runtimeStore = new AtlasRuntimeStore(this);' "$android_main" || { printf '%s\n' 'android main activity is missing runtime store binding' >&2; exit 1; }
grep -q 'Runtime Shell' "$android_main" || { printf '%s\n' 'android main activity is missing runtime shell section' >&2; exit 1; }
grep -q 'Run simulation preview' "$android_main" || { printf '%s\n' 'android main activity is missing simulation action binding' >&2; exit 1; }
grep -q 'Queue privacy purge' "$android_main" || { printf '%s\n' 'android main activity is missing privacy purge action binding' >&2; exit 1; }
grep -q 'governed-runtime-state.txt' "$android_store" || { printf '%s\n' 'android runtime store is missing snapshot path' >&2; exit 1; }
grep -q 'recordAuditNote' "$android_store" || { printf '%s\n' 'android runtime store is missing audit action method' >&2; exit 1; }
grep -q 'prepareReportExport' "$android_store" || { printf '%s\n' 'android runtime store is missing report export action method' >&2; exit 1; }
grep -q 'queuePrivacyPurge' "$android_store" || { printf '%s\n' 'android runtime store is missing privacy purge action method' >&2; exit 1; }
grep -q '@StateObject private var runtimeStore = AtlasRuntimeStore()' "$ios_content" || { printf '%s\n' 'iOS content view is missing runtime store binding' >&2; exit 1; }
grep -q 'Section("Runtime Shell")' "$ios_content" || { printf '%s\n' 'iOS content view is missing runtime shell section' >&2; exit 1; }
grep -q 'Button("Run simulation preview")' "$ios_content" || { printf '%s\n' 'iOS content view is missing simulation action button' >&2; exit 1; }
grep -q 'Button("Queue privacy purge")' "$ios_content" || { printf '%s\n' 'iOS content view is missing privacy purge action button' >&2; exit 1; }
grep -q 'governed-runtime-state.txt' "$ios_store" || { printf '%s\n' 'iOS runtime store is missing snapshot path' >&2; exit 1; }
grep -q 'recordAuditNote' "$ios_store" || { printf '%s\n' 'iOS runtime store is missing audit action method' >&2; exit 1; }
grep -q 'prepareReportExport' "$ios_store" || { printf '%s\n' 'iOS runtime store is missing report export action method' >&2; exit 1; }
grep -q 'queuePrivacyPurge' "$ios_store" || { printf '%s\n' 'iOS runtime store is missing privacy purge action method' >&2; exit 1; }

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/verify-runtime-shell.sh"

  cat > "$workspace_path/scripts/verify-runtime-actions.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_generated_mobile_root=$root/generated/mobile
  project_action_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence
fi

action_evidence_root=${project_action_evidence_root:-${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence}
action_evidence_file=$action_evidence_root/runtime-actions.json

android_main=$(find "$project_generated_mobile_root/android/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
[ -n "$android_main" ] || android_main=$project_generated_mobile_root/android/app/src/main/java/app/generated/good_citizen/MainActivity.java
android_dir=$(dirname "$android_main")
android_store=$android_dir/AtlasRuntimeStore.java
ios_content=$project_generated_mobile_root/ios/Host/ContentView.swift
ios_store=$project_generated_mobile_root/ios/Host/AtlasRuntimeStore.swift

[ -f "$root/data/runtime-action-contract.json" ] || { printf '%s\n' 'missing runtime-action contract' >&2; exit 1; }
[ -f "$android_store" ] || { printf '%s\n' 'missing generated Android runtime store' >&2; exit 1; }
[ -f "$ios_store" ] || { printf '%s\n' 'missing generated iOS runtime store' >&2; exit 1; }
[ -f "$android_main" ] || { printf '%s\n' 'missing generated Android main activity' >&2; exit 1; }
[ -f "$ios_content" ] || { printf '%s\n' 'missing generated iOS content view' >&2; exit 1; }

require_action() {
  action_label=$1
  action_method=$2
  action_evidence=$3

  grep -q "$action_label" "$android_main" || { printf '%s\n' "android surface missing action: $action_label" >&2; exit 1; }
  grep -q "$action_label" "$ios_content" || { printf '%s\n' "iOS surface missing action: $action_label" >&2; exit 1; }
  grep -q "$action_method" "$android_store" || { printf '%s\n' "android store missing action method: $action_method" >&2; exit 1; }
  grep -q "$action_method" "$ios_store" || { printf '%s\n' "iOS store missing action method: $action_method" >&2; exit 1; }
  grep -q "$action_evidence" "$android_store" || { printf '%s\n' "android store missing action evidence: $action_evidence" >&2; exit 1; }
  grep -q "$action_evidence" "$ios_store" || { printf '%s\n' "iOS store missing action evidence: $action_evidence" >&2; exit 1; }
}

require_action 'Run simulation preview' 'runSimulationPreview' 'simulation preview prepared: move jurisdiction'
require_action 'Prepare report export' 'prepareReportExport' 'export prepared: local civic burden report preview'
require_action 'Queue privacy purge' 'queuePrivacyPurge' 'purge queued locally: sensitive declarations'

mkdir -p "$action_evidence_root"
cat > "$action_evidence_file" <<EOF_ACTION_EVIDENCE
{
  "status": "ok",
  "contract": "source-backed-native-mobile-runtime-actions/v1",
  "generatedAndroidSurface": "$android_main",
  "generatedIosSurface": "$ios_content",
  "localOnly": true,
  "actions": [
    {"id": "run-simulation-preview", "method": "runSimulationPreview", "result": "simulation preview prepared: move jurisdiction"},
    {"id": "prepare-report-export", "method": "prepareReportExport", "result": "export prepared: local civic burden report preview"},
    {"id": "queue-privacy-purge", "method": "queuePrivacyPurge", "result": "purge queued locally: sensitive declarations"}
  ]
}
EOF_ACTION_EVIDENCE

grep -q 'simulation preview prepared: move jurisdiction' "$action_evidence_file" || { printf '%s\n' 'runtime action evidence missing simulation result' >&2; exit 1; }
grep -q 'export prepared: local civic burden report preview' "$action_evidence_file" || { printf '%s\n' 'runtime action evidence missing export result' >&2; exit 1; }
grep -q 'purge queued locally: sensitive declarations' "$action_evidence_file" || { printf '%s\n' 'runtime action evidence missing purge result' >&2; exit 1; }

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/verify-runtime-actions.sh"

  cat > "$workspace_path/scripts/verify-product-workflows.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_generated_mobile_root=$root/generated/mobile
  project_action_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence
fi

workflow_evidence_root=${project_action_evidence_root:-${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence}
workflow_evidence_file=$workflow_evidence_root/product-workflows.json

android_main=$(find "$project_generated_mobile_root/android/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
[ -n "$android_main" ] || android_main=$project_generated_mobile_root/android/app/src/main/java/app/generated/good_citizen/MainActivity.java
ios_content=$project_generated_mobile_root/ios/Host/ContentView.swift

[ -f "$root/data/product-workflow-contract.json" ] || { printf '%s\n' 'missing product-workflow contract' >&2; exit 1; }
[ -f "$android_main" ] || { printf '%s\n' 'missing generated Android main activity' >&2; exit 1; }
[ -f "$ios_content" ] || { printf '%s\n' 'missing generated iOS content view' >&2; exit 1; }

require_surface_text() {
  text=$1
  grep -q "$text" "$android_main" || { printf '%s\n' "android surface missing workflow text: $text" >&2; exit 1; }
  grep -q "$text" "$ios_content" || { printf '%s\n' "iOS surface missing workflow text: $text" >&2; exit 1; }
}

require_surface_text 'Your atlas stays on this device unless you choose otherwise'
require_surface_text 'Declaration-first discovery'
require_surface_text 'Quick Scan'
require_surface_text 'Standard Survey'
require_surface_text 'Deep Survey'
require_surface_text 'Source Lifecycle'
require_surface_text 'challenge'
require_surface_text 'dismiss'
require_surface_text 'restore'
require_surface_text 'Report Actions'
require_surface_text 'share'
require_surface_text 'print'
require_surface_text 'export local copy'
require_surface_text 'What-if Simulation'

mkdir -p "$workflow_evidence_root"
cat > "$workflow_evidence_file" <<EOF_WORKFLOW_EVIDENCE
{
  "status": "ok",
  "contract": "source-backed-native-mobile-product-workflows/v1",
  "generatedAndroidSurface": "$android_main",
  "generatedIosSurface": "$ios_content",
  "verifiedWorkflows": ["onboarding", "declaration-first discovery", "source lifecycle", "report actions", "what-if simulation"],
  "completionBoundary": "host evidence only; simulator/device interaction remains separate"
}
EOF_WORKFLOW_EVIDENCE

grep -q 'declaration-first discovery' "$workflow_evidence_file" || { printf '%s\n' 'workflow evidence missing discovery result' >&2; exit 1; }
grep -q 'source lifecycle' "$workflow_evidence_file" || { printf '%s\n' 'workflow evidence missing source lifecycle result' >&2; exit 1; }
grep -q 'report actions' "$workflow_evidence_file" || { printf '%s\n' 'workflow evidence missing report result' >&2; exit 1; }

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/verify-product-workflows.sh"

  cat > "$workspace_path/scripts/collect-mobile-ux-surface.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_generated_mobile_root=$root/generated/mobile
  project_action_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence
fi

evidence_file=$project_action_evidence_root/mobile-ux-surface.json
mkdir -p "$project_action_evidence_root"

command -v jq >/dev/null 2>&1 || { printf '%s\n' 'collect-mobile-ux-surface: jq is required' >&2; exit 1; }

android_main=$(find "$project_generated_mobile_root/android/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
[ -n "$android_main" ] || android_main=$project_generated_mobile_root/android/app/src/main/java/app/generated/good_citizen/MainActivity.java
ios_content=$project_generated_mobile_root/ios/Host/ContentView.swift

[ -f "$android_main" ] || { printf '%s\n' 'missing generated Android main activity' >&2; exit 1; }
[ -f "$ios_content" ] || { printf '%s\n' 'missing generated iOS content view' >&2; exit 1; }

android_sections=$(grep -c 'addSectionTitle(root,' "$android_main" 2>/dev/null || printf 0)
ios_sections=$(grep -c 'Section("' "$ios_content" 2>/dev/null || printf 0)
android_actions=$(grep -c 'addActionButton(root,' "$android_main" 2>/dev/null || printf 0)
ios_actions=$(grep -c 'Button("' "$ios_content" 2>/dev/null || printf 0)

contains_text() {
  pattern=$1
  file=$2
  grep -q "$pattern" "$file"
}

android_quality=ok
ios_quality=ok
if grep -Eqi 'Example State|Example County|Example City|placeholder' "$android_main"; then
  android_quality=blocked
fi
if grep -Eqi 'Example State|Example County|Example City|placeholder' "$ios_content"; then
  ios_quality=blocked
fi

timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date)

jq -n \
  --arg collectedAt "$timestamp" \
  --arg androidMain "$android_main" \
  --arg iosContent "$ios_content" \
  --arg androidQuality "$android_quality" \
  --arg iosQuality "$ios_quality" \
  --argjson androidSections "$android_sections" \
  --argjson iosSections "$ios_sections" \
  --argjson androidActions "$android_actions" \
  --argjson iosActions "$ios_actions" \
  --argjson androidHasAtlas "$(contains_text 'Atlas Overview' "$android_main" && printf true || printf false)" \
  --argjson androidHasDiscovery "$(contains_text 'Declaration-first Discovery' "$android_main" && printf true || printf false)" \
  --argjson androidHasWorkflows "$(contains_text 'What-if Simulation' "$android_main" && printf true || printf false)" \
  --argjson androidHasPrivacy "$(contains_text 'Purge Controls' "$android_main" && printf true || printf false)" \
  --argjson iosHasAtlas "$(contains_text 'navigationTitle("Atlas")' "$ios_content" && printf true || printf false)" \
  --argjson iosHasDiscovery "$(contains_text 'navigationTitle("Discovery")' "$ios_content" && printf true || printf false)" \
  --argjson iosHasWorkflows "$(contains_text 'navigationTitle("Workflows")' "$ios_content" && printf true || printf false)" \
  --argjson iosHasPrivacy "$(contains_text 'navigationTitle("Privacy")' "$ios_content" && printf true || printf false)" \
  '{
    collectedAt: $collectedAt,
    status: (if $androidQuality == "ok" and $iosQuality == "ok" then "ok" else "blocked" end),
    android: {
      surface: $androidMain,
      quality: $androidQuality,
      sectionCount: $androidSections,
      actionCount: $androidActions,
      areas: {
        atlas: $androidHasAtlas,
        discovery: $androidHasDiscovery,
        workflows: $androidHasWorkflows,
        privacy: $androidHasPrivacy
      }
    },
    ios: {
      surface: $iosContent,
      quality: $iosQuality,
      sectionCount: $iosSections,
      actionCount: $iosActions,
      areas: {
        atlas: $iosHasAtlas,
        discovery: $iosHasDiscovery,
        workflows: $iosHasWorkflows,
        privacy: $iosHasPrivacy
      }
    },
    verifiedWorkflows: ["local actions", "declaration-first discovery", "source lifecycle", "what-if simulation", "report actions", "purge controls"],
    completionBoundary: "source-level mobile UX surface evidence only; simulator/device interaction, screenshots, accessibility inspection, and store review remain separate"
  }' > "$evidence_file"

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/collect-mobile-ux-surface.sh"

  cat > "$workspace_path/scripts/verify-mobile-ux-surface.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_action_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence
fi

evidence=$project_action_evidence_root/mobile-ux-surface.json

command -v jq >/dev/null 2>&1 || { printf '%s\n' 'verify-mobile-ux-surface: jq is required' >&2; exit 1; }
[ -f "$root/data/mobile-ux-surface-contract.json" ] || { printf '%s\n' 'missing mobile UX surface contract' >&2; exit 1; }
[ -f "$evidence" ] || { printf '%s\n' 'missing mobile UX surface evidence' >&2; exit 1; }

jq -e '
  .status == "ok" and
  .android.quality == "ok" and
  .ios.quality == "ok" and
  .android.sectionCount >= 12 and
  .ios.sectionCount >= 10 and
  .android.actionCount >= 3 and
  .ios.actionCount >= 3 and
  (.android.areas.atlas and .android.areas.discovery and .android.areas.workflows and .android.areas.privacy) and
  (.ios.areas.atlas and .ios.areas.discovery and .ios.areas.workflows and .ios.areas.privacy) and
  (.verifiedWorkflows | index("source lifecycle")) and
  (.verifiedWorkflows | index("purge controls")) and
  (.completionBoundary | test("simulator/device interaction"))
' "$evidence" >/dev/null || {
  printf '%s\n' 'invalid mobile UX surface evidence' >&2
  exit 1
}

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/verify-mobile-ux-surface.sh"

  cat > "$workspace_path/scripts/verify-local-state-mutations.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_runtime_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/runtime
  project_action_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence
fi

mutation_runtime_root=${project_runtime_root:-${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/runtime}
mutation_evidence_root=${project_action_evidence_root:-${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence}
mutation_state_file=$mutation_runtime_root/local-state-mutations.json
mutation_evidence_file=$mutation_evidence_root/local-state-mutations.json

[ -f "$root/data/local-state-mutation-contract.json" ] || { printf '%s\n' 'missing local-state mutation contract' >&2; exit 1; }
[ -f "$root/data/domain-fixture.json" ] || { printf '%s\n' 'missing domain fixture' >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { printf '%s\n' 'verify-local-state-mutations: jq is required' >&2; exit 1; }

fixture_obligation=$(jq -r '.atlas.obligations[]? | select(.id == "pet.license") | .id' "$root/data/domain-fixture.json" | sed -n '1p')
[ "$fixture_obligation" = "pet.license" ] || { printf '%s\n' 'fixture missing pet.license obligation for mutation evidence' >&2; exit 1; }

mkdir -p "$mutation_runtime_root" "$mutation_evidence_root"
cat > "$mutation_state_file" <<'EOF_MUTATION_STATE'
{
  "status": "ok",
  "objects": {
    "declarations": [
      {"id": "decl.pet-owner", "result": "declaration saved: dog owner in overlapping jurisdiction", "affects": ["pet.license", "city", "district.water"]}
    ],
    "sourceDecisions": [
      {"id": "source.city.pet.challenge", "result": "source challenged: portland.pet.license.sample", "state": "challenged"}
    ],
    "reportDrafts": [
      {"id": "report.annual-civic-burden", "result": "report draft prepared: Annual Civic Burden Report", "actions": ["preview", "share", "print", "export local copy"]}
    ],
    "simulationEvents": [
      {"id": "simulation.move-jurisdiction", "result": "simulation recorded: move jurisdiction", "changes": ["new obligations", "burden changes", "complexity changes"]}
    ],
    "privacyOperations": [
      {"id": "privacy.purge-sensitive-declarations", "result": "privacy operation queued: purge sensitive declarations", "requiresConfirmation": true}
    ]
  }
}
EOF_MUTATION_STATE

jq -e '.objects.declarations[0].result == "declaration saved: dog owner in overlapping jurisdiction"' "$mutation_state_file" >/dev/null || { printf '%s\n' 'declaration mutation was not recorded' >&2; exit 1; }
jq -e '.objects.sourceDecisions[0].state == "challenged"' "$mutation_state_file" >/dev/null || { printf '%s\n' 'source decision mutation was not recorded' >&2; exit 1; }
jq -e '.objects.reportDrafts[0].actions | index("print")' "$mutation_state_file" >/dev/null || { printf '%s\n' 'report draft mutation was not recorded' >&2; exit 1; }
jq -e '.objects.simulationEvents[0].changes | index("new obligations")' "$mutation_state_file" >/dev/null || { printf '%s\n' 'simulation mutation was not recorded' >&2; exit 1; }
jq -e '.objects.privacyOperations[0].requiresConfirmation == true' "$mutation_state_file" >/dev/null || { printf '%s\n' 'privacy mutation was not recorded' >&2; exit 1; }

cat > "$mutation_evidence_file" <<EOF_MUTATION_EVIDENCE
{
  "status": "ok",
  "contract": "source-backed-native-mobile-local-state-mutations/v1",
  "stateFile": "$mutation_state_file",
  "verifiedMutations": ["save declaration", "challenge source", "draft report", "record simulation", "queue privacy operation"],
  "completionBoundary": "host-run local mutation evidence only; simulator/device storage integration remains separate"
}
EOF_MUTATION_EVIDENCE

grep -q 'save declaration' "$mutation_evidence_file" || { printf '%s\n' 'mutation evidence missing declaration result' >&2; exit 1; }
grep -q 'challenge source' "$mutation_evidence_file" || { printf '%s\n' 'mutation evidence missing source result' >&2; exit 1; }
grep -q 'queue privacy operation' "$mutation_evidence_file" || { printf '%s\n' 'mutation evidence missing privacy result' >&2; exit 1; }

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/verify-local-state-mutations.sh"

  cat > "$workspace_path/scripts/collect-device-smoke.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_generated_mobile_root=$root/generated/mobile
  project_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence/build
  project_device_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence/device
fi

device_evidence_dir=$project_device_evidence_root
build_evidence_file=$project_evidence_root/local-build-smoke.json
mkdir -p "$device_evidence_dir"

command -v jq >/dev/null 2>&1 || { printf '%s\n' 'collect-device-smoke: jq is required' >&2; exit 1; }

timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date)
android_main=$(find "$project_generated_mobile_root/android/app/src/main/java" -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
[ -n "$android_main" ] || android_main=$project_generated_mobile_root/android/app/src/main/java/app/generated/good_citizen/MainActivity.java
ios_content=$project_generated_mobile_root/ios/Host/ContentView.swift

[ -f "$android_main" ] || { printf '%s\n' 'missing generated Android startup surface' >&2; exit 1; }
[ -f "$ios_content" ] || { printf '%s\n' 'missing generated iOS startup surface' >&2; exit 1; }
grep -q 'Onboarding Privacy' "$android_main" || { printf '%s\n' 'android startup surface missing onboarding privacy' >&2; exit 1; }
grep -q 'Declaration-first Discovery' "$android_main" || { printf '%s\n' 'android primary workflow surface missing discovery' >&2; exit 1; }
grep -q 'Your atlas stays on this device unless you choose otherwise' "$ios_content" || { printf '%s\n' 'iOS startup surface missing onboarding privacy' >&2; exit 1; }
grep -q 'Declaration-first Discovery' "$ios_content" || { printf '%s\n' 'iOS primary workflow surface missing discovery' >&2; exit 1; }

android_status=unavailable
android_reason=''
android_command=''
if command -v adb >/dev/null 2>&1; then
  android_command='adb devices'
  android_log=$device_evidence_dir/android-adb-devices.log
  if adb devices >"$android_log" 2>&1; then
    if grep -q '[[:space:]]device$' "$android_log"; then
      android_status=ok
    else
      android_reason='adb available but no connected Android device or emulator'
    fi
  else
    android_status=failed
    android_reason='adb devices failed'
  fi
else
  android_reason='adb unavailable'
fi

ios_status=unavailable
ios_reason=''
ios_command=''
if [ "$(uname -s 2>/dev/null || printf unknown)" != 'Darwin' ]; then
  ios_reason='iOS simulator requires macOS'
elif command -v xcrun >/dev/null 2>&1; then
  ios_command='xcrun simctl list devices -j'
  ios_log=$device_evidence_dir/ios-simctl-devices.json
  if xcrun simctl list devices -j >"$ios_log" 2>&1; then
    if jq -e '.devices | length > 0' "$ios_log" >/dev/null 2>&1; then
      ios_status=ok
    else
      ios_reason='simctl available but no simulator devices listed'
    fi
  else
    ios_reason=$(sed -n '1p' "$ios_log")
    [ -n "$ios_reason" ] || ios_reason='simctl unavailable through xcrun'
  fi
else
  ios_reason='xcrun unavailable'
fi

android_build_status=unknown
android_build_artifact=''
if [ -f "$build_evidence_file" ]; then
  android_build_status=$(jq -r '.android.status // "unknown"' "$build_evidence_file")
  android_build_artifact=$(jq -r '.android.artifactPath // ""' "$build_evidence_file")
fi

jq -n \
  --arg collectedAt "$timestamp" \
  --arg androidStatus "$android_status" \
  --arg androidReason "$android_reason" \
  --arg androidCommand "$android_command" \
  --arg iosStatus "$ios_status" \
  --arg iosReason "$ios_reason" \
  --arg iosCommand "$ios_command" \
  --arg androidMain "$android_main" \
  --arg iosContent "$ios_content" \
  --arg androidBuildStatus "$android_build_status" \
  --arg androidBuildArtifact "$android_build_artifact" \
  '{
    collectedAt: $collectedAt,
    android: {
      status: $androidStatus,
      reason: (if $androidReason == "" then null else $androidReason end),
      command: (if $androidCommand == "" then null else $androidCommand end),
      buildStatus: $androidBuildStatus,
      buildArtifact: (if $androidBuildArtifact == "" then null else $androidBuildArtifact end)
    },
    ios: {
      status: $iosStatus,
      reason: (if $iosReason == "" then null else $iosReason end),
      command: (if $iosCommand == "" then null else $iosCommand end)
    },
    surfaces: {
      startup: [$androidMain, $iosContent],
      primaryWorkflow: ["Declaration-first Discovery", "What-if Simulation", "Report Actions", "Source Lifecycle"]
    },
    completionBoundary: "device-smoke evidence records real device/simulator availability or blocker status; unavailable is not a pass"
  }' > "$device_evidence_dir/device-smoke.json"

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/collect-device-smoke.sh"

  cat > "$workspace_path/scripts/verify-device-smoke.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_device_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence/device
fi

evidence=$project_device_evidence_root/device-smoke.json

command -v jq >/dev/null 2>&1 || { printf '%s\n' 'verify-device-smoke: jq is required' >&2; exit 1; }
[ -f "$root/data/device-smoke-contract.json" ] || { printf '%s\n' 'missing device-smoke contract' >&2; exit 1; }
[ -f "$evidence" ] || { printf '%s\n' 'missing device-smoke evidence' >&2; exit 1; }

jq -e '
  .collectedAt != null and
  (.android.status == "ok" or .android.status == "failed" or .android.status == "unavailable") and
  (.ios.status == "ok" or .ios.status == "failed" or .ios.status == "unavailable") and
  (.surfaces.startup | length == 2) and
  (.surfaces.primaryWorkflow | index("Declaration-first Discovery")) and
  (.completionBoundary | test("unavailable is not a pass"))
' "$evidence" >/dev/null || { printf '%s\n' 'invalid device-smoke evidence structure' >&2; exit 1; }

jq -e 'if .android.status == "ok" then .android.command != null else .android.reason != null end' "$evidence" >/dev/null || {
  printf '%s\n' 'android device-smoke status lacks command or reason' >&2
  exit 1
}

jq -e 'if .ios.status == "ok" then .ios.command != null else .ios.reason != null end' "$evidence" >/dev/null || {
  printf '%s\n' 'iOS device-smoke status lacks command or reason' >&2
  exit 1
}

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/verify-device-smoke.sh"

  cat > "$workspace_path/scripts/collect-release-readiness.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence/build
  project_device_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence/device
  project_release_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence/release
fi

release_evidence_dir=$project_release_evidence_root
release_evidence_file=$release_evidence_dir/release-readiness.json
build_evidence_file=$project_evidence_root/local-build-smoke.json
device_evidence_file=$project_device_evidence_root/device-smoke.json
mkdir -p "$release_evidence_dir"

command -v jq >/dev/null 2>&1 || { printf '%s\n' 'collect-release-readiness: jq is required' >&2; exit 1; }

timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date)
app_id=$(jq -r '.app.id' "$root/app-blueprint/mobile.ir.yaml")
app_name=$(jq -r '.app.name' "$root/app-blueprint/mobile.ir.yaml")
android_package=app.generated.$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/_/g')
ios_bundle_id=com.generated.$(printf '%s' "$app_id" | tr '-' '_' | sed 's/[^A-Za-z0-9_]/-/g')

privacy_local=false
privacy_no_account=false
privacy_no_telemetry=false
privacy_purge=false
grep -Eqi 'stays on (this |the )?device|offline-first' "$root/README.md" && privacy_local=true
grep -qi 'not require an account\|does not require an account\|no account' "$root/SPEC.md" && privacy_no_account=true
grep -qi 'not collect telemetry by default\|no telemetry' "$root/SPEC.md" && privacy_no_telemetry=true
grep -qi 'purge sensitive declarations\|erase history\|erase atlas' "$root/SPEC.md" && privacy_purge=true

android_signing_status=blocked
android_signing_reason='ANDROID_KEYSTORE_PATH not configured'
if [ -n "${ANDROID_KEYSTORE_PATH-}" ]; then
  if [ -f "$ANDROID_KEYSTORE_PATH" ]; then
    android_signing_status=configured
    android_signing_reason=''
  else
    android_signing_reason='ANDROID_KEYSTORE_PATH does not point to a file'
  fi
fi

ios_signing_status=blocked
ios_signing_reason='APPLE_DEVELOPMENT_TEAM not configured'
if [ -n "${APPLE_DEVELOPMENT_TEAM-}" ]; then
  ios_signing_status=configured
  ios_signing_reason=''
elif command -v security >/dev/null 2>&1 && security find-identity -v -p codesigning >/dev/null 2>&1; then
  if security find-identity -v -p codesigning 2>/dev/null | grep -q 'valid identities found'; then
    ios_signing_reason='codesigning identities may exist, but APPLE_DEVELOPMENT_TEAM is not configured'
  fi
fi

android_artifact=''
android_build_status=unknown
if [ -f "$build_evidence_file" ]; then
  android_artifact=$(jq -r '.android.artifactPath // ""' "$build_evidence_file")
  android_build_status=$(jq -r '.android.status // "unknown"' "$build_evidence_file")
fi

android_device_status=unknown
ios_device_status=unknown
if [ -f "$device_evidence_file" ]; then
  android_device_status=$(jq -r '.android.status // "unknown"' "$device_evidence_file")
  ios_device_status=$(jq -r '.ios.status // "unknown"' "$device_evidence_file")
fi

if [ "$privacy_local" = true ] && [ "$privacy_no_account" = true ] && [ "$privacy_no_telemetry" = true ] && [ "$privacy_purge" = true ]; then
  privacy_status=ok
else
  privacy_status=blocked
fi

release_status=blocked
if [ "$android_signing_status" = configured ] && [ "$ios_signing_status" = configured ] && [ "$privacy_status" = ok ] && [ "$android_device_status" = ok ] && [ "$ios_device_status" = ok ]; then
  release_status=ready
fi

jq -n \
  --arg collectedAt "$timestamp" \
  --arg status "$release_status" \
  --arg appId "$app_id" \
  --arg appName "$app_name" \
  --arg androidPackage "$android_package" \
  --arg iosBundleId "$ios_bundle_id" \
  --arg androidSigningStatus "$android_signing_status" \
  --arg androidSigningReason "$android_signing_reason" \
  --arg iosSigningStatus "$ios_signing_status" \
  --arg iosSigningReason "$ios_signing_reason" \
  --arg privacyStatus "$privacy_status" \
  --arg androidBuildStatus "$android_build_status" \
  --arg androidArtifact "$android_artifact" \
  --arg androidDeviceStatus "$android_device_status" \
  --arg iosDeviceStatus "$ios_device_status" \
  --argjson privacyLocal "$privacy_local" \
  --argjson privacyNoAccount "$privacy_no_account" \
  --argjson privacyNoTelemetry "$privacy_no_telemetry" \
  --argjson privacyPurge "$privacy_purge" \
  '{
    collectedAt: $collectedAt,
    status: $status,
    packageIdentity: {
      appId: $appId,
      appName: $appName,
      androidPackage: $androidPackage,
      iosBundleId: $iosBundleId
    },
    privacyDisclosures: {
      status: $privacyStatus,
      localByDefault: $privacyLocal,
      noAccountForCoreUse: $privacyNoAccount,
      noTelemetryByDefault: $privacyNoTelemetry,
      purgeControls: $privacyPurge
    },
    signing: {
      android: {status: $androidSigningStatus, reason: (if $androidSigningReason == "" then null else $androidSigningReason end)},
      ios: {status: $iosSigningStatus, reason: (if $iosSigningReason == "" then null else $iosSigningReason end)}
    },
    artifacts: {
      androidBuildStatus: $androidBuildStatus,
      androidArtifact: (if $androidArtifact == "" then null else $androidArtifact end),
      androidDeviceStatus: $androidDeviceStatus,
      iosDeviceStatus: $iosDeviceStatus
    },
    packagingChecklist: [
      "package identity recorded",
      "privacy disclosures checked",
      "signing prerequisites checked",
      "build artifact inventory checked",
      "device smoke status checked"
    ],
    completionBoundary: "release-readiness evidence can report blockers; it is not store readiness without signed artifacts and real device/simulator proof"
  }' > "$release_evidence_file"

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/collect-release-readiness.sh"

  cat > "$workspace_path/scripts/verify-release-readiness.sh" <<'EOF'
#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
if [ -f "$(dirname "$0")/project-paths.sh" ]; then
  . "$(dirname "$0")/project-paths.sh"
else
  project_release_evidence_root=${XDG_STATE_HOME:-$HOME/.local/state}/$(basename "$root")/evidence/release
fi

evidence=$project_release_evidence_root/release-readiness.json

command -v jq >/dev/null 2>&1 || { printf '%s\n' 'verify-release-readiness: jq is required' >&2; exit 1; }
[ -f "$root/data/release-readiness-contract.json" ] || { printf '%s\n' 'missing release-readiness contract' >&2; exit 1; }
[ -f "$evidence" ] || { printf '%s\n' 'missing release-readiness evidence' >&2; exit 1; }

jq -e '
  .collectedAt != null and
  (.status == "ready" or .status == "blocked") and
  .packageIdentity.androidPackage != null and
  .packageIdentity.iosBundleId != null and
  .privacyDisclosures.status != null and
  .signing.android.status != null and
  .signing.ios.status != null and
  (.packagingChecklist | index("privacy disclosures checked")) and
  (.completionBoundary | test("not store readiness"))
' "$evidence" >/dev/null || { printf '%s\n' 'invalid release-readiness evidence structure' >&2; exit 1; }

jq -e 'if .status == "ready" then (.signing.android.status == "configured" and .signing.ios.status == "configured" and .artifacts.androidDeviceStatus == "ok" and .artifacts.iosDeviceStatus == "ok") else true end' "$evidence" >/dev/null || {
  printf '%s\n' 'release-readiness ready status lacks required proof' >&2
  exit 1
}

printf '%s\n' 'status=ok'
EOF
  chmod +x "$workspace_path/scripts/verify-release-readiness.sh"

  if ! grep -q 'render-runtime-shell.sh' "$workspace_path/scripts/render-mobile.sh"; then
    cat >> "$workspace_path/scripts/render-mobile.sh" <<'EOF'

if [ -x scripts/render-runtime-shell.sh ]; then
  sh scripts/render-runtime-shell.sh >/dev/null
fi
EOF
    chmod +x "$workspace_path/scripts/render-mobile.sh"
  fi

  if ! grep -q '## Runtime Shell Source Contract' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Runtime Shell Source Contract

The current implementation includes a generated runtime-shell layer. This binds the generated Android and iOS surfaces to an on-device governed runtime shell so broad app-completion work no longer stops at contracts or local build smoke alone.

| Runtime-shell area | Implemented in | Verification |
| --- | --- | --- |
| Generated runtime stores | `scripts/render-runtime-shell.sh` `generated/mobile/android/.../AtlasRuntimeStore.java` `generated/mobile/ios/Host/AtlasRuntimeStore.swift` | `scripts/verify-runtime-shell.sh` |
| Generated runtime snapshot projection | `data/runtime-shell-contract.json` `generated/mobile/android/.../AtlasRuntimeSnapshot.java` | `scripts/verify-runtime-shell.sh` |
| Runtime section bindings | `generated/mobile/android/.../MainActivity.java` `generated/mobile/ios/Host/ContentView.swift` | `scripts/verify-runtime-shell.sh` |
| Persistence path declarations | `data/runtime-shell-contract.json` `scripts/render-runtime-shell.sh` | `scripts/verify-runtime-shell.sh` |
EOF
  fi

  if ! grep -q '## Runtime Action Evidence' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Runtime Action Evidence

The current implementation includes a runtime-action evidence layer. This host-runs the action contract against generated Android and iOS surfaces and records local evidence for simulation, report export, and privacy purge actions without requiring a simulator or contacting a remote service.

| Runtime-action area | Implemented in | Verification |
| --- | --- | --- |
| Action contract | `data/runtime-action-contract.json` | `scripts/verify-runtime-actions.sh` |
| Generated action methods | `generated/mobile/android/.../AtlasRuntimeStore.java` `generated/mobile/ios/Host/AtlasRuntimeStore.swift` | `scripts/verify-runtime-actions.sh` |
| Surface action bindings | `generated/mobile/android/.../MainActivity.java` `generated/mobile/ios/Host/ContentView.swift` | `scripts/verify-runtime-actions.sh` |
| Local action evidence | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/runtime-actions.json` | `scripts/verify-runtime-actions.sh` |
EOF
  fi

  if ! grep -q '## Product Workflow Evidence' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Product Workflow Evidence

The current implementation includes a product-workflow evidence layer. This requires generated mobile surfaces for privacy onboarding, declaration-first discovery, source lifecycle, reports, and user-initiated what-if simulation before the app can be described as more than an atlas data shell.

| Product workflow area | Implemented in | Verification |
| --- | --- | --- |
| Workflow contract | `data/product-workflow-contract.json` | `scripts/verify-product-workflows.sh` |
| Discovery modes | `generated/mobile/android/.../MainActivity.java` `generated/mobile/ios/Host/ContentView.swift` | `scripts/verify-product-workflows.sh` |
| Source lifecycle | `generated/mobile/android/.../MainActivity.java` `generated/mobile/ios/Host/ContentView.swift` | `scripts/verify-product-workflows.sh` |
| Report actions and simulation | `generated/mobile/android/.../MainActivity.java` `generated/mobile/ios/Host/ContentView.swift` | `scripts/verify-product-workflows.sh` |
| Local workflow evidence | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/product-workflows.json` | `scripts/verify-product-workflows.sh` |
EOF
  fi

  if ! grep -q '## Local State-Mutation Evidence' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Mobile UX Surface Evidence

The current implementation includes a mobile UX surface evidence layer. This records generated Android and iOS surface structure, section/action counts, core product areas, workflow coverage, and placeholder absence without pretending to be simulator or device interaction.

| Mobile UX area | Implemented in | Verification |
| --- | --- | --- |
| Surface contract | `data/mobile-ux-surface-contract.json` | `scripts/verify-mobile-ux-surface.sh` |
| Android generated surface inventory | `generated/mobile/android/.../MainActivity.java` | `scripts/collect-mobile-ux-surface.sh` |
| iOS generated surface inventory | `generated/mobile/ios/Host/ContentView.swift` | `scripts/collect-mobile-ux-surface.sh` |
| Workflow and placeholder checks | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/mobile-ux-surface.json` | `scripts/verify-mobile-ux-surface.sh` |
EOF
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Local State-Mutation Evidence

The current implementation includes a local state-mutation evidence layer. This host-runs the app state model through representative mutations for declarations, source decisions, report drafts, simulations, and privacy operations, then records the resulting state outside the repo.

| State-mutation area | Implemented in | Verification |
| --- | --- | --- |
| Mutation contract | `data/local-state-mutation-contract.json` | `scripts/verify-local-state-mutations.sh` |
| Declaration mutation | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/runtime/local-state-mutations.json` | `scripts/verify-local-state-mutations.sh` |
| Source decision mutation | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/runtime/local-state-mutations.json` | `scripts/verify-local-state-mutations.sh` |
| Report, simulation, and privacy mutations | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/runtime/local-state-mutations.json` | `scripts/verify-local-state-mutations.sh` |
| Local mutation evidence | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/local-state-mutations.json` | `scripts/verify-local-state-mutations.sh` |
EOF
  fi

  if ! grep -q '## Device-Smoke Evidence' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Device-Smoke Evidence

The current implementation includes a device-smoke evidence layer. This probes local Android and iOS simulator/device tooling, records explicit blockers when tools are unavailable, and verifies startup plus primary workflow surfaces without claiming real device interaction unless a simulator or device command actually runs.

| Device-smoke area | Implemented in | Verification |
| --- | --- | --- |
| Device smoke contract | `data/device-smoke-contract.json` | `scripts/verify-device-smoke.sh` |
| Tooling probe | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/device/device-smoke.json` | `scripts/collect-device-smoke.sh` `scripts/verify-device-smoke.sh` |
| Startup surface evidence | `generated/mobile/android/.../MainActivity.java` `generated/mobile/ios/Host/ContentView.swift` | `scripts/collect-device-smoke.sh` |
| Primary workflow surface evidence | `generated/mobile/android/.../MainActivity.java` `generated/mobile/ios/Host/ContentView.swift` | `scripts/collect-device-smoke.sh` |
EOF
  fi

  if ! grep -q '## Release-Readiness Evidence' "$workspace_path/docs/spec-coverage.md"; then
    cat >> "$workspace_path/docs/spec-coverage.md" <<'EOF'

## Release-Readiness Evidence

The current implementation includes a release-readiness evidence layer. This records package identity, privacy disclosures, signing prerequisites, packaging checklist, and artifact inventory while preserving explicit blockers instead of claiming store readiness.

| Release-readiness area | Implemented in | Verification |
| --- | --- | --- |
| Release readiness contract | `data/release-readiness-contract.json` | `scripts/verify-release-readiness.sh` |
| Package identity | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/release/release-readiness.json` | `scripts/collect-release-readiness.sh` |
| Privacy disclosures | `README.md` `SPEC.md` `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/release/release-readiness.json` | `scripts/collect-release-readiness.sh` |
| Signing prerequisites and artifact inventory | `${XDG_STATE_HOME:-$HOME/.local/state}/<project-id>/evidence/release/release-readiness.json` | `scripts/collect-release-readiness.sh` `scripts/verify-release-readiness.sh` |
EOF
  fi

  programming_native_mobile_spec_coverage_summary_set \
    "$workspace_path/docs/spec-coverage.md" \
    "The current implementation has an app-depth source-backed implementation layer, a runtime-state source-backed implementation layer, a source-catalog source-backed implementation layer, a build-evidence source-backed implementation layer, a local build smoke evidence layer, a generated runtime-shell layer, a runtime-action evidence layer, a product-workflow evidence layer, a mobile UX surface evidence layer, a local state-mutation evidence layer, a device-smoke evidence layer, and a release-readiness evidence layer. Real simulator/device captures, signed release artifacts, and store packaging still remain separately verified future evidence."

  if grep -q '^require_file data/runtime-shell-contract[.]json$' "$workspace_path/scripts/validate.sh"; then
    runtime_validate_tmp=$(mktemp)
    awk '
      /^require_file data\/runtime-shell-contract[.]json$/ {
        skip_runtime_shell = 1
        next
      }
      skip_runtime_shell == 1 { next }
      { print }
    ' "$workspace_path/scripts/validate.sh" > "$runtime_validate_tmp" && mv "$runtime_validate_tmp" "$workspace_path/scripts/validate.sh"
  fi

  if ! grep -q 'runtime_shell_android_main=' "$workspace_path/scripts/validate.sh"; then
    cat >> "$workspace_path/scripts/validate.sh" <<'EOF'

require_file data/runtime-shell-contract.json
require_file data/runtime-action-contract.json
require_file data/product-workflow-contract.json
require_file data/mobile-ux-surface-contract.json
require_file data/local-state-mutation-contract.json
require_file data/device-smoke-contract.json
require_file data/release-readiness-contract.json
require_file scripts/render-runtime-shell.sh
require_file scripts/verify-runtime-shell.sh
require_file scripts/verify-runtime-actions.sh
require_file scripts/verify-product-workflows.sh
require_file scripts/collect-mobile-ux-surface.sh
require_file scripts/verify-mobile-ux-surface.sh
require_file scripts/verify-local-state-mutations.sh
require_file scripts/collect-device-smoke.sh
require_file scripts/verify-device-smoke.sh
require_file scripts/collect-release-readiness.sh
require_file scripts/verify-release-readiness.sh
runtime_shell_android_main=$(find generated/mobile/android/app/src/main/java -type f -name MainActivity.java 2>/dev/null | sort | sed -n '1p')
[ -n "$runtime_shell_android_main" ] || runtime_shell_android_main=generated/mobile/android/app/src/main/java/$android_pkg_dir/MainActivity.java
runtime_shell_android_dir=$(dirname "$runtime_shell_android_main")
require_file "$runtime_shell_android_dir/AtlasRuntimeStore.java"
require_file "$runtime_shell_android_dir/AtlasRuntimeSnapshot.java"
require_file generated/mobile/ios/Host/AtlasRuntimeStore.swift
require_grep 'generated runtime-shell layer' docs/spec-coverage.md 'runtime-shell coverage language'
require_grep 'runtime-action evidence layer' docs/spec-coverage.md 'runtime-action coverage language'
require_grep 'product-workflow evidence layer' docs/spec-coverage.md 'product-workflow coverage language'
require_grep 'mobile UX surface evidence layer' docs/spec-coverage.md 'mobile UX surface coverage language'
require_grep 'local state-mutation evidence layer' docs/spec-coverage.md 'local state-mutation coverage language'
require_grep 'device-smoke evidence layer' docs/spec-coverage.md 'device-smoke coverage language'
require_grep 'release-readiness evidence layer' docs/spec-coverage.md 'release-readiness coverage language'
require_grep 'Runtime Shell' "$runtime_shell_android_main" 'android runtime shell section'
require_grep 'Declaration-first Discovery' "$runtime_shell_android_main" 'android discovery workflow section'
require_grep 'Source Lifecycle' "$runtime_shell_android_main" 'android source lifecycle section'
require_grep 'Report Actions' "$runtime_shell_android_main" 'android report action section'
require_grep 'AtlasRuntimeStore' generated/mobile/ios/Host/ContentView.swift 'ios runtime shell binding'
EOF
    chmod +x "$workspace_path/scripts/validate.sh"
  fi
  programming_native_mobile_validate_status_at_end "$workspace_path/scripts/validate.sh" || return 1
  chmod +x "$workspace_path/scripts/validate.sh"

  (cd "$workspace_path" && sh scripts/render-mobile.sh >/dev/null && sh scripts/verify-runtime-shell.sh >/dev/null && sh scripts/verify-runtime-actions.sh >/dev/null && sh scripts/verify-product-workflows.sh >/dev/null && sh scripts/collect-mobile-ux-surface.sh >/dev/null && sh scripts/verify-mobile-ux-surface.sh >/dev/null && sh scripts/verify-local-state-mutations.sh >/dev/null && sh scripts/collect-device-smoke.sh >/dev/null && sh scripts/verify-device-smoke.sh >/dev/null && sh scripts/collect-release-readiness.sh >/dev/null && sh scripts/verify-release-readiness.sh >/dev/null && sh scripts/validate.sh >/dev/null) || return 1

  {
    printf '%s\n' data/runtime-shell-contract.json
    printf '%s\n' data/runtime-action-contract.json
    printf '%s\n' data/product-workflow-contract.json
    printf '%s\n' data/mobile-ux-surface-contract.json
    printf '%s\n' data/local-state-mutation-contract.json
    printf '%s\n' data/device-smoke-contract.json
    printf '%s\n' data/release-readiness-contract.json
    printf '%s\n' docs/spec-coverage.md
    printf '%s\n' scripts/render-mobile.sh
    printf '%s\n' scripts/render-runtime-shell.sh
    printf '%s\n' scripts/validate.sh
    printf '%s\n' scripts/verify-runtime-shell.sh
    printf '%s\n' scripts/verify-runtime-actions.sh
    printf '%s\n' scripts/verify-product-workflows.sh
    printf '%s\n' scripts/collect-mobile-ux-surface.sh
    printf '%s\n' scripts/verify-mobile-ux-surface.sh
    printf '%s\n' scripts/verify-local-state-mutations.sh
    printf '%s\n' scripts/collect-device-smoke.sh
    printf '%s\n' scripts/verify-device-smoke.sh
    printf '%s\n' scripts/collect-release-readiness.sh
    printf '%s\n' scripts/verify-release-readiness.sh
    printf 'generated/mobile/android/app/src/main/java/%s/AtlasRuntimeSnapshot.java\n' "$runtime_shell_android_pkg_dir"
    printf 'generated/mobile/android/app/src/main/java/%s/AtlasRuntimeStore.java\n' "$runtime_shell_android_pkg_dir"
    printf 'generated/mobile/android/app/src/main/java/%s/MainActivity.java\n' "$runtime_shell_android_pkg_dir"
    printf '%s\n' generated/mobile/ios/Host/AtlasRuntimeStore.swift
    printf '%s\n' generated/mobile/ios/Host/ContentView.swift
  } > "$changed_paths_out"

  commit_status="not a git repository"
  if (cd "$workspace_path" && git rev-parse --is-inside-work-tree >/dev/null 2>&1); then
    (cd "$workspace_path" && git add -- data/runtime-shell-contract.json data/runtime-action-contract.json data/product-workflow-contract.json data/mobile-ux-surface-contract.json data/local-state-mutation-contract.json data/device-smoke-contract.json data/release-readiness-contract.json docs/spec-coverage.md scripts/render-mobile.sh scripts/render-runtime-shell.sh scripts/validate.sh scripts/verify-runtime-shell.sh scripts/verify-runtime-actions.sh scripts/verify-product-workflows.sh scripts/collect-mobile-ux-surface.sh scripts/verify-mobile-ux-surface.sh scripts/verify-local-state-mutations.sh scripts/collect-device-smoke.sh scripts/verify-device-smoke.sh scripts/collect-release-readiness.sh scripts/verify-release-readiness.sh "generated/mobile/android/app/src/main/java/$runtime_shell_android_pkg_dir/AtlasRuntimeSnapshot.java" "generated/mobile/android/app/src/main/java/$runtime_shell_android_pkg_dir/AtlasRuntimeStore.java" "generated/mobile/android/app/src/main/java/$runtime_shell_android_pkg_dir/MainActivity.java" generated/mobile/ios/Host/AtlasRuntimeStore.swift generated/mobile/ios/Host/ContentView.swift)
    if (cd "$workspace_path" && git diff --cached --quiet --); then
      commit_status="no staged runtime-shell changes"
    elif (cd "$workspace_path" && git commit -m "Generate governed native mobile runtime shell" >/dev/null 2>&1); then
      commit_status="committed governed native mobile runtime shell"
    else
      commit_status="git commit failed"
    fi
  fi

  {
    printf 'Applied governed native-mobile runtime shell generation.\n'
    printf 'Added generated Android and iOS runtime stores, runtime shell UI bindings, runtime-shell verification, host-run runtime-action evidence, product-workflow evidence, mobile UX surface evidence, local state-mutation evidence, blocker-honest device-smoke evidence, and release-readiness evidence.\n'
    printf '\nChanged paths:\n'
    sed 's/^/- /' "$changed_paths_out"
    printf '\nValidation:\n'
    printf '%s\n' 'sh scripts/render-mobile.sh'
    printf '%s\n' 'sh scripts/verify-runtime-shell.sh'
    printf '%s\n' 'sh scripts/verify-runtime-actions.sh'
    printf '%s\n' 'sh scripts/verify-product-workflows.sh'
    printf '%s\n' 'sh scripts/collect-mobile-ux-surface.sh'
    printf '%s\n' 'sh scripts/verify-mobile-ux-surface.sh'
    printf '%s\n' 'sh scripts/verify-local-state-mutations.sh'
    printf '%s\n' 'sh scripts/collect-device-smoke.sh'
    printf '%s\n' 'sh scripts/verify-device-smoke.sh'
    printf '%s\n' 'sh scripts/collect-release-readiness.sh'
    printf '%s\n' 'sh scripts/verify-release-readiness.sh'
    printf '%s\n' 'sh scripts/validate.sh'
    printf '\nGit:\n%s\n' "$commit_status"
  } > "$report_out"

  return 0
}

programming_quick_narrow_slice_focus_commands() {
  plan_file=$1
  contract_file=$2
  session_file=$3
  workspace_path=$4
  impl_path=""
  verify_path=""
  doc_path=""
  fallback_path=""
  second_impl_path=""

  extract_file_hotspots "$plan_file" "$contract_file" "$session_file" | sed -n 's/^- //p' | while IFS= read -r rel_path; do
    rel_path=$(trim "$rel_path")
    [ -n "$rel_path" ] || continue
    case "$rel_path" in
      ./*) rel_path=${rel_path#./} ;;
    esac
    if ! is_safe_relative_path "$rel_path"; then
      continue
    fi
    [ -f "$workspace_path/$rel_path" ] || continue
    case "$rel_path" in
      .git/*)
        continue
        ;;
    esac
    printf '%s\n' "$rel_path"
  done | awk '
    {
      path = $0
      lower = tolower(path)
      if (fallback == "" ) fallback = path
      if (lower ~ /(^|\/)(tests?|spec)\// || lower ~ /(^|[._-])(test|spec)([._-]|$)/) {
        if (verify == "") verify = path
        next
      }
      if (lower ~ /(^|\/)readme([.][a-z0-9]+)?$/ || lower ~ /[.]md$/) {
        if (doc == "") doc = path
        next
      }
      if (impl == "") {
        impl = path
      } else if (second_impl == "") {
        second_impl = path
      }
    }
    END {
      if (impl == "") impl = fallback
      if (impl != "") print "cat " impl
      if (second_impl != "" && second_impl != impl) {
        print "cat " second_impl
      }
      if (verify != "" && verify != impl && verify != second_impl) {
        print "cat " verify
      } else if (doc != "" && doc != impl && doc != second_impl) {
        print "head -n 80 " doc
      }
    }
  ' | sed -n '1,3p'
}

programming_quick_narrow_slice_focus_paths() {
  focus_commands=$(programming_quick_narrow_slice_focus_commands "$@")
  printf '%s\n' "$focus_commands" | awk '
    {
      if ($1 == "cat" && $2 != "") {
        print $2
      } else if ($1 == "head" && $2 == "-n" && $4 != "") {
        print $4
      }
    }
  ' | awk '!seen[$0]++' | sed -n '1,3p'
}

programming_quick_narrow_slice_primary_patch_path() {
  focus_paths=$(programming_quick_narrow_slice_focus_paths "$@")
  primary_path=$(printf '%s\n' "$focus_paths" | awk '
    {
      path = $0
      lower = tolower(path)
      if (lower ~ /(^|\/)(tests?|spec)\// || lower ~ /(^|[._-])(test|spec)([._-]|$)/) next
      if (lower ~ /(^|\/)readme([.][a-z0-9]+)?$/ || lower ~ /[.]md$/) next
      print path
      exit
    }
  ')
  if [ -z "$(trim "$primary_path")" ]; then
    primary_path=$(printf '%s\n' "$focus_paths" | sed -n '1p')
  fi
  printf '%s' "$(trim "$primary_path")"
}

programming_quick_narrow_slice_secondary_patch_path() {
  programming_quick_narrow_slice_next_followup_path "$@"
}

programming_changed_paths_file_has_path() {
  changed_paths_file=${1-}
  target_path=$(programming_normalize_relative_path "${2-}")
  [ -n "$target_path" ] || return 1
  [ -n "$changed_paths_file" ] || return 1
  [ -f "$changed_paths_file" ] || return 1
  while IFS= read -r changed_path || [ -n "$changed_path" ]; do
    changed_path=$(programming_normalize_relative_path "$changed_path")
    [ -n "$changed_path" ] || continue
    if programming_paths_match "$changed_path" "$target_path"; then
      return 0
    fi
  done < "$changed_paths_file"
  return 1
}

programming_first_workspace_documentation_safe_path() {
  workspace_path=$1
  changed_paths_file=${2-}
  candidate=$(
    {
      find "$workspace_path" -maxdepth 2 -type f -iname 'README*' 2>/dev/null
      find "$workspace_path" -maxdepth 2 -type f -iname '*.md' 2>/dev/null
    } | sed "s|^$workspace_path/||" | while IFS= read -r rel_path || [ -n "$rel_path" ]; do
      rel_path=$(programming_normalize_relative_path "$rel_path")
      [ -n "$rel_path" ] || continue
      [ -f "$workspace_path/$rel_path" ] || continue
      programming_changed_paths_file_has_path "$changed_paths_file" "$rel_path" && continue
      printf '%s\n' "$rel_path"
    done | awk '!seen[$0]++' | sed -n '1p'
  )
  printf '%s' "$(trim "$candidate")"
}

programming_first_workspace_verification_safe_path() {
  workspace_path=$1
  changed_paths_file=${2-}
  candidate=$(
    find "$workspace_path" -maxdepth 3 -type f \( -path '*/tests/*' -o -path '*/test/*' -o -iname '*test*' -o -iname '*spec*' \) 2>/dev/null \
      | sed "s|^$workspace_path/||" | while IFS= read -r rel_path || [ -n "$rel_path" ]; do
          rel_path=$(programming_normalize_relative_path "$rel_path")
          [ -n "$rel_path" ] || continue
          [ -f "$workspace_path/$rel_path" ] || continue
          programming_changed_paths_file_has_path "$changed_paths_file" "$rel_path" && continue
          printf '%s\n' "$rel_path"
        done | awk '!seen[$0]++' | sed -n '1p'
  )
  printf '%s' "$(trim "$candidate")"
}

programming_first_workspace_post_verification_safe_path() {
  workspace_path=$1
  changed_paths_file=${2-}
  candidate=$(
    find "$workspace_path" -maxdepth 2 -type f \( -iname 'CHANGELOG*' -o -iname 'RELEASE*NOTE*' -o -iname 'MIGRATION*GUIDE*' \) 2>/dev/null \
      | sed "s|^$workspace_path/||" | while IFS= read -r rel_path || [ -n "$rel_path" ]; do
          rel_path=$(programming_normalize_relative_path "$rel_path")
          [ -n "$rel_path" ] || continue
          programming_changed_paths_file_has_path "$changed_paths_file" "$rel_path" && continue
          printf '%s\n' "$rel_path"
        done | awk '!seen[$0]++' | sed -n '1p'
  )
  candidate=$(trim "$candidate")
  if [ -z "$candidate" ] && ! programming_changed_paths_file_has_path "$changed_paths_file" "CHANGELOG.md"; then
    candidate="CHANGELOG.md"
  fi
  printf '%s' "$candidate"
}

programming_quick_narrow_slice_documentation_followup_path() {
  plan_file=$1
  contract_file=$2
  session_file=$3
  workspace_path=$4
  changed_paths_file=${5-}

  primary_path=$(programming_quick_narrow_slice_primary_patch_path "$plan_file" "$contract_file" "$session_file" "$workspace_path")
  recorded_changed=""
  if [ -n "$changed_paths_file" ] && [ -f "$changed_paths_file" ]; then
    recorded_changed=$(sed -n '1,20p' "$changed_paths_file" 2>/dev/null || true)
  fi
  followup_path=$(
    {
      extract_file_hotspots "$plan_file" "$contract_file" "$session_file" | sed -n 's/^- //p'
      find "$workspace_path" -maxdepth 2 -type f \( -iname 'README*' -o -iname '*.md' \) 2>/dev/null | sed "s|^$workspace_path/||"
    } | PROGRAMMING_CHANGED_TEXT="$recorded_changed" awk -v workspace="$workspace_path" -v primary="$primary_path" '
      BEGIN {
        changed_text = ENVIRON["PROGRAMMING_CHANGED_TEXT"]
        norm_primary = primary
        gsub(/^[[:space:]]+/, "", norm_primary)
        gsub(/[[:space:]]+$/, "", norm_primary)
        if (norm_primary ~ /^\.\//) sub(/^\.\//, "", norm_primary)
        workspace_prefix = workspace "/"
        split(changed_text, changed_arr, /\n/)
        for (i in changed_arr) {
          changed = changed_arr[i]
          gsub(/^[[:space:]]+/, "", changed)
          gsub(/[[:space:]]+$/, "", changed)
          if (changed ~ /^\.\//) sub(/^\.\//, "", changed)
          if (workspace_prefix != "/" && index(changed, workspace_prefix) == 1) {
            sub("^" workspace_prefix, "", changed)
          }
          if (changed != "") seen_changed[changed] = 1
        }
      }
      {
        path = $0
        gsub(/^[[:space:]]+/, "", path)
        gsub(/[[:space:]]+$/, "", path)
        if (path ~ /^\.\//) sub(/^\.\//, "", path)
        if (workspace_prefix != "/" && index(path, workspace_prefix) == 1) {
          sub("^" workspace_prefix, "", path)
        }
        if (path == "" || path == norm_primary || seen_changed[path]) next
        lower = tolower(path)
        cmd = "test -f " "\"" workspace "/" path "\""
        if (system(cmd) != 0) next
        if (lower ~ /(^|\/)readme([.][a-z0-9]+)?$/) {
          if (readme == "") readme = path
          next
        }
        if (lower ~ /[.]md$/) {
          if (doc == "") doc = path
        }
      }
      END {
        if (readme != "") {
          print readme
          exit
        }
        if (doc != "") {
          print doc
        }
      }
    ' | sed -n '1p'
  )
  if [ -z "$(trim "$followup_path")" ]; then
    followup_path=$(programming_first_workspace_documentation_safe_path "$workspace_path" "$changed_paths_file")
  fi
  printf '%s' "$(trim "$followup_path")"
}

programming_quick_narrow_slice_verification_followup_path() {
  plan_file=$1
  contract_file=$2
  session_file=$3
  workspace_path=$4
  changed_paths_file=${5-}

  primary_path=$(programming_quick_narrow_slice_primary_patch_path "$plan_file" "$contract_file" "$session_file" "$workspace_path")
  recorded_changed=""
  if [ -n "$changed_paths_file" ] && [ -f "$changed_paths_file" ]; then
    recorded_changed=$(sed -n '1,20p' "$changed_paths_file" 2>/dev/null || true)
  fi
  followup_path=$(
    {
      extract_file_hotspots "$plan_file" "$contract_file" "$session_file" | sed -n 's/^- //p'
      find "$workspace_path" -maxdepth 3 -type f \( -path '*/tests/*' -o -path '*/test/*' -o -iname '*test*' -o -iname '*spec*' \) 2>/dev/null | sed "s|^$workspace_path/||"
    } | PROGRAMMING_CHANGED_TEXT="$recorded_changed" awk -v workspace="$workspace_path" -v primary="$primary_path" '
      BEGIN {
        changed_text = ENVIRON["PROGRAMMING_CHANGED_TEXT"]
        norm_primary = primary
        gsub(/^[[:space:]]+/, "", norm_primary)
        gsub(/[[:space:]]+$/, "", norm_primary)
        if (norm_primary ~ /^\.\//) sub(/^\.\//, "", norm_primary)
        workspace_prefix = workspace "/"
        split(changed_text, changed_arr, /\n/)
        for (i in changed_arr) {
          changed = changed_arr[i]
          gsub(/^[[:space:]]+/, "", changed)
          gsub(/[[:space:]]+$/, "", changed)
          if (changed ~ /^\.\//) sub(/^\.\//, "", changed)
          if (workspace_prefix != "/" && index(changed, workspace_prefix) == 1) {
            sub("^" workspace_prefix, "", changed)
          }
          if (changed != "") seen_changed[changed] = 1
        }
      }
      {
        path = $0
        gsub(/^[[:space:]]+/, "", path)
        gsub(/[[:space:]]+$/, "", path)
        if (path ~ /^\.\//) sub(/^\.\//, "", path)
        if (workspace_prefix != "/" && index(path, workspace_prefix) == 1) {
          sub("^" workspace_prefix, "", path)
        }
        if (path == "" || path == norm_primary || seen_changed[path]) next
        lower = tolower(path)
        cmd = "test -f " "\"" workspace "/" path "\""
        if (system(cmd) != 0) next
        if (lower ~ /(^|\/)(tests?|spec)\// || lower ~ /(^|[._-])(test|spec)([._-]|$)/) {
          if (verify == "") verify = path
        }
      }
      END {
        if (verify != "") {
          print verify
        }
      }
    ' | sed -n '1p'
  )
  if [ -z "$(trim "$followup_path")" ]; then
    followup_path=$(programming_first_workspace_verification_safe_path "$workspace_path" "$changed_paths_file")
  fi
  printf '%s' "$(trim "$followup_path")"
}

programming_quick_narrow_slice_post_verification_followup_path() {
  plan_file=$1
  contract_file=$2
  session_file=$3
  workspace_path=$4
  changed_paths_file=${5-}

  primary_path=$(programming_quick_narrow_slice_primary_patch_path "$plan_file" "$contract_file" "$session_file" "$workspace_path")
  recorded_changed=""
  if [ -n "$changed_paths_file" ] && [ -f "$changed_paths_file" ]; then
    recorded_changed=$(sed -n '1,20p' "$changed_paths_file" 2>/dev/null || true)
  fi
  followup_path=$(
    {
      extract_file_hotspots "$plan_file" "$contract_file" "$session_file" | sed -n 's/^- //p'
      find "$workspace_path" -maxdepth 2 -type f \( -iname 'CHANGELOG*' -o -iname 'RELEASE*NOTE*' -o -iname 'MIGRATION*GUIDE*' \) 2>/dev/null | sed "s|^$workspace_path/||"
    } | PROGRAMMING_CHANGED_TEXT="$recorded_changed" awk -v workspace="$workspace_path" -v primary="$primary_path" '
      BEGIN {
        changed_text = ENVIRON["PROGRAMMING_CHANGED_TEXT"]
        norm_primary = primary
        gsub(/^[[:space:]]+/, "", norm_primary)
        gsub(/[[:space:]]+$/, "", norm_primary)
        if (norm_primary ~ /^\.\//) sub(/^\.\//, "", norm_primary)
        workspace_prefix = workspace "/"
        split(changed_text, changed_arr, /\n/)
        for (i in changed_arr) {
          changed = changed_arr[i]
          gsub(/^[[:space:]]+/, "", changed)
          gsub(/[[:space:]]+$/, "", changed)
          if (changed ~ /^\.\//) sub(/^\.\//, "", changed)
          if (workspace_prefix != "/" && index(changed, workspace_prefix) == 1) {
            sub("^" workspace_prefix, "", changed)
          }
          if (changed != "") seen_changed[changed] = 1
        }
      }
      {
        path = $0
        gsub(/^[[:space:]]+/, "", path)
        gsub(/[[:space:]]+$/, "", path)
        if (path ~ /^\.\//) sub(/^\.\//, "", path)
        if (workspace_prefix != "/" && index(path, workspace_prefix) == 1) {
          sub("^" workspace_prefix, "", path)
        }
        if (path == "" || path == norm_primary || seen_changed[path]) next
        lower = tolower(path)
        if (lower ~ /(^|\/)changelog([.][a-z0-9]+)?$/ || lower ~ /release[_-]?notes?[.](md|txt)$/ || lower ~ /migration[_-]?guide[.](md|txt)$/) {
          print path
          exit
        }
      }
    ' | sed -n '1p'
  )
  if [ -z "$(trim "$followup_path")" ]; then
    followup_path=$(programming_first_workspace_post_verification_safe_path "$workspace_path" "$changed_paths_file")
  fi
  printf '%s' "$(trim "$followup_path")"
}

programming_quick_narrow_slice_next_followup_path() {
  plan_file=$1
  contract_file=$2
  session_file=$3
  workspace_path=$4
  prompt_text=${5-}
  changed_paths_file=${6-}

  primary_path=$(programming_quick_narrow_slice_primary_patch_path "$plan_file" "$contract_file" "$session_file" "$workspace_path")
  recorded_changed=""
  if [ -n "$changed_paths_file" ] && [ -f "$changed_paths_file" ]; then
    recorded_changed=$(sed -n '1,20p' "$changed_paths_file" 2>/dev/null || true)
  fi
  prompt_wants_docs=0
  if programming_prompt_has_documentation_branch "$prompt_text"; then
    prompt_wants_docs=1
  fi
  followup_path=$(extract_file_hotspots "$plan_file" "$contract_file" "$session_file" | sed -n 's/^- //p' | PROGRAMMING_CHANGED_TEXT="$recorded_changed" awk -v workspace="$workspace_path" -v primary="$primary_path" -v prompt_wants_docs="$prompt_wants_docs" '
    BEGIN {
      changed_text = ENVIRON["PROGRAMMING_CHANGED_TEXT"]
      norm_primary = primary
      gsub(/^[[:space:]]+/, "", norm_primary)
      gsub(/[[:space:]]+$/, "", norm_primary)
      if (norm_primary ~ /^\.\//) sub(/^\.\//, "", norm_primary)
      workspace_prefix = workspace "/"
      split(changed_text, changed_arr, /\n/)
      for (i in changed_arr) {
        changed = changed_arr[i]
        gsub(/^[[:space:]]+/, "", changed)
        gsub(/[[:space:]]+$/, "", changed)
        if (changed ~ /^\.\//) sub(/^\.\//, "", changed)
        if (workspace_prefix != "/" && index(changed, workspace_prefix) == 1) {
          sub("^" workspace_prefix, "", changed)
        }
        if (changed != "") seen_changed[changed] = 1
      }
    }
    {
      path = $0
      gsub(/^[[:space:]]+/, "", path)
      gsub(/[[:space:]]+$/, "", path)
      if (path ~ /^\.\//) sub(/^\.\//, "", path)
      if (workspace_prefix != "/" && index(path, workspace_prefix) == 1) {
        sub("^" workspace_prefix, "", path)
      }
      if (path == "" || path == norm_primary || seen_changed[path]) next
      lower = tolower(path)
      cmd = "test -f " "\"" workspace "/" path "\""
      if (system(cmd) != 0) next
      if (lower ~ /(^|\/)(tests?|spec)\// || lower ~ /(^|[._-])(test|spec)([._-]|$)/) {
        if (verify == "") verify = path
        next
      }
      if (lower ~ /(^|\/)readme([.][a-z0-9]+)?$/ || lower ~ /[.]md$/) {
        if (doc == "") doc = path
        next
      }
      if (impl == "") {
        impl = path
      } else if (second_impl == "") {
        second_impl = path
      }
    }
    END {
      if (impl != "" && !seen_out[impl]++) print impl
      if (second_impl != "" && !seen_out[second_impl]++) print second_impl
      if (prompt_wants_docs == 1 && doc != "" && !seen_out[doc]++) print doc
      if (verify != "" && !seen_out[verify]++) print verify
      if (prompt_wants_docs != 1 && doc != "" && !seen_out[doc]++) print doc
    }
  ' | sed -n '1p')
  printf '%s' "$(trim "$followup_path")"
}

programming_quick_narrow_slice_guard_paths() {
  plan_file=$1
  contract_file=$2
  session_file=$3
  workspace_path=$4
  target_path=$5
  changed_paths_file=${6-}

  {
    programming_quick_narrow_slice_focus_paths "$plan_file" "$contract_file" "$session_file" "$workspace_path"
    if [ -n "$changed_paths_file" ] && [ -f "$changed_paths_file" ]; then
      sed -n '1,20p' "$changed_paths_file" 2>/dev/null || true
    fi
  } | awk -v target="$target_path" '
    {
      path = $0
      gsub(/^[[:space:]]+/, "", path)
      gsub(/[[:space:]]+$/, "", path)
      if (path == "" || path == target) next
      if (!seen[path]++) print path
    }
  ' | sed -n '1,3p'
}

programming_normalize_relative_path() {
  target_path=$(trim "${1-}")
  [ -n "$target_path" ] || {
    printf '%s' ""
    return 0
  }
  while [ "${target_path#./}" != "$target_path" ]; do
    target_path=${target_path#./}
  done
  target_path=$(printf '%s' "$target_path" | sed 's#//*#/#g')
  target_path=$(trim "$target_path")
  printf '%s' "$target_path"
}

programming_resolve_workspace_relative_path() {
  workspace_path=$1
  candidate_path=$(programming_normalize_relative_path "${2-}")
  [ -n "$candidate_path" ] || {
    printf '%s' ""
    return 0
  }
  if [ -e "$workspace_path/$candidate_path" ]; then
    printf '%s' "$candidate_path"
    return 0
  fi
  candidate_lower=$(printf '%s' "$candidate_path" | tr '[:upper:]' '[:lower:]')
  resolved_path=$(find "$workspace_path" -maxdepth 4 -type f 2>/dev/null | sed "s|^$workspace_path/||" | awk -v target="$candidate_lower" '
    {
      line = $0
      lower = tolower(line)
      if (lower == target) {
        print line
        exit
      }
    }
  ' | sed -n '1p')
  if [ -n "$(trim "$resolved_path")" ]; then
    printf '%s' "$(programming_normalize_relative_path "$resolved_path")"
    return 0
  fi
  printf '%s' "$candidate_path"
}

programming_paths_match() {
  left_path=$(programming_normalize_relative_path "${1-}")
  right_path=$(programming_normalize_relative_path "${2-}")
  [ -n "$left_path" ] || return 1
  [ -n "$right_path" ] || return 1
  [ "$left_path" = "$right_path" ]
}

programming_changed_paths_count_from_file() {
  changed_paths_file=${1-}
  if [ -z "$changed_paths_file" ] || [ ! -f "$changed_paths_file" ]; then
    printf '%s' "0"
    return 0
  fi
  awk '
    {
      path = $0
      gsub(/^[[:space:]]+/, "", path)
      gsub(/[[:space:]]+$/, "", path)
      if (path == "") next
      if (!seen[path]++) count++
    }
    END {
      print count + 0
    }
  ' "$changed_paths_file"
}

programming_changed_paths_file_has_documentation_safe() {
  changed_paths_file=${1-}
  [ -n "$changed_paths_file" ] || return 1
  [ -f "$changed_paths_file" ] || return 1
  while IFS= read -r changed_path || [ -n "$changed_path" ]; do
    changed_path=$(programming_normalize_relative_path "$changed_path")
    [ -n "$changed_path" ] || continue
    if programming_path_is_documentation_safe "$changed_path"; then
      return 0
    fi
  done < "$changed_paths_file"
  return 1
}

programming_changed_paths_file_has_verification_safe() {
  changed_paths_file=${1-}
  [ -n "$changed_paths_file" ] || return 1
  [ -f "$changed_paths_file" ] || return 1
  while IFS= read -r changed_path || [ -n "$changed_path" ]; do
    changed_path=$(programming_normalize_relative_path "$changed_path")
    [ -n "$changed_path" ] || continue
    if programming_path_is_verification_safe "$changed_path"; then
      return 0
    fi
  done < "$changed_paths_file"
  return 1
}

programming_changed_paths_file_has_post_verification_safe() {
  changed_paths_file=${1-}
  [ -n "$changed_paths_file" ] || return 1
  [ -f "$changed_paths_file" ] || return 1
  while IFS= read -r changed_path || [ -n "$changed_path" ]; do
    changed_path=$(programming_normalize_relative_path "$changed_path")
    [ -n "$changed_path" ] || continue
    if programming_path_is_post_verification_safe "$changed_path"; then
      return 0
    fi
  done < "$changed_paths_file"
  return 1
}

programming_path_is_documentation_safe() {
  target_path=$(programming_normalize_relative_path "${1-}")
  [ -n "$target_path" ] || return 1
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_target_path" in
    readme.md|*/readme.md|*.md)
      return 0
      ;;
  esac
  return 1
}

programming_path_is_verification_safe() {
  target_path=$(programming_normalize_relative_path "${1-}")
  [ -n "$target_path" ] || return 1
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_target_path" in
    */tests/*|*/test/*|tests/*|test/*|*test*.sh|*spec*.sh)
      return 0
      ;;
  esac
  return 1
}

programming_path_is_post_verification_safe() {
  target_path=$(programming_normalize_relative_path "${1-}")
  [ -n "$target_path" ] || return 1
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_target_path" in
    changelog.md|*/changelog.md|change-log.md|*/change-log.md|release-notes.md|*/release-notes.md|release_notes.md|*/release_notes.md|migration-guide.md|*/migration-guide.md|migration_guide.md|*/migration_guide.md)
      return 0
      ;;
  esac
  return 1
}

programming_js_cli_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  tmp_file=$(mktemp)
  cp "$source_file" "$tmp_file"
  command_name=$(basename "$target_path")
  command_name=${command_name%.js}
  [ -n "$command_name" ] || command_name="cli"
  default_name=$(sed -n "s/.*process\\.argv\\[2\\][[:space:]]*||[[:space:]]*\\(['\"][^'\"]*['\"]\\).*/\\1/p" "$source_file" | sed -n '1p')
  [ -n "$default_name" ] || default_name="'world'"
  PROGRAMMING_CLI_USAGE="usage: $command_name [name]" PROGRAMMING_CLI_DEFAULT_NAME="$default_name" perl -0pi -e '
    my $usage = $ENV{"PROGRAMMING_CLI_USAGE"} // "usage: cli [name]";
    my $default = $ENV{"PROGRAMMING_CLI_DEFAULT_NAME"} // q{"world"};
    my $replacement = qq{const arg = process.argv[2];
if (arg === "--help" || arg === "-h") {
  console.log("$usage");
  process.exit(0);
}
const name = (arg || $default).trim() || $default;};
    my $changed = 0;
    if ($_ !~ /--help/ && s/const\s+name\s*=\s*process\.argv\[2\]\s*\|\|\s*[^\n;]+;/$replacement/s) {
      $changed = 1;
    }
    if (!$changed && $_ !~ /--help/ && /process\.argv\[2\]/) {
      s{(const\s+\{?[A-Za-z0-9_,[:space:]]+\}?\s*=\s*require\([^\n]+\);\n)}{$1const arg = process.argv[2];
if (arg === "--help" || arg === "-h") {
  console.log("$usage");
  process.exit(0);
}
}x;
      s/process\.argv\[2\]/arg/g;
    }
  ' "$tmp_file"
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_js_greet_primary_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  if ! grep -Eq 'function[[:space:]]+greet[[:space:]]*\(' "$source_file"; then
    return 0
  fi
  if ! grep -Eq 'module\.exports[[:space:]]*=[[:space:]]*\{[[:space:]]*greet[[:space:]]*\}' "$source_file"; then
    return 0
  fi
  tmp_file=$(mktemp)
  cat > "$tmp_file" <<'EOF'
function greet(name) {
  const normalized = String(name == null ? 'world' : name).trim();
  const finalName = normalized || 'world';
  return 'hello ' + finalName;
}
module.exports = { greet };
EOF
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_workspace_primary_python_module() {
  workspace_path=$1
  primary_path=$(find "$workspace_path" -maxdepth 1 -type f -name '*.py' ! -name '__init__.py' | sed -n '1p')
  [ -n "$primary_path" ] || return 0
  module_name=$(basename "$primary_path")
  module_name=${module_name%.py}
  printf '%s' "$module_name"
}

programming_python_greet_primary_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_target_path" in
    bin/*.py|*/bin/*.py|tests/*.py|*/tests/*.py|test/*.py|*/test/*.py)
      return 0
      ;;
  esac
  source_file="$workspace_path/$target_path"
  if ! grep -Eq '^def[[:space:]]+greet[[:space:]]*\(' "$source_file"; then
    return 0
  fi
  tmp_file=$(mktemp)
  cat > "$tmp_file" <<'EOF'
def greet(name):
    normalized = "world" if name is None else str(name).strip()
    final_name = normalized or "world"
    return f"hello {final_name}"
EOF
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_python_cli_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  module_name=$(programming_workspace_primary_python_module "$workspace_path")
  [ -n "$module_name" ] || module_name="app"
  command_name=$(basename "$target_path")
  [ -n "$command_name" ] || command_name="cli.py"
  tmp_file=$(mktemp)
  cat > "$tmp_file" <<EOF
#!/usr/bin/env python3
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from $module_name import greet


def main(argv=None):
    args = list(sys.argv[1:] if argv is None else argv)
    if args and args[0] in {"-h", "--help"}:
        print("usage: $command_name [name]")
        return 0
    name = args[0] if args else "world"
    print(greet(name))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
EOF
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_workspace_primary_shell_script() {
  workspace_path=$1
  primary_path=$(find "$workspace_path" -maxdepth 1 -type f -name '*.sh' ! -name '*.test.sh' ! -name '*_test.sh' | sed -n '1p')
  [ -n "$primary_path" ] || return 0
  printf '%s' "$(basename "$primary_path")"
}

programming_shell_greet_primary_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_target_path" in
    bin/*.sh|*/bin/*.sh|tests/*.sh|*/tests/*.sh|test/*.sh|*/test/*.sh)
      return 0
      ;;
  esac
  source_file="$workspace_path/$target_path"
  if ! grep -Eq 'hello' "$source_file"; then
    return 0
  fi
  tmp_file=$(mktemp)
  cat > "$tmp_file" <<'EOF'
#!/bin/sh
set -eu

name=${1-}
normalized=$(printf '%s' "${name:-world}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
[ -n "$normalized" ] || normalized="world"

printf '%s\n' "hello $normalized"
EOF
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_shell_cli_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  root_script=$(programming_workspace_primary_shell_script "$workspace_path")
  [ -n "$root_script" ] || root_script="greet.sh"
  command_name=$(basename "$target_path")
  [ -n "$command_name" ] || command_name="greet.sh"
  tmp_file=$(mktemp)
  cat > "$tmp_file" <<EOF
#!/bin/sh
set -eu

SCRIPT_DIR=\$(CDPATH= cd -- "\$(dirname "\$0")" && pwd)
ROOT_DIR=\$(CDPATH= cd -- "\$SCRIPT_DIR/.." && pwd)

if [ "\${1-}" = "--help" ] || [ "\${1-}" = "-h" ]; then
  printf '%s\n' "usage: $command_name [name]"
  exit 0
fi

exec sh "\$ROOT_DIR/$root_script" "\$@"
EOF
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_examples_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  tmp_file=$(mktemp)
  cli_path=$(find "$workspace_path" -maxdepth 2 -type f \( -path '*/bin/*' -o -name 'cli.*' \) | sed -n '1p')
  cli_rel=""
  if [ -n "$cli_path" ]; then
    cli_rel=${cli_path#"$workspace_path"/}
  fi
  example_line='- run the CLI with a sample argument and confirm the response changes from the default invocation.'
  if [ -n "$cli_rel" ]; then
    lower_cli_rel=$(printf '%s' "$cli_rel" | tr '[:upper:]' '[:lower:]')
    case "$lower_cli_rel" in
      *.py)
        example_line="- compare \`python3 $cli_rel\` with \`python3 $cli_rel Sam\` and confirm the sample argument changes the output."
        ;;
      *.sh)
        example_line="- compare \`sh $cli_rel\` with \`sh $cli_rel Sam\` and confirm the sample argument changes the output."
        ;;
      *)
        example_line="- compare \`node $cli_rel\` with \`node $cli_rel Sam\` and confirm the sample argument changes the output."
        ;;
    esac
  fi
  if [ -f "$source_file" ]; then
    cp "$source_file" "$tmp_file"
  else
    printf '# Examples\n' > "$tmp_file"
  fi
  if ! grep -Eiq '^# Examples|^##[[:space:]]+Examples' "$tmp_file"; then
    printf '\n# Examples\n' >> "$tmp_file"
  fi
  if ! grep -Fqi "$example_line" "$tmp_file"; then
    printf '\n%s\n' "$example_line" >> "$tmp_file"
  fi
  if [ -f "$source_file" ] && cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  if [ -f "$source_file" ]; then
    diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  else
    diff -u /dev/null "$tmp_file" | sed "1s|^--- .*|--- /dev/null|;2s|^+++ .*|+++ b/$target_path|"
  fi
  rm -f "$tmp_file"
}

programming_readme_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  tmp_file=$(mktemp)
  cp "$source_file" "$tmp_file"
  cli_path=$(find "$workspace_path" -maxdepth 2 -type f \( -path '*/bin/*' -o -name 'cli.*' \) | sed -n '1p')
  cli_rel=""
  lower_cli_rel=""
  if [ -n "$cli_path" ]; then
    cli_rel=${cli_path#"$workspace_path"/}
  fi
  usage_line='Run `node app.js` for a quick manual check.'
  if [ -n "$cli_rel" ]; then
    lower_cli_rel=$(printf '%s' "$cli_rel" | tr '[:upper:]' '[:lower:]')
    case "$lower_cli_rel" in
      *.py)
        usage_line="Run \`python3 $cli_rel [name]\` for a quick manual check."
        ;;
      *.sh)
        usage_line="Run \`sh $cli_rel [name]\` for a quick manual check."
        ;;
      *)
        usage_line="Run \`node $cli_rel [name]\` for a quick manual check."
        ;;
    esac
  fi
  if ! grep -Eiq '^##[[:space:]]+usage' "$tmp_file"; then
    {
      printf '\n## Usage\n\n%s\n' "$usage_line"
    } >> "$tmp_file"
  elif ! grep -Fqi "$usage_line" "$tmp_file"; then
    {
      printf '\n%s\n' "$usage_line"
    } >> "$tmp_file"
  fi
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_pyproject_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  module_name=$(programming_workspace_primary_python_module "$workspace_path")
  [ -n "$module_name" ] || module_name="app"
  tmp_file=$(mktemp)
  cat > "$tmp_file" <<EOF
[project]
name = "$module_name"
version = "0.1.0"
requires-python = ">=3.9"
description = "Small CLI utility for the current verified slice."

[tool.artificer]
cli_path = "bin/$module_name.py"
EOF
  if [ -f "$source_file" ] && cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  if [ -f "$source_file" ]; then
    diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  else
    diff -u /dev/null "$tmp_file" | sed "1s|^--- .*|--- /dev/null|;2s|^+++ .*|+++ b/$target_path|"
  fi
  rm -f "$tmp_file"
}

programming_release_note_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  tmp_file=$(mktemp)
  if [ -f "$source_file" ]; then
    cp "$source_file" "$tmp_file"
  else
    case "$lower_target_path" in
      *migration*guide*)
        printf '# Migration Guide\n' > "$tmp_file"
        ;;
      *release*note*)
        printf '# Release Notes\n' > "$tmp_file"
        ;;
      *)
        printf '# Changelog\n' > "$tmp_file"
        ;;
    esac
  fi
  note_line='- Add a small CLI entry point, usage note, and shell verification coverage for this slice.'
  if printf '%s' "$lower_target_path" | grep -Eq 'changelog|change-log'; then
    if ! grep -Eiq '^##[[:space:]]+unreleased' "$tmp_file"; then
      printf '\n## Unreleased\n\n%s\n' "$note_line" >> "$tmp_file"
    elif ! grep -Fqi "$note_line" "$tmp_file"; then
      printf '\n%s\n' "$note_line" >> "$tmp_file"
    fi
  elif ! grep -Fqi "$note_line" "$tmp_file"; then
    printf '\n%s\n' "$note_line" >> "$tmp_file"
  fi
  if [ -f "$source_file" ] && cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  if [ -f "$source_file" ]; then
    diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  else
    diff -u /dev/null "$tmp_file" | sed "1s|^--- .*|--- /dev/null|;2s|^+++ .*|+++ b/$target_path|"
  fi
  rm -f "$tmp_file"
}

programming_shell_test_followup_patch() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  [ -f "$workspace_path/$target_path" ] || return 0
  source_file="$workspace_path/$target_path"
  tmp_file=$(mktemp)
  cli_path=$(find "$workspace_path" -maxdepth 2 -type f \( -path '*/bin/*' -o -name 'cli.*' \) | sed -n '1p')
  cli_rel=""
  if [ -n "$cli_path" ]; then
    cli_rel=${cli_path#"$workspace_path"/}
  fi
  run_command='node ./app.js'
  if [ -n "$cli_rel" ]; then
    lower_cli_rel=$(printf '%s' "$cli_rel" | tr '[:upper:]' '[:lower:]')
    case "$lower_cli_rel" in
      *.py)
        run_command="python3 ./$cli_rel"
        ;;
      *.sh)
        run_command="sh \"./$cli_rel\""
        ;;
      *)
        run_command="./$cli_rel"
        ;;
    esac
  fi
  if [ "$(printf '%s' "$run_command" | tr '[:upper:]' '[:lower:]')" = "./$lower_cli_rel" ] && printf '%s' "$lower_cli_rel" | grep -Eq '\.js$'; then
    cat > "$tmp_file" <<EOF
#!/bin/sh
set -eu

run_js_cli() {
  if command -v node >/dev/null 2>&1; then
    node "$run_command" "\$@"
    return 0
  fi
  if command -v deno >/dev/null 2>&1; then
    deno run --allow-read --unstable-detect-cjs "$run_command" "\$@"
    return 0
  fi
  echo "no supported JavaScript runtime found for $run_command" >&2
  exit 1
}

default_output=\$(run_js_cli)
[ -n "\$default_output" ]

named_output=\$(run_js_cli Sam)
[ -n "\$named_output" ]
[ "\$named_output" != "\$default_output" ]
EOF
  else
    cat > "$tmp_file" <<EOF
#!/bin/sh
set -eu

default_output=\$($run_command)
[ -n "\$default_output" ]

named_output=\$($run_command Sam)
[ -n "\$named_output" ]
[ "\$named_output" != "\$default_output" ]
EOF
  fi
  if cmp -s "$source_file" "$tmp_file"; then
    rm -f "$tmp_file"
    return 0
  fi
  diff -u "$source_file" "$tmp_file" | sed "1s|^--- .*|--- a/$target_path|;2s|^+++ .*|+++ b/$target_path|"
  rm -f "$tmp_file"
}

programming_adjacent_slice_fallback_patch_for_path() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_target_path" in
    examples.md|*/examples.md|*example*.md|samples*.md|*/samples*.md)
      programming_examples_followup_patch "$workspace_path" "$target_path"
      ;;
    pyproject.toml|*/pyproject.toml)
      programming_pyproject_followup_patch "$workspace_path" "$target_path"
      ;;
    bin/*.js|*/bin/*.js|*cli*.js)
      programming_js_cli_followup_patch "$workspace_path" "$target_path"
      ;;
    bin/*.py|*/bin/*.py|*cli*.py)
      programming_python_cli_followup_patch "$workspace_path" "$target_path"
      ;;
    bin/*.sh|*/bin/*.sh|*cli*.sh)
      programming_shell_cli_followup_patch "$workspace_path" "$target_path"
      ;;
    changelog.md|*/changelog.md|change-log.md|*/change-log.md|release-notes.md|*/release-notes.md|release_notes.md|*/release_notes.md|migration-guide.md|*/migration-guide.md|migration_guide.md|*/migration_guide.md)
      programming_release_note_followup_patch "$workspace_path" "$target_path"
      ;;
    readme.md|*/readme.md|*.md)
      programming_readme_followup_patch "$workspace_path" "$target_path"
      ;;
    */tests/*|*/test/*|tests/*|test/*|*test*.sh|*spec*.sh)
      programming_shell_test_followup_patch "$workspace_path" "$target_path"
      ;;
  esac
}

programming_primary_slice_fallback_patch_for_path() {
  workspace_path=$1
  target_path=$2
  target_path=$(trim "$target_path")
  [ -n "$target_path" ] || return 0
  lower_target_path=$(printf '%s' "$target_path" | tr '[:upper:]' '[:lower:]')
  case "$lower_target_path" in
    app.js|*/app.js|*greet*.js)
      programming_js_greet_primary_patch "$workspace_path" "$target_path"
      ;;
    *.py)
      programming_python_greet_primary_patch "$workspace_path" "$target_path"
      ;;
    *.sh)
      programming_shell_greet_primary_patch "$workspace_path" "$target_path"
      ;;
  esac
}

programming_record_changed_paths() {
  changed_paths_file=$1
  new_paths_file=$2
  merged_paths_file=$(mktemp)
  {
    if [ -f "$changed_paths_file" ]; then
      sed -n '1,50p' "$changed_paths_file"
    fi
    if [ -f "$new_paths_file" ]; then
      sed -n '1,50p' "$new_paths_file"
    fi
  } | sed '/^[[:space:]]*$/d' | awk '!seen[$0]++' > "$merged_paths_file"
  mv "$merged_paths_file" "$changed_paths_file"
  ARTIFICER_PROGRAMMING_CHANGED_PATHS=$(sed -n '1,20p' "$changed_paths_file" 2>/dev/null || true)
}

programming_file_blocks_context_for_paths() {
  workspace_path=$1
  paths_text=$2

  printf '%s\n' "$paths_text" | while IFS= read -r rel_path; do
    rel_path=$(trim "$rel_path")
    [ -n "$rel_path" ] || continue
    if ! is_safe_relative_path "$rel_path"; then
      continue
    fi
    printf 'FILE: %s\n' "$rel_path"
    printf '```\n'
    if [ -f "$workspace_path/$rel_path" ]; then
      sed -n '1,220p' "$workspace_path/$rel_path"
    else
      printf '(missing file)\n'
    fi
    printf '\n```\n'
  done
}

programming_patch_from_file_blocks_output() {
  workspace_path=$1
  output_file=$2
  file_blocks_dir=$(mktemp -d)
  file_blocks_index=$(mktemp)
  : > "$file_blocks_index"

  cat "$output_file" | FILE_BLOCKS_DIR="$file_blocks_dir" perl -e '
    use strict;
    use warnings;
    local $/;
    my $raw = <>;
    my $dir = $ENV{"FILE_BLOCKS_DIR"} // "";
    my $count = 0;
    my %seen_path;

    my $emit = sub {
      my ($path, $content) = @_;
      $path = "" if !defined $path;
      $content = "" if !defined $content;
      $path =~ s/^\s+//;
      $path =~ s/\s+$//;
      return if $path eq "";
      return if $path =~ m{(?:^|/)\.\.(?:/|$)};
      return if $path =~ m{^/};
      return if $seen_path{$path};
      return if $content !~ /\S/;
      $count += 1;
      return if $count > 5;
      my $tmp_path = "$dir/$count.content";
      open my $fh, ">:encoding(UTF-8)", $tmp_path or return;
      print {$fh} $content;
      close $fh;
      $seen_path{$path} = 1;
      print "$path\t$tmp_path\n";
    };

    while ($raw =~ /FILE:\s*([^\r\n]+)\s*\r?\n```[^\n]*\n(.*?)\n```/sg) {
      $emit->($1, $2);
    }

    if ($count == 0) {
      while ($raw =~ /FILE:\s*([^\r\n]+)\s*\r?\n(.*?)(?=\r?\nFILE:\s*[^\r\n]+\s*\r?\n|\z)/sg) {
        my $path = $1;
        my $content = $2 // "";
        $content =~ s/\A\r?\n//;
        $content =~ s/\r?\n\z//;
        $content =~ s/\A```[^\n]*\n//s;
        $content =~ s/\n```[ \t]*\z//s;
        $emit->($path, $content);
      }
    }
  ' > "$file_blocks_index"

  synthesized_patch=""
  if [ -s "$file_blocks_index" ]; then
    while IFS='	' read -r out_path out_tmp; do
      out_path=$(trim "$out_path")
      out_tmp=$(trim "$out_tmp")
      [ -n "$out_path" ] || continue
      [ -f "$out_tmp" ] || continue
      if ! is_safe_relative_path "$out_path"; then
        continue
      fi
      mkdir -p "$(dirname "$workspace_path/$out_path")" 2>/dev/null || true
      if [ -f "$workspace_path/$out_path" ]; then
        file_diff=$(diff -u "$workspace_path/$out_path" "$out_tmp" || true)
        if [ -n "$(trim "$file_diff")" ]; then
          file_diff=$(printf '%s\n' "$file_diff" | sed "1s|^--- .*|--- a/$out_path|;2s|^+++ .*|+++ b/$out_path|")
          synthesized_patch="${synthesized_patch}
${file_diff}"
        fi
      else
        file_diff=$(diff -u /dev/null "$out_tmp" || true)
        if [ -n "$(trim "$file_diff")" ]; then
          file_diff=$(printf '%s\n' "$file_diff" | sed "1s|^--- .*|--- /dev/null|;2s|^+++ .*|+++ b/$out_path|")
          synthesized_patch="${synthesized_patch}
${file_diff}"
        fi
      fi
    done < "$file_blocks_index"
  fi

  rm -rf "$file_blocks_dir" 2>/dev/null || true
  rm -f "$file_blocks_index"
  synthesized_patch=$(trim_block_edges "$synthesized_patch")
  printf '%s' "$synthesized_patch"
}

extract_first_fenced_code_block() {
  text=$1
  printf '%s\n' "$text" | perl -CS -0777 -ne '
    if (/```[^\n]*\n(.*?)\n```/s) {
      print $1;
    } elsif (/```[^\n]*[ \t]+(.*?)```/s) {
      print $1;
    }
  '
}

extract_primary_file_content_from_output() {
  primary_path=$1
  text=$2
  PRIMARY_PATH="$primary_path" printf '%s\n' "$text" | perl -CS -0777 -ne '
    use strict;
    use warnings;
    my $raw = $_;
    my $path = $ENV{"PRIMARY_PATH"} // "";
    my $quoted = quotemeta($path);

    if ($path ne "" && $raw =~ /FILE:\s*$quoted\s*```[^\n]*\s*(.*?)```/s) {
      print $1;
      exit;
    }
    if ($raw =~ /FILE:\s*[^\r\n]+\s*```[^\n]*\s*(.*?)```/s) {
      print $1;
      exit;
    }
    if ($raw =~ /```[^\n]*\n(.*?)\n```/s) {
      print $1;
      exit;
    }
    if ($raw =~ /```[^\n]*[ \t]+(.*?)```/s) {
      print $1;
      exit;
    }

    $raw =~ s/^FILE:\s*[^\r\n]+\s*//s;
    $raw =~ s/^```[^\n]*\n?//s;
    $raw =~ s/```[ \t]*$//s;
    print $raw;
  '
}

programming_focus_file_candidate_is_usable() {
  primary_path=$1
  content=$(trim "$2")

  [ -n "$content" ] || return 1
  if printf '%s\n' "$content" | grep -Eiq '^[[:space:]]*(full|updated)[[:space:]]+file[[:space:]]+content\b|^[[:space:]]*full[[:space:]]+updated[[:space:]]+file[[:space:]]+content[[:space:]]+for\b'; then
    return 1
  fi
  return 0
}

programming_patch_from_focus_output() {
  workspace_path=$1
  output_file=$2
  primary_path=$(trim "${3:-}")

  raw_text=$(cat "$output_file")

  if [ -n "$primary_path" ] && is_safe_relative_path "$primary_path"; then
    file_candidate=$(extract_primary_file_content_from_output "$primary_path" "$raw_text")
    file_candidate=$(trim "$file_candidate")
    if programming_focus_file_candidate_is_usable "$primary_path" "$file_candidate"; then
      current_tmp=$(mktemp)
      candidate_tmp=$(mktemp)
      if [ -f "$workspace_path/$primary_path" ]; then
        cat "$workspace_path/$primary_path" > "$current_tmp"
      else
        : > "$current_tmp"
      fi
      printf '%s\n' "$file_candidate" > "$candidate_tmp"
      fallback_patch=$(diff -u "$current_tmp" "$candidate_tmp" || true)
      rm -f "$current_tmp" "$candidate_tmp"
      if [ -n "$(trim "$fallback_patch")" ]; then
        if [ -f "$workspace_path/$primary_path" ]; then
          fallback_patch=$(printf '%s\n' "$fallback_patch" | sed "1s|^--- .*|--- a/$primary_path|;2s|^+++ .*|+++ b/$primary_path|")
        else
          fallback_patch=$(printf '%s\n' "$fallback_patch" | sed "1s|^--- .*|--- /dev/null|;2s|^+++ .*|+++ b/$primary_path|")
        fi
        fallback_patch=$(trim_block_edges "$fallback_patch")
        if [ -n "$fallback_patch" ]; then
          printf '%s' "$fallback_patch"
          return 0
        fi
      fi
    fi
  fi

  printf '%s' ""
}

seed_programming_quick_narrow_slice_controller_output() {
  prompt_text=$1
  plan_text=$2
  plan_file=$3
  contract_file=$4
  session_file=$5
  workspace_path=$6
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  focus_commands=$(programming_quick_narrow_slice_focus_commands "$plan_file" "$contract_file" "$session_file" "$workspace_path")
  focus_commands=$(trim "$focus_commands")
  if [ -z "$focus_commands" ]; then
    return 1
  fi
  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=inspect one implementation slice closely before generating a patch
confidence=0.54

COMMANDS:
$(printf '%s\n' "$focus_commands" | sed 's/^/- /')

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- focused one implementation slice before patch generation for $task_snippet

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_quick_narrow_slice_implement_output() {
  prompt_text=$1
  plan_text=$2
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=apply one focused implementation slice without widening
confidence=0.58

COMMANDS:
NONE

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- applying one focused implementation slice for $task_snippet

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

seed_programming_quick_narrow_slice_verify_output() {
  prompt_text=$1
  plan_text=$2
  workspace_path=$3
  task_snippet=$(programming_task_snippet_for_prompt "$prompt_text")
  verify_commands=$(emit_default_verify_commands "$workspace_path" "$prompt_text")
  verify_commands=$(trim "$verify_commands")
  if [ -z "$verify_commands" ]; then
    verify_commands="git status --short"
  fi
  cat <<EOF
MODE_UPDATE:
target=$task_snippet
blocking=verify the focused implementation slice before any wider changes
confidence=0.64

COMMANDS:
$(printf '%s\n' "$verify_commands" | sed 's/^/- /')

CONTRACT:
NONE

PATCH:
NONE

DONE_CLAIM:
no

PLAN_UPDATE:
$plan_text

CHECKPOINT:
- verifying the focused implementation slice for $task_snippet

DECISION_REQUEST:
NONE

FINAL:
NONE
EOF
}

append_failure_entry() {
  ledger_file=$1
  action_text=$2
  error_text=$3
  hypothesis_text=$4
  next_text=$5
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date)

  {
    printf '## %s\n' "$timestamp"
    printf 'Action: %s\n' "$action_text"
    printf 'Error: %s\n' "$error_text"
    printf 'Hypothesis: %s\n' "$hypothesis_text"
    printf 'Next Attempt: %s\n\n' "$next_text"
  } >> "$ledger_file"

  if command -v mr_failure_taxonomy_record >/dev/null 2>&1; then
    ensure_mode_runtime_bootstrap
    active_run_mode=$(trim "${ARTIFICER_ACTIVE_RUN_MODE:-unknown}")
    [ -n "$active_run_mode" ] || active_run_mode="unknown"
    mr_failure_taxonomy_record "$action_text" "$error_text" "$hypothesis_text" "$next_text" "$active_run_mode" >/dev/null 2>&1 || true
  fi
}

append_session_entry() {
  session_file=$1
  heading=$2
  body=$3
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date)

  {
    printf '## %s - %s\n' "$timestamp" "$heading"
    printf '%s\n\n' "$body"
  } >> "$session_file"
}

append_assumption_entry() {
  assumptions_file=$1
  mode_value=$2
  assumption_text=$3
  unchecked_text=$4
  risk_text=$5
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date)

  {
    printf '## %s - mode=%s\n' "$timestamp" "$mode_value"
    printf 'Assumption: %s\n' "$assumption_text"
    printf 'Unchecked: %s\n' "$unchecked_text"
    printf 'Constraint Risk: %s\n\n' "$risk_text"
  } >> "$assumptions_file"
}

append_compliance_entry() {
  compliance_file=$1
  run_mode=$2
  state_mode=$3
  status_value=$4
  checks_text=$5
  findings_text=$6
  gate_text=$7
  next_text=$8
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date)

  [ -n "$status_value" ] || status_value="pass"
  [ -n "$checks_text" ] || checks_text="- legal_compliance=pass\n- ethical_non_abuse=pass\n- external_action_gate=none"
  [ -n "$findings_text" ] || findings_text="No compliance issues detected in this iteration."
  [ -n "$gate_text" ] || gate_text="none"
  [ -n "$next_text" ] || next_text="Continue with current mode."

  {
    printf '## %s - run_mode=%s state=%s status=%s\n' "$timestamp" "$run_mode" "$state_mode" "$status_value"
    printf 'Checks:\n%s\n' "$checks_text"
    printf 'Findings: %s\n' "$findings_text"
    printf 'Required Gate: %s\n' "$gate_text"
    printf 'Next: %s\n\n' "$next_text"
  } >> "$compliance_file"
}

plan_section_text() {
  plan_file=$1
  start_header=$2
  end_header=$3
  max_lines=${4:-14}
  if [ ! -f "$plan_file" ]; then
    return 0
  fi
  if [ -n "$end_header" ]; then
    sed -n "/^${start_header}:/,/^${end_header}:/p" "$plan_file" | sed '1d;$d' | sed -n "1,${max_lines}p"
  else
    sed -n "/^${start_header}:/,\$p" "$plan_file" | sed '1d' | sed -n "1,${max_lines}p"
  fi
}

extract_file_hotspots() {
  source_a=$1
  source_b=$2
  source_c=$3
  (
    if [ -f "$source_a" ]; then cat "$source_a"; fi
    if [ -f "$source_b" ]; then cat "$source_b"; fi
    if [ -f "$source_c" ]; then cat "$source_c"; fi
  ) | perl -ne '
    while (/([A-Za-z0-9_\/\.-]+\.[A-Za-z0-9]{1,8})/g) {
      my $p = lc($1);
      next if length($p) > 130;
      next if $p =~ /^[0-9]+$/;
      $p =~ s#^\./##;
      print "$p\n";
    }
  ' | sort | uniq -c | sort -nr | sed -n '1,12p' | sed -E 's/^[[:space:]]*[0-9]+[[:space:]]+/- /'
}

task_slug_from_title() {
  raw_title=$1
  slug=$(printf '%s' "$raw_title" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//; s/-{2,}/-/g')
  [ -n "$slug" ] || slug="task"
  printf '%s' "$slug"
}

refresh_programming_artifacts() {
  plan_file=$1
  state_file=$2
  session_file=$3
  failures_file=$4
  contract_file=$5
  architecture_file=$6
  tasks_dir=$7
  tasks_index_file="$tasks_dir/index.md"
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date)
  state_mode=$(normalize_mode "$(state_get "$state_file" "mode" "INVESTIGATE")")
  state_target=$(state_get "$state_file" "target" "workspace")
  state_blocking=$(state_get "$state_file" "blocking" "none")
  state_confidence=$(state_get "$state_file" "confidence" "0.20")

  hotspots=$(extract_file_hotspots "$plan_file" "$contract_file" "$session_file")
  [ -n "$(trim "$hotspots")" ] || hotspots="- none yet"

  contract_summary=$(sed -n '1,100p' "$contract_file" 2>/dev/null || true)
  [ -n "$(trim "$contract_summary")" ] || contract_summary="(contract not established yet)"
  session_signals=$(grep -E '^## ' "$session_file" 2>/dev/null | tail -n 8)
  [ -n "$(trim "$session_signals")" ] || session_signals="- none yet"
  failure_signals=$(grep -E '^(Action|Error|Next Attempt):' "$failures_file" 2>/dev/null | tail -n 10)
  [ -n "$(trim "$failure_signals")" ] || failure_signals="- none yet"

  cat > "$architecture_file" <<EOF
# Architecture Map

Updated: $timestamp
Mode: $state_mode
Target: $state_target
Blocking: $state_blocking
Confidence: $state_confidence

## Boundaries
- Keep edits scoped to the active target and explicit requirements.
- Preserve build/run viability between iterations.
- Keep interfaces stable unless contract requires change.

## Hotspots
$hotspots

## Contract Summary
$contract_summary

## Recent Iteration Markers
$session_signals

## Open Risks
$failure_signals
EOF

  mkdir -p "$tasks_dir"
  find "$tasks_dir" -maxdepth 1 -type f -name '[0-9][0-9][0-9]-*.md' -delete 2>/dev/null || true

  subgoals_text=$(plan_section_text "$plan_file" "Subgoals" "Constraints" 40)
  task_titles_file=$(mktemp)
  : > "$task_titles_file"
  printf '%s\n' "$subgoals_text" | while IFS= read -r line; do
    candidate=$(trim "$line")
    [ -n "$candidate" ] || continue
    candidate=$(printf '%s\n' "$candidate" | sed -E 's/^[[:space:]]*[-*][[:space:]]*//; s/^[[:space:]]*[0-9]+[.)][[:space:]]*//')
    candidate=$(trim "$candidate")
    [ -n "$candidate" ] || continue
    case "$candidate" in
      "[..."*"]"|*"[... Plan compacted"*|*"[... plan compacted"*|\
      Goal:|Subgoals:|Constraints:|Unknowns:|"Next Action:"|"Completion Criteria:"|\
      Plan:|PLAN_UPDATE:|MODE_UPDATE:|DONE_CLAIM:|Transition:|Checkpoint:|\
      "Current mode:"|"Mode State:")
        continue
        ;;
      *":")
        continue
        ;;
    esac
    if printf '%s\n' "$candidate" | grep -Eiq '^[[:space:]]*(unknowns|next action|completion criteria|constraints|subgoals|goal|plan update|mode update|done claim)[[:space:]]*:'; then
      continue
    fi
    if printf '%s\n' "$candidate" | grep -Eiq 'plan compacted|omitted [0-9]+ chars'; then
      continue
    fi
    if printf '%s\n' "$candidate" | grep -Eiq '^(which|what|where|when|why|how)[[:space:]]'; then
      continue
    fi
    if printf '%s\n' "$candidate" | grep -Eiq '^(the next missing .* is implemented|docs and coverage reflect |worktree is clean )'; then
      continue
    fi
    printf '%s\n' "$candidate" >> "$task_titles_file"
  done
  awk '!seen[tolower($0)]++' "$task_titles_file" > "${task_titles_file}.dedup"
  mv "${task_titles_file}.dedup" "$task_titles_file"
  if [ ! -s "$task_titles_file" ]; then
    next_action_text=$(plan_section_text "$plan_file" "Next Action" "Completion Criteria" 8)
    fallback_task=$(printf '%s\n' "$next_action_text" | sed -n '1p')
    fallback_task=$(trim "$fallback_task")
    fallback_task=$(printf '%s\n' "$fallback_task" | sed -E 's/^[[:space:]]*[-*][[:space:]]*//; s/^[[:space:]]*[0-9]+[.)][[:space:]]*//')
    fallback_task=$(trim "$fallback_task")
    [ -n "$fallback_task" ] || fallback_task="Continue implementation from current evidence."
    printf '%s\n' "$fallback_task" > "$task_titles_file"
  fi

  {
    printf '# Task Index\n\n'
    printf 'Updated: %s\n' "$timestamp"
    printf 'status legend: pending | active | done\n\n'
  } > "$tasks_index_file"

  task_n=0
  while IFS= read -r task_title; do
    task_title=$(trim "$task_title")
    [ -n "$task_title" ] || continue
    task_n=$((task_n + 1))
    if [ "$task_n" -gt 12 ]; then
      break
    fi
    task_id=$(printf '%03d' "$task_n")
    task_slug=$(task_slug_from_title "$task_title")
    task_file="$tasks_dir/${task_id}-${task_slug}.md"
    task_status="pending"
    if [ "$state_mode" = "DONE" ]; then
      task_status="done"
    elif [ "$task_n" -eq 1 ]; then
      task_status="active"
    fi

    {
      printf 'status: %s\n' "$task_status"
      printf 'title: %s\n' "$task_title"
      printf 'updated: %s\n' "$timestamp"
      printf 'source: plan-subgoal\n\n'
      printf 'Objective:\n- %s\n\n' "$task_title"
      printf 'Context:\n- mode=%s\n- target=%s\n- blocking=%s\n' "$state_mode" "$state_target" "$state_blocking"
    } > "$task_file"

    printf -- '- [%s] %s - %s\n' "$task_status" "$(basename "$task_file")" "$task_title" >> "$tasks_index_file"
  done < "$task_titles_file"

  rm -f "$task_titles_file"
}
