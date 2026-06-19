#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

. "$repo_root/hosted-web/cgi/lib/reasoning/30a-core-budget-normalization.sh"
. "$repo_root/hosted-web/cgi/lib/reasoning/30d-task-specializations.sh"
. "$repo_root/hosted-web/cgi/lib/reasoning/30e-model-adapters-salvage.sh"

policy_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e4-policy-doc-vision-reasoning.sh"
grep -F 'prompt_prefers_general_chat_completion()' "$policy_file" >/dev/null || {
  printf '%s\n' "runtime policy must define general chat classification" >&2
  exit 1
}
grep -F 'story\b|\bpoem' "$policy_file" >/dev/null || {
  printf '%s\n' "general chat classifier must include creative artifact prompts" >&2
  exit 1
}
grep -F '^(tell me|write|invent|brainstorm|draft|name|give me|explain|describe|summarize|imagine)\b' "$policy_file" >/dev/null || {
  printf '%s\n' "general chat classifier must include ordinary explanatory prompts" >&2
  exit 1
}
direct_reply_line=$(grep -nF "^(reply|answer|respond)" "$policy_file" | cut -d: -f1 | sed -n '1p')
reasoning_completion_line=$(grep -nF 'if prompt_prefers_reasoning_completion "$prompt_primary"' "$policy_file" | cut -d: -f1 | sed -n '1p')
if [ -z "$direct_reply_line" ] || [ -z "$reasoning_completion_line" ]; then
  direct_reply_line=0
  reasoning_completion_line=0
fi
if [ "$direct_reply_line" -le 0 ] || [ "$reasoning_completion_line" -le 0 ] || [ "$direct_reply_line" -ge "$reasoning_completion_line" ]; then
  printf '%s\n' "short direct reply prompts must be classified as chat before rich reasoning contracts" >&2
  exit 1
fi

bad_output=$(cat <<'EOF'
Outcome: Delivered a cross-domain integrated reasoning decision synthesis for reply with one friendly sentence explaining what you are.
Decision: Selected a defensible primary route with explicit tradeoffs around reply with one friendly sentence explaining what you are.
Fallback Path: If leading indicators regress, switch to the lower-risk alternative path.
Disconfirming Evidence: Trigger a pivot when evidence around reply with one friendly sentence explaining what you are invalidates a core assumption.
Trap and Counterevidence Check: Challenge plausible but deceptive assumptions before finalizing.
Near-Miss Guard: Do not borrow a nearby pattern when the hidden constraint changes the real cost.
EOF
)

if ! chat_output_leaks_internal_scaffolding "Reply with one friendly sentence explaining what you are." "$bad_output"; then
  printf '%s\n' "ordinary one-sentence chat must reject audit-heavy internal scaffolding" >&2
  exit 1
fi

requested_contract=$(cat <<'EOF'
Outcome: Keep the reversible option.
Verification Evidence: The reversible option has a bounded rollback path.
Risks: It is slower.
Next Improvement: Recheck after one user cohort.
EOF
)
if chat_output_leaks_internal_scaffolding "In short labeled sections, give Outcome, Verification Evidence, Risks, and Next Improvement." "$requested_contract"; then
  printf '%s\n' "explicitly requested labeled reasoning sections should remain allowed" >&2
  exit 1
fi

fallback=$(humane_chat_surface_fallback_response "Reply with one friendly sentence explaining what you are.")
case "$fallback" in
  *Outcome:*|*Decision:*|*Fallback\ Path:*|*Verification\ Evidence:*|*governed\ reasoning\ acceptance\ gate*)
    printf '%s\n' "humane chat fallback leaked internal scaffold: $fallback" >&2
    exit 1
    ;;
esac
printf '%s\n' "$fallback" | grep -Eq 'Artificer|local AI workspace companion' || {
  printf '%s\n' "identity fallback should explain Artificer concisely: $fallback" >&2
  exit 1
}

chat_output_is_model_transport_error "timed out while waiting for ollama /api/generate" || {
  printf '%s\n' "chat surface must recognize raw ollama timeout transport errors" >&2
  exit 1
}
prompt_should_skip_self_improve_plugin_prefix "You are a high-quality conversational assistant.
Return only assistant reply text." || {
  printf '%s\n' "ordinary chat prompts must skip self-improvement plugin inventory prefix" >&2
  exit 1
}
prompt_should_skip_self_improve_plugin_prefix "You are writing the final user-facing creative artifact, not analysis." || {
  printf '%s\n' "creative repair prompts must skip self-improvement plugin inventory prefix" >&2
  exit 1
}
chat_adapted=$(adapt_prompt_for_model "qwen3.5:9b" "You are a high-quality conversational assistant.
Return only assistant reply text.")
case "$chat_adapted" in
  *"Additional Artificer self-improvement plugins"*)
    printf '%s\n' "chat model prompt should not include self-improvement plugin inventory" >&2
    exit 1
    ;;
