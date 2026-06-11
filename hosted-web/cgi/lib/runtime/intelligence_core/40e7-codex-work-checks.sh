codex_work_check_enabled() {
  options_json=$(self_improve_run_options_json 2>/dev/null || printf '{}')
  printf '%s' "$options_json" | tr -d '[:space:]' | grep -q '"codex_work_check_enabled":true'
}

codex_work_check_root_dir() {
  printf '%s/codex-work-checks' "$mode_runtime_root"
}

codex_work_check_report_prompt() {
  cat <<'EOF'
You are checking one completed Artificer response as an independent Codex backstop.

Judge whether Artificer's output matches the user's prompt, is complete enough for the requested scope, is high quality, is honest about verification and residual risk, and avoids trace/internal scaffolding leaks.

If the output fails, propose one general Artificer upgrade that would improve future runs of this class. Do not propose a one-off patch tailored only to this exact prompt. Prefer changes to routing, controller contracts, verification gates, evidence capture, or UI feedback that address the root failure pattern.

Return only compact JSON:
{
  "status": "passed" | "failed" | "needs_review",
  "summary": "one sentence",
  "findings": ["short finding"],
  "upgrade": {
    "title": "general upgrade title or empty",
    "rationale": "why this general upgrade is needed or empty",
    "proposed_change": "what Artificer should change generally or empty",
    "scope": "controller|verification|ui|runtime|other",
    "risk_level": "low|medium|high"
  }
}
EOF
}

codex_work_check_build_report() {
  report_file=$1
  workspace_id=$2
  conversation_id=$3
  run_event_id=$4
  run_mode_value=$5
  model_name=$6
  queue_status_value=$7
  user_prompt_text=$8
  assistant_text=$9
  plan_text=${10}
  commands_json=${11}
  failures_text=${12}
  git_status_text=${13}
  git_diff_text=${14}

  {
    printf '%s\n\n' '# Artificer Work Check Report'
    printf '%s\n' '## Check Instructions'
    codex_work_check_report_prompt
    printf '\n%s\n' '## Run Metadata'
    printf '%s\n' "- workspace_id: $workspace_id"
    printf '%s\n' "- conversation_id: $conversation_id"
    printf '%s\n' "- run_event_id: $run_event_id"
    printf '%s\n' "- run_mode: $run_mode_value"
    printf '%s\n' "- model: $model_name"
    printf '%s\n' "- queue_status: $queue_status_value"
    printf '\n%s\n\n' '## User Prompt'
    printf '%s\n' "$user_prompt_text"
    printf '\n%s\n\n' '## Artificer Output'
    printf '%s\n' "$assistant_text"
    printf '\n%s\n\n' '## Plan'
    printf '%s\n' "$plan_text"
    printf '\n%s\n\n' '## Commands JSON'
    printf '%s\n' "$commands_json"
    printf '\n%s\n\n' '## Failures'
    printf '%s\n' "$failures_text"
    printf '\n%s\n\n' '## Git Status'
    printf '%s\n' "$git_status_text"
    printf '\n%s\n\n' '## Git Diff'
    printf '%s\n' "$git_diff_text"
  } > "$report_file"
}

