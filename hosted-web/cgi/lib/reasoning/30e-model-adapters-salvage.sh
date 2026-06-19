prompt_should_skip_self_improve_plugin_prefix() {
  prompt_raw=${1-}
  prompt_lower=$(printf '%s' "$prompt_raw" | tr '[:upper:]' '[:lower:]')
  if printf '%s' "$prompt_lower" | grep -Eq 'you are a high-quality conversational assistant|you are writing the final user-facing creative artifact|return only assistant reply text|begin creative artifacts immediately'; then
    return 0
  fi
  return 1
}

adapt_prompt_for_model() {
  model_lower=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  original_prompt=$2
  plugin_guidance=""
  if ! prompt_should_skip_self_improve_plugin_prefix "$original_prompt"; then
    plugin_guidance=$(active_self_improve_plugin_guidance)
  fi
  plugin_prefix=""
  if [ -n "$(trim "$plugin_guidance")" ]; then
    plugin_prefix=$(printf '%s\n%s\n\n' \
      "Additional Artificer self-improvement plugins are enabled right now. Apply them when they improve reasoning quality and do not conflict with the user request:" \
      "$plugin_guidance")
  fi

  case "$model_lower" in
    starcoder*|*codegeex*|*codellama*|*coder*)
      printf '%s\n%s\n%s\n%s\n%s\n%s' \
        "You are a helpful coding assistant." \
        "Follow the instruction and answer directly." \
        "Do not include role prefixes or planning scaffolding." \
        "" \
        "${plugin_prefix}### Instruction
$original_prompt

### Response" \
        ""
      return 0
      ;;
  esac

  printf '%s%s' "$plugin_prefix" "$original_prompt"
}

output_looks_derailed() {
  text_raw=$1
  text_lower=$(printf '%s' "$text_raw" | tr '[:upper:]' '[:lower:]')
  case "$text_lower" in
    *"workspace snapshot:"*|*"recent conversation:"*|*"current plan:"*|*"loop summary:"*|*"write a concise final response"*|*"mode_update:"*|*"commands:"*|*"plan_update:"*|*"done_claim:"*|*"decision_request:"*|*"final:"*|*"next action: completion criteria:"*|*"transition:"*|*"checkpoint:"*|*"final action plan"*|*"## response## diff"*)
      return 0
      ;;
  esac
  if printf '%s\n' "$text_raw" | grep -Eq '^##[[:space:]]+[0-9]{4}-[0-9]{2}-[0-9]{2}T'; then
    return 0
  fi
  return 1
}

chat_output_looks_off_topic() {
  user_prompt_raw=$1
  assistant_raw=$2
  prompt_lower=$(printf '%s' "$user_prompt_raw" | tr '[:upper:]' '[:lower:]')
  assistant_lower=$(printf '%s' "$assistant_raw" | tr '[:upper:]' '[:lower:]')

  # Strong mismatch: conceptual self-modeling request answered as app onboarding mechanics.
  if printf '%s' "$prompt_lower" | grep -Eq 'prior to|higher-order|self|identity|values'; then
    if printf '%s' "$assistant_lower" | grep -Eq 'onboarding|registration|sign[ -]?up|create (an )?account|user profile|profile setup'; then
      return 0
    fi
  fi

  # Correction follow-up ("no, ...") followed by generic wellness list indicates derailment.
  if printf '%s' "$prompt_lower" | grep -Eq '^(no|not exactly|not quite|that.s not|i mean|rather)\b|^no,|^no\.'; then
    generic_hits=$(printf '%s\n' "$assistant_lower" | grep -Eo 'mindfulness|journaling|meditation|stress management|anxiety reduction|trusted friends|books and online resources|dialogue with others|well-being' | wc -l | tr -d '[:space:]' || printf '0')
    case "$generic_hits" in
      ""|*[!0-9]*) generic_hits=0 ;;
    esac
    if [ "$generic_hits" -ge 3 ]; then
      return 0
    fi
  fi

  return 1
}