esac
transport_fallback=$(humane_chat_model_failure_response)
case "$transport_fallback" in
  *"/api/generate"*|*ollama*|*"Please run it again"*)
    printf '%s\n' "chat model failure fallback leaked transport detail: $transport_fallback" >&2
    exit 1
    ;;
esac

quick_route="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/00-quick-and-routing.sh"
grep -F 'chat_output_leaks_internal_scaffolding "$user_message_text" "$assistant_output"' "$quick_route" >/dev/null || {
  printf '%s\n' "quick route must guard ordinary chat before appending assistant output" >&2
  exit 1
}
grep -F 'Final conversational surface guard replaced internal scaffolding.' "$quick_route" >/dev/null || {
  printf '%s\n' "quick route must have a final append-time conversational surface guard" >&2
  exit 1
}
grep -F '[ "$rich_reasoning_prompt" = "1" ] && [ "${identity_summary_prompt:-0}" != "1" ] && [ "$run_mode" != "chat" ] && [ "$general_chat_prompt" != "1" ]' "$quick_route" >/dev/null || {
  printf '%s\n' "rich reasoning normalizers must not rewrite user-facing general chat output" >&2
  exit 1
}
grep -F 'humane_chat_surface_fallback_response "$user_message_text"' "$quick_route" >/dev/null || {
  printf '%s\n' "quick route must have a deterministic humane fallback when repair still leaks scaffolding" >&2
  exit 1
}
grep -F 'Internal reasoning check failed; preserving a clean conversational surface.' "$quick_route" >/dev/null || {
  printf '%s\n' "quick route must hide governed gate failures behind the conversational surface for chat" >&2
  exit 1
}
if grep -F 'Outcome: I did not finalize the response because the governed reasoning acceptance gate failed.' "$quick_route" >/dev/null; then
  printf '%s\n' "quick route must not dump governed acceptance gate failure scaffolding into chat transcripts" >&2
  exit 1
fi
grep -F "I couldn't finish a reliable answer in this run. The details are preserved under Thinking" "$quick_route" >/dev/null || {
  printf '%s\n' "non-chat governed gate failure should use humane fallback copy" >&2
  exit 1
}
grep -F 'chat_output_is_model_transport_error "$assistant_output"' "$quick_route" >/dev/null || {
  printf '%s\n' "quick route must sanitize raw model transport errors before appending chat output" >&2
  exit 1
}
if grep -F "Please run it again" "$quick_route" "$repo_root/hosted-web/cgi/lib/reasoning/30e-model-adapters-salvage.sh" "$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh" >/dev/null; then
  printf '%s\n' "timeout fallbacks should use humane retry copy, not imperative run-again copy" >&2
  exit 1
fi

frontend_surface="$repo_root/hosted-web/static/artificer-app-modules/03-ui-and-rendering.js"
grep -F 'function assistantMessageSurface(msg)' "$frontend_surface" >/dev/null || {
  printf '%s\n' "frontend must classify assistant message surfaces before rendering" >&2
  exit 1
}
grep -F 'timed out while waiting for ollama /api/generate' "$frontend_surface" >/dev/null || {
  printf '%s\n' "frontend must recognize historical raw model transport failures" >&2
  exit 1
}
grep -F 'I couldn'\''t finish a reliable answer before the local model timed out. You can retry from here.' "$frontend_surface" >/dev/null || {
  printf '%s\n' "frontend must have humane local-model timeout copy" >&2
  exit 1
}

frontend_render="$repo_root/hosted-web/static/artificer-app-modules/04b-dictation-wave-tail.js"
grep -F 'assistantMessageSurface(msg)' "$frontend_render" >/dev/null || {
  printf '%s\n' "chat renderer must use classified assistant message surfaces" >&2
  exit 1
}
grep -F 'assistant-failure-inspection' "$frontend_render" >/dev/null || {
  printf '%s\n' "chat renderer must keep sanitized transport details inspectable but collapsed" >&2
  exit 1
}

run_flags="$repo_root/hosted-web/cgi/actions/run_parts/run-part-002.sh"
if ! awk '
  /\[ "\$assay_run_profile" -ne 1 \] && \[ "\$general_chat_prompt" = "1" \]/ { saw_final_chat_override = 1 }
  /assistant\)/ { saw_assistant_case = 1 }
  END { exit !(saw_assistant_case && saw_final_chat_override) }
' "$run_flags"; then
  printf '%s\n' "general chat quick path must be restored after assistant-mode defaults" >&2
  exit 1
fi

printf '%s\n' "ok chat output surface contract: ordinary chat rejects internal scaffolding and keeps explicit contracts allowed"