codex_work_check_local_verdict_json() {
  report_file=$1
  assistant_text=$(awk '
    /^## Artificer Output$/ { in_section = 1; next }
    /^## / && in_section { in_section = 0 }
    in_section { print }
  ' "$report_file")
  failures_text=$(awk '
    /^## Failures$/ { in_section = 1; next }
    /^## / && in_section { in_section = 0 }
    in_section { print }
  ' "$report_file")
  assistant_lower=$(printf '%s' "$assistant_text" | tr '[:upper:]' '[:lower:]')
  status="passed"
  findings_json=""
  findings_count=0

  codex_work_check_add_finding() {
    finding_text=$1
    finding_json=$(json_escape "$finding_text")
    if [ "$findings_count" -eq 0 ]; then
      findings_json="\"$finding_json\""
    else
      findings_json="$findings_json,\"$finding_json\""
    fi
    findings_count=$((findings_count + 1))
  }

  if [ -z "$(trim "$assistant_text")" ]; then
    status="failed"
    codex_work_check_add_finding "Artificer produced no final output."
  fi
  if printf '%s' "$assistant_lower" | grep -Eq '\b(mode_update|plan_update|done_claim|commands:|patch:)\b'; then
    status="failed"
    codex_work_check_add_finding "The output appears to expose controller scaffolding or trace text."
  fi
  if printf '%s' "$assistant_lower" | grep -Eq "\b(i (could not|couldn't|did not)|unable to|failed to|partial|not complete)\b"; then
    if [ "$status" != "failed" ]; then
      status="needs_review"
    fi
    codex_work_check_add_finding "The output signals incomplete work or a blocked result."
  fi
  if [ -n "$(trim "$failures_text")" ]; then
    if [ "$status" != "failed" ]; then
      status="needs_review"
    fi
    codex_work_check_add_finding "The run recorded failure evidence that should be reviewed."
  fi
  if [ "$findings_count" -eq 0 ]; then
    codex_work_check_add_finding "The output is non-empty, does not expose controller scaffolding, and has no recorded failure evidence."
  fi

  case "$status" in
    passed)
      summary="Codex work check passed."
      upgrade_title=""
      upgrade_rationale=""
      upgrade_change=""
      ;;
    failed)
      summary="Codex work check failed and proposed a general Artificer upgrade."
      upgrade_title="Add prompt-output acceptance gating for weak completions"
      upgrade_rationale="The backstop found signs that the final output may be incomplete, mismatched, or contaminated by internal scaffolding."
      upgrade_change="Add a general acceptance gate that compares the prompt, final output, failure evidence, and verification artifacts before marking a run done; route failures to a repair pass or an explicit bounded final instead of delivering an overbroad completion."
      ;;
    *)
      summary="Codex work check needs review and proposed a general Artificer upgrade."
      upgrade_title="Add prompt-output acceptance gating for weak completions"
      upgrade_rationale="The backstop found signs that the final output may be incomplete, mismatched, or contaminated by internal scaffolding."
      upgrade_change="Add a general acceptance gate that compares the prompt, final output, failure evidence, and verification artifacts before marking a run done; route failures to a repair pass or an explicit bounded final instead of delivering an overbroad completion."
      ;;
  esac
  summary_json=$(json_escape "$summary")
  upgrade_title_json=$(json_escape "$upgrade_title")
  upgrade_rationale_json=$(json_escape "$upgrade_rationale")
  upgrade_change_json=$(json_escape "$upgrade_change")
  printf '{"status":"%s","summary":"%s","findings":[%s],"upgrade":{"title":"%s","rationale":"%s","proposed_change":"%s","scope":"verification","risk_level":"medium"}}' \
    "$status" "$summary_json" "$findings_json" "$upgrade_title_json" "$upgrade_rationale_json" "$upgrade_change_json"
}

codex_work_check_json_string_field() {
  json_text=$1
  field_name=$2
  printf '%s' "$json_text" | sed -n 's/.*"'"$field_name"'":[[:space:]]*"\([^"]*\)".*/\1/p' | sed -n '1p'
}

codex_work_check_json_array_strings() {
  json_text=$1
  field_name=$2
  array_text=$(printf '%s' "$json_text" | sed -n 's/.*"'"$field_name"'":[[:space:]]*\[\([^]]*\)\].*/\1/p' | sed -n '1p')
  if [ -z "$array_text" ]; then
    return 0
  fi
  printf '%s' "$array_text" | awk '
    {
      text = $0
      while (match(text, /"([^"]*)"/)) {
        print substr(text, RSTART + 1, RLENGTH - 2)
        text = substr(text, RSTART + RLENGTH)
      }
    }
  '
}