chat_output_leaks_internal_scaffolding() {
  user_prompt_raw=$1
  assistant_raw=$2
  prompt_lower=$(printf '%s' "$user_prompt_raw" | tr '[:upper:]' '[:lower:]')
  assistant_lower=$(printf '%s' "$assistant_raw" | tr '[:upper:]' '[:lower:]')

  [ -n "$(trim "$assistant_lower")" ] || return 0

  if printf '%s' "$prompt_lower" | grep -Eq 'outcome:|verification evidence:|risks:|next improvement:|decision:|fallback path:|disconfirming evidence:|labeled sections.*(outcome|verification evidence|risks|next improvement|decision|fallback path|disconfirming evidence)|short labeled sections'; then
    return 1
  fi

  scaffold_hits=$(printf '%s\n' "$assistant_raw" | awk '
    BEGIN { count = 0 }
    /^[[:space:]]*(Outcome|Decision|Fallback Path|Verification Evidence|Assumptions and Alternatives|Contradiction Check|Recovery and Self-Correction|Risks|Next Improvement|Priority Order|Trap and Counterevidence Check|False Premise Challenge|Premise Validation|Adversarial Probe|Disconfirming Threshold|Cross-Domain Integration|Domain Anchor|Domain Linkage|Architecture Lens|Product\/UX Lens|Security\/Compliance Lens|Metrics\/Causality Lens|Incident\/Ops Lens|Tradeoff Ledger|Rejected Alternative|Stakeholder Impact Map|Self-Correction Evidence|Evidence Anchors|Claim-to-Evidence Map|Quantified Thresholds|Evidence Caveats|Scenario-Specific Check|Near-Miss Guard|Assumption Register|Uncertainty Range):/ { count += 1 }
    END { print count + 0 }
  ')
  case "$scaffold_hits" in
    ""|*[!0-9]*) scaffold_hits=0 ;;
  esac
  if [ "$scaffold_hits" -ge 3 ]; then
    return 0
  fi

  if printf '%s' "$assistant_lower" | grep -Eq 'internal controller|governed scaffolding|governed reasoning acceptance gate|typed reasoning record|cross-domain integrated reasoning decision synthesis'; then
    return 0
  fi

  if printf '%s' "$prompt_lower" | grep -Eq 'one[[:space:]-]+(friendly[[:space:]-]+)?sentence|single[[:space:]-]+sentence'; then
    line_count=$(printf '%s\n' "$assistant_raw" | awk 'NF { count += 1 } END { print count + 0 }')
    word_count=$(printf '%s\n' "$assistant_raw" | awk '{ total += NF } END { print total + 0 }')
    case "$line_count" in ""|*[!0-9]*) line_count=0 ;; esac
    case "$word_count" in ""|*[!0-9]*) word_count=0 ;; esac
    if [ "$line_count" -gt 2 ] || [ "$word_count" -gt 50 ]; then
      return 0
    fi
  fi

  return 1
}

chat_output_is_model_transport_error() {
  assistant_raw=${1-}
  assistant_trimmed=$(printf '%s' "$assistant_raw" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
  assistant_lower=$(printf '%s' "$assistant_trimmed" | tr '[:upper:]' '[:lower:]')
  case "$assistant_lower" in
    "timed out while waiting for ollama /api/generate"|\
    "model timed out"*|\
    "curl: ("*|\
    "empty response from model"*|\
    "controller returned empty output"*)
      return 0
      ;;
  esac
  if printf '%s\n' "$assistant_lower" | grep -Eq '^(timed out while waiting for ollama /api/generate|curl: \([0-9]+\)|model timed out|empty response from model|controller returned empty output)([[:space:]]|$)'; then
    return 0
  fi
  return 1
}

humane_chat_model_failure_response() {
  printf '%s' "I couldn't finish a reliable answer before the local model timed out. You can retry from here."
}

