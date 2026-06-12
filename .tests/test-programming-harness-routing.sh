#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)

. "$root/hosted-web/cgi/lib/00-bootstrap.sh"
. "$root/hosted-web/cgi/lib/reasoning/30b-programming-branching.sh"
. "$root/hosted-web/cgi/lib/runtime/intelligence_core/40e1-model-routing-events.sh"
. "$root/hosted-web/cgi/lib/runtime/intelligence_core/40e3-programming-quick-slices.sh"
. "$root/hosted-web/cgi/lib/runtime/40c-decisions.sh"

prompt=$(cat <<'EOF'
Make Good Citizen in ~/git/good-citizen-artificer according to this spec. Make it as an Android/iPhone native phone app using the wizardry-apps pipeline for that.
- Good Citizen is an obligation atlas.
- Good Citizen should be 100% fully to spec.
- Good Citizen should be a real product, not just scaffolding.
EOF
)

if ! programming_prompt_requests_broad_spec_implementation "$prompt"; then
  printf '%s\n' "broad spec app-build prompt should be recognized as full implementation work" >&2
  exit 1
fi

if ! programming_prompt_primary_action_is_implementation "$prompt"; then
  printf '%s\n' "broad spec app-build prompt should still count as an implementation request" >&2
  exit 1
fi

if programming_prompt_has_multiple_branches "$prompt"; then
  printf '%s\n' "broad spec app-build prompt should not be downgraded into deferred branch slicing" >&2
  exit 1
fi

if programming_prompt_has_documentation_branch "$prompt"; then
  printf '%s\n' "spec text should not be misread as an explicit documentation branch for broad build prompts" >&2
  exit 1
fi

if programming_prompt_has_verification_branch "$prompt"; then
  printf '%s\n' "spec text should not be misread as an explicit verification branch for broad build prompts" >&2
  exit 1
fi

if programming_prompt_prefers_bounded_narrow_execution "$prompt"; then
  printf '%s\n' "broad spec app-build prompt should stay on the full programming path" >&2
  exit 1
fi

if decision_prompt_missing_inputs_should_pause "$prompt" programming ""; then
  printf '%s\n' "broad spec app-build prompt should proceed with assumptions instead of pausing for generic missing-input decisions" >&2
  exit 1
fi