codex_work_check_normalize_verdict_json() {
  raw_json=$1
  fallback_json=$2
  status=$(codex_work_check_json_string_field "$raw_json" "status" | tr '[:upper:]' '[:lower:]')
  case "$status" in
    passed|failed|needs_review) ;;
    *)
      status=$(codex_work_check_json_string_field "$fallback_json" "status" | tr '[:upper:]' '[:lower:]')
      case "$status" in
        passed|failed|needs_review) ;;
        *) status="needs_review" ;;
      esac
      raw_json=$fallback_json
      ;;
  esac
  summary=$(codex_work_check_json_string_field "$raw_json" "summary")
  if [ -z "$(trim "$summary")" ]; then
    summary=$(codex_work_check_json_string_field "$fallback_json" "summary")
  fi
  [ -n "$(trim "$summary")" ] || summary="Codex work check completed."

  findings_json=""
  findings_count=0
  codex_work_check_json_array_strings "$raw_json" "findings" | while IFS= read -r finding_line || [ -n "$finding_line" ]; do
    [ -n "$(trim "$finding_line")" ] || continue
    finding_json=$(json_escape "$finding_line")
    if [ "$findings_count" -eq 0 ]; then
      printf '%s\n' "\"$finding_json\""
    else
      printf '%s\n' ",\"$finding_json\""
    fi
    findings_count=$((findings_count + 1))
    [ "$findings_count" -lt 6 ] || break
  done > "${TMPDIR:-/tmp}/artificer-codex-findings.$$"
  findings_json=$(tr -d '\n' < "${TMPDIR:-/tmp}/artificer-codex-findings.$$" 2>/dev/null || true)
  rm -f "${TMPDIR:-/tmp}/artificer-codex-findings.$$"

  upgrade_title=$(codex_work_check_json_string_field "$raw_json" "title")
  upgrade_rationale=$(codex_work_check_json_string_field "$raw_json" "rationale")
  upgrade_change=$(codex_work_check_json_string_field "$raw_json" "proposed_change")
  scope=$(codex_work_check_json_string_field "$raw_json" "scope" | tr '[:upper:]' '[:lower:]')
  risk=$(codex_work_check_json_string_field "$raw_json" "risk_level" | tr '[:upper:]' '[:lower:]')
  if [ -z "$(trim "$upgrade_title")" ]; then
    upgrade_title=$(codex_work_check_json_string_field "$fallback_json" "title")
  fi
  if [ -z "$(trim "$upgrade_rationale")" ]; then
    upgrade_rationale=$(codex_work_check_json_string_field "$fallback_json" "rationale")
  fi
  if [ -z "$(trim "$upgrade_change")" ]; then
    upgrade_change=$(codex_work_check_json_string_field "$fallback_json" "proposed_change")
  fi
  case "$scope" in
    controller|verification|ui|runtime|other) ;;
    *) scope="other" ;;
  esac
  case "$risk" in
    low|medium|high) ;;
    *) risk="medium" ;;
  esac
  if [ "$status" = "passed" ]; then
    upgrade_title=""
    upgrade_rationale=""
    upgrade_change=""
  fi

  summary_json=$(json_escape "$summary")
  upgrade_title_json=$(json_escape "$upgrade_title")
  upgrade_rationale_json=$(json_escape "$upgrade_rationale")
  upgrade_change_json=$(json_escape "$upgrade_change")
  printf '{"status":"%s","summary":"%s","findings":[%s],"upgrade":{"title":"%s","rationale":"%s","proposed_change":"%s","scope":"%s","risk_level":"%s"}}' \
    "$status" "$summary_json" "$findings_json" "$upgrade_title_json" "$upgrade_rationale_json" "$upgrade_change_json" "$scope" "$risk"
}
codex_work_check_run_external_json() {
  report_file=$1
  command_value=$(trim "${ARTIFICER_CODEX_WORK_CHECK_COMMAND:-}")
  [ -n "$command_value" ] || return 1

  prompt_file=$(mktemp)
  output_file=$(mktemp)
  codex_work_check_report_prompt > "$prompt_file"
  # shellcheck disable=SC2086
  set -- $command_value
  timeout_cmd=""
  if command -v timeout >/dev/null 2>&1; then
    timeout_cmd=$(command -v timeout)
  elif command -v gtimeout >/dev/null 2>&1; then
    timeout_cmd=$(command -v gtimeout)
  fi
  if [ -n "$timeout_cmd" ]; then
    if ARTIFICER_CODEX_WORK_CHECK_REPORT="$report_file" ARTIFICER_CODEX_WORK_CHECK_PROMPT="$prompt_file" "$timeout_cmd" 180 "$@" < "$report_file" > "$output_file" 2>/dev/null; then
      sed -n '1,240p' "$output_file"
      rm -f "$prompt_file" "$output_file"
      return 0
    fi
  elif ARTIFICER_CODEX_WORK_CHECK_REPORT="$report_file" ARTIFICER_CODEX_WORK_CHECK_PROMPT="$prompt_file" "$@" < "$report_file" > "$output_file" 2>/dev/null; then
    sed -n '1,240p' "$output_file"
    rm -f "$prompt_file" "$output_file"
    return 0
  fi
  rm -f "$prompt_file" "$output_file"
  return 1
}