humane_chat_surface_fallback_response() {
  user_prompt=$1
  prompt_lower=$(printf '%s' "$user_prompt" | tr '[:upper:]' '[:lower:]')
  if command -v prompt_prefers_identity_summary >/dev/null 2>&1 && prompt_prefers_identity_summary "$user_prompt"; then
    identity_summary_response_for_prompt "$user_prompt"
    return 0
  fi
  if printf '%s' "$prompt_lower" | grep -Eq '\bwhat[[:space:]]+are[[:space:]]+you\b|\bwhat[[:space:]]+can[[:space:]]+you[[:space:]]+do\b|\bexplain(ing)?[[:space:]]+what[[:space:]]+you[[:space:]]+are\b'; then
    printf '%s' "I'm Artificer, a local AI workspace companion for conversation, coding, planning, creative work, and careful computer automation when you ask for it."
    return 0
  fi
  printf '%s' "I couldn't produce a clean answer in this run; the details are preserved under Thinking, and the safest next step is to try again with a fresh pass."
}

salvage_direct_response() {
  model_name=$1
  user_prompt=$2
  salvage_model=$model_name
  fallback_prompt=$(cat <<EOF
You are a coding assistant.
Respond directly to the latest user message in 1-3 concise sentences.
Do not include planning scaffolding, role prefixes, or tool/control sections.

User message:
$user_prompt
EOF
)
  repaired=$(run_model "$salvage_model" "$fallback_prompt" || true)
  repaired=$(normalize_assistant_output "$repaired")
  printf '%s' "$repaired"
}

salvage_chat_response() {
  model_name=$1
  user_prompt=$2
  recent_history=$3
  salvage_model=$model_name
  fallback_prompt=$(cat <<EOF
You are a high-quality conversational assistant in a multi-turn thread.
Answer the latest user message while preserving conversation continuity.
Hard constraints:
- Treat the latest user message as an in-thread refinement.
- If the user corrects framing, acknowledge the correction briefly and answer with the corrected framing.
- If the user asks for a story, poem, brainstorm, naming pass, or other creative artifact, deliver that artifact directly.
- Begin creative artifacts immediately; do not preface them with phrases like "here is" or "intriguing request".
- When a creative request contains chained transformations, make each part end by becoming the object, image, premise, or state that begins the next part.
- Avoid generic wellness/productivity lists unless explicitly requested.
- Prefer concise conceptual distinctions over broad platitudes.
- Do not switch to app onboarding/setup unless the user asks for implementation details.
- Do not include runtime traces, plans, controller output, governed scaffolding, or headings like Outcome/Risks unless the user asks for that format.

Latest user message:
$user_prompt

Recent conversation:
$recent_history

Return only assistant reply text.
EOF
)
  repaired=$(run_model "$salvage_model" "$fallback_prompt" || true)
  repaired=$(normalize_assistant_output "$repaired")
  printf '%s' "$repaired"
}

creative_transform_requested_part_count() {
  prompt_lower=$(printf '%s' "${1-}" | tr '[:upper:]' '[:lower:]')
  count_value=$(printf '%s' "$prompt_lower" | sed -n 's/.*\([0-9][0-9]*\)[- ]*part.*/\1/p' | sed -n '1p')
  if [ -z "$count_value" ]; then
    case "$prompt_lower" in
      *one-part*|*"one part"*) count_value=1 ;;
      *two-part*|*"two part"*) count_value=2 ;;
      *three-part*|*"three part"*) count_value=3 ;;
      *four-part*|*"four part"*) count_value=4 ;;
      *five-part*|*"five part"*) count_value=5 ;;
      *six-part*|*"six part"*) count_value=6 ;;
      *seven-part*|*"seven part"*) count_value=7 ;;
      *eight-part*|*"eight part"*) count_value=8 ;;
      *nine-part*|*"nine part"*) count_value=9 ;;
      *ten-part*|*"ten part"*) count_value=10 ;;
      *) count_value=0 ;;
    esac
  fi
  case "$count_value" in
    ""|*[!0-9]*) count_value=0 ;;
  esac
  printf '%s' "$count_value"
}

creative_transform_prompt_requires_chained_parts() {
  prompt_lower=$(printf '%s' "${1-}" | tr '[:upper:]' '[:lower:]')
  part_count=$(creative_transform_requested_part_count "$prompt_lower")
  [ "$part_count" -gt 1 ] || return 1
  printf '%s' "$prompt_lower" | grep -Eq '\bstory\b|\bfiction\b|\bfable\b|\bscene\b|\bmyth\b' || return 1
  printf '%s' "$prompt_lower" | grep -Eq '\btransform|\btransforms|\bturns into\b|\bbecomes\b' || return 1
  printf '%s' "$prompt_lower" | grep -Eq '\bnext part\b|\bnext chapter\b|\bnext section\b' || return 1
}

