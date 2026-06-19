#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
reasoning_lib="$repo_root/hosted-web/cgi/lib/reasoning/30d-task-specializations.sh"
run_flags="$repo_root/hosted-web/cgi/actions/run_parts/run-part-002.sh"
quick_flags="$repo_root/hosted-web/cgi/actions/run_parts/run-part-003.sh"
quick_route="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/00-quick-and-routing.sh"

. "$repo_root/hosted-web/cgi/lib/reasoning/30a-core-budget-normalization.sh"
. "$reasoning_lib"

prompt_prefers_identity_summary "Reply with one friendly sentence explaining what you are." || {
  printf '%s\n' "identity summary classifier missed explicit what-you-are prompt" >&2
  exit 1
}

prompt_prefers_identity_summary "Tell me about your Artificer capabilities" || {
  printf '%s\n' "identity summary classifier missed capabilities prompt" >&2
  exit 1
}

if prompt_prefers_identity_summary "Fix the app startup race in this workspace"; then
  printf '%s\n' "identity summary classifier captured a project work request" >&2
  exit 1
fi

response=$(identity_summary_response_for_prompt "Tell me about your Artificer capabilities")
case "$response" in
  *Artificer*local*governed*reasoning*trace*)
    ;;
  *)
    printf '%s\n' "identity summary response should be concise, local, governed, and trace-hiding" >&2
    exit 1
    ;;
esac

grep -q 'identity_summary_prompt=0' "$run_flags" || {
  printf '%s\n' "run flags do not initialize identity_summary_prompt" >&2
  exit 1
}

grep -q 'prompt_prefers_identity_summary "$user_prompt"' "$run_flags" || {
  printf '%s\n' "run flags do not route identity summary prompts" >&2
  exit 1
}

if ! awk '
  /\[ "\$assay_run_profile" -ne 1 \] && \[ "\$identity_summary_prompt" = "1" \]/ { saw_final_override = 1 }
  /assistant\)/ { saw_assistant_case = 1 }
  END { exit !(saw_assistant_case && saw_final_override) }
' "$run_flags"; then
  printf '%s\n' "identity summary fast path must be restored after assistant-mode defaults" >&2
  exit 1
fi

awk '
  /\[ "\$identity_summary_prompt" = "1" \]/ { saw_identity = 1 }
  /rich_reasoning_prompt=0/ && saw_identity { saw_rich_clear = 1 }
  /general_chat_prompt=0/ && saw_identity { saw_chat_clear = 1 }
  END { exit !(saw_identity && saw_rich_clear && saw_chat_clear) }
' "$run_flags" || {
  printf '%s\n' "identity summary prompts must clear conflicting rich/general reasoning flags after classification" >&2
  exit 1
}

grep -q '\[ "\$identity_summary_prompt" = "1" \]' "$quick_flags" || {
  printf '%s\n' "second-stage quick routing does not preserve identity summary quick mode" >&2
  exit 1
}

grep -q 'use_identity_summary_fast_path=1' "$quick_route" || {
  printf '%s\n' "quick route does not enable identity summary fast path" >&2
  exit 1
}

grep -q 'identity_summary_response_for_prompt "$user_message_text"' "$quick_route" || {
  printf '%s\n' "quick route does not bypass the model for identity summaries" >&2
  exit 1
}

grep -q 'humane-identity-summary' "$quick_route" || {
  printf '%s\n' "quick route does not record identity summaries as a humane governed surface" >&2
  exit 1
}

printf '%s\n' "ok identity summary fast path: simple capability/self-description prompts avoid model stalls"