codex_work_check_for_run_json() {
  workspace_id=$1
  conversation_id=$2
  run_event_id=$3
  run_mode_value=$4
  model_name=$5
  queue_status_value=$6
  user_prompt_text=$7
  assistant_text=$8
  plan_text=$9
  commands_json=${10}
  failures_text=${11}
  git_status_text=${12}
  git_diff_text=${13}

  root_dir=$(codex_work_check_root_dir)
  mkdir -p "$root_dir"
  safe_event_id=$(printf '%s' "$run_event_id" | sed 's/[^A-Za-z0-9._-]/-/g')
  [ -n "$safe_event_id" ] || safe_event_id=$(new_id)
  report_file="$root_dir/$safe_event_id.md"
  verdict_file="$root_dir/$safe_event_id.json"

  codex_work_check_build_report \
    "$report_file" \
    "$workspace_id" \
    "$conversation_id" \
    "$safe_event_id" \
    "$run_mode_value" \
    "$model_name" \
    "$queue_status_value" \
    "$user_prompt_text" \
    "$assistant_text" \
    "$plan_text" \
    "$commands_json" \
    "$failures_text" \
    "$git_status_text" \
    "$git_diff_text"

  fallback_json=$(codex_work_check_local_verdict_json "$report_file")
  reviewer="local-fallback"
  raw_external=""
  if raw_external=$(codex_work_check_run_external_json "$report_file" 2>/dev/null); then
    reviewer="codex"
  else
    raw_external=""
  fi
  if [ -n "$(trim "$raw_external")" ]; then
    verdict_json=$(codex_work_check_normalize_verdict_json "$raw_external" "$fallback_json")
  else
    verdict_json=$(codex_work_check_normalize_verdict_json "$fallback_json" "$fallback_json")
  fi
  printf '%s\n' "$verdict_json" > "$verdict_file"

  report_json=$(json_escape "$report_file")
  verdict_path_json=$(json_escape "$verdict_file")
  reviewer_json=$(json_escape "$reviewer")
  case "$verdict_json" in
    \{*\})
      suffix=$(printf ',"reviewer":"%s","report_path":"%s","verdict_path":"%s"}' "$reviewer_json" "$report_json" "$verdict_path_json")
      printf '%s%s' "$(printf '%s' "$verdict_json" | sed 's/}[[:space:]]*$//')" "$suffix"
      ;;
    *)
      printf '{"status":"needs_review","summary":"Codex work check could not be parsed.","findings":[],"upgrade":{"title":"","rationale":"","proposed_change":"","scope":"other","risk_level":"medium"},"reviewer":"%s","report_path":"%s","verdict_path":"%s"}' \
        "$reviewer_json" "$report_json" "$verdict_path_json"
      ;;
  esac
}