creative_transform_output_part_count() {
  printf '%s\n' "${1-}" | awk '
    /^[[:space:]]*(Part[[:space:]]+([0-9]+|[IVXivx]+)\b|[0-9]+[.)][[:space:]])/ { count += 1 }
    END { print count + 0 }
  '
}

creative_transform_story_quality_reason() {
  prompt_text=$1
  output_text=$2
  expected_count=$(creative_transform_requested_part_count "$prompt_text")
  [ "$expected_count" -gt 1 ] || return 0

  part_count=$(creative_transform_output_part_count "$output_text")
  if [ "$part_count" -ne "$expected_count" ]; then
    printf 'expected exactly %s visible parts, found %s' "$expected_count" "$part_count"
    return 0
  fi

  word_count=$(printf '%s\n' "$output_text" | awk '{ total += NF } END { print total + 0 }')
  min_words=$((expected_count * 24))
  if [ "$word_count" -lt "$min_words" ]; then
    printf 'story is too compressed for %s parts (%s words)' "$expected_count" "$word_count"
    return 0
  fi

  short_part=$(printf '%s\n' "$output_text" | awk '
    /^[[:space:]]*(Part[[:space:]]+([0-9]+|[IVXivx]+)\b|[0-9]+[.)][[:space:]])/ {
      if (seen && words < 14) {
        bad = part
      }
      seen = 1
      part = $0
      words = 0
      next
    }
    seen {
      words += NF
    }
    END {
      if (seen && words < 14 && bad == "") {
        bad = part
      }
      print bad
    }
  ')
  if [ -n "$(trim "$short_part")" ]; then
    printf 'part is too thin to read as a story section: %s' "$(trim "$short_part")"
    return 0
  fi

  transform_hits=$(printf '%s\n' "$output_text" | grep -Eio '\b(transform|transforms|transformed|turns into|turned into|becomes|became|become|changes into|changed into|melted into|melts into|folded into|folds into|hardened into|hardens into|opened into|opens into|cracked into|cracks into|unfurled into|unfurls into|dissolved into|dissolves into|grew into|grows into|softened into|softens into)\b' | wc -l | tr -d '[:space:]' || printf '0')
  case "$transform_hits" in
    ""|*[!0-9]*) transform_hits=0 ;;
  esac
  if [ "$transform_hits" -lt "$expected_count" ]; then
    printf 'not enough explicit object transformations (%s found for %s parts)' "$transform_hits" "$expected_count"
    return 0
  fi

  printf ''
}

creative_transform_story_quality_ok() {
  [ -z "$(creative_transform_story_quality_reason "$1" "$2")" ]
}

repair_creative_transform_story_response() {
  model_name=$1
  user_prompt=$2
  prior_output=$3
  recent_history=${4-}
  expected_count=$(creative_transform_requested_part_count "$user_prompt")
  [ "$expected_count" -gt 1 ] || {
    printf '%s' "$prior_output"
    return 0
  }
  repair_prompt=$(cat <<EOF
You are writing the final user-facing creative artifact, not analysis.
The previous answer failed the requested chained-transform story constraints.

Hard constraints:
- Write exactly $expected_count numbered or titled parts.
- Each part must be a real story section, not a single compressed summary line.
- Each part must begin from the object inherited from the previous part, then visibly transform it into the object that begins or drives the next part.
- The final part must resolve the chain instead of adding unexplained scaffolding.
- Do not mention these constraints, governed reasoning, traces, validation, or repair.
- Return only the finished story.

User request:
$user_prompt

Recent conversation:
$recent_history

Prior failed answer:
$prior_output
EOF
)
  repaired=$(run_model "$model_name" "$repair_prompt" 2>/dev/null || true)
  repaired=$(normalize_assistant_output "$repaired")
  printf '%s' "$repaired"
}
