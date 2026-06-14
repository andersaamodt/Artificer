#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
policy_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e4-policy-doc-vision-reasoning.sh"

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

. "$policy_file"

good_citizen_prompt='Build Good Citizen from SPEC.md as a native mobile app. It includes privacy modes, legal source records, compliance risk examples, policy explanations, retention controls, and full end-to-end validation evidence.'

if prompt_requires_high_risk_fail_closed "$good_citizen_prompt" "programming"; then
  printf '%s\n' "programming app specs with privacy/legal/compliance domain vocabulary must not trigger the fail-closed high-risk finalization gate" >&2
  exit 1
fi

goal_prompt='Pursue this active Artificer goal: Continue the existing Good Citizen project in this workspace without restarting it. Use the provided SPEC.md and current repo state as authoritative. Your target is a high-quality native mobile Good Citizen app, fully to spec, with source-backed implementation and honest end-to-end evidence. First inspect the repo, run its verification scripts, identify the strongest remaining blocker to real end-to-end quality, then make concrete progress.'

if prompt_requires_high_risk_fail_closed "$goal_prompt" "assistant"; then
  printf '%s\n' "persistent project-building goals must not trigger the fail-closed high-risk finalization gate merely because the app domain contains regulated concepts" >&2
  exit 1
fi

if ! prompt_requires_high_risk_fail_closed "Audit this auth flow for authorization bypass vulnerabilities before production deploy." "programming"; then
  printf '%s\n' "explicit security-sensitive programming work must still trigger the fail-closed high-risk gate" >&2
  exit 1
fi

if ! prompt_requires_high_risk_fail_closed "Review the incident response and privacy breach handling policy." "assistant"; then
  printf '%s\n' "non-programming high-risk policy work must still trigger the fail-closed high-risk gate" >&2
  exit 1
fi

if ! prompt_requires_high_risk_fail_closed "Check anything." "security-audit"; then
  printf '%s\n' "security-audit mode must always trigger the fail-closed high-risk gate" >&2
  exit 1
fi

printf '%s\n' "ok high-risk fail-closed gate is scoped for programming runs"
