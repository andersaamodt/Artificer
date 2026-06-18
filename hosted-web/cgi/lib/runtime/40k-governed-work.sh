#!/bin/sh
set -eu

governed_work_trim() {
  printf '%s' "${1-}" | awk '{ sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, ""); print }'
}

governed_work_required_for_prompt() {
  return 0
}

governed_kernel_bin() {
  if command -v governed-work-kernel >/dev/null 2>&1; then
    command -v governed-work-kernel
    return 0
  fi

  cargo_bin=${CARGO_HOME:-$HOME/.cargo}/bin/governed-work-kernel
  if [ -x "$cargo_bin" ]; then
    printf '%s\n' "$cargo_bin"
    return 0
  fi

  local_bin=$HOME/.local/bin/governed-work-kernel
  if [ -x "$local_bin" ]; then
    printf '%s\n' "$local_bin"
    return 0
  fi

  return 1
}

governed_kernel_call() {
  governed_kernel_call_timeout=$1
  shift
  governed_kernel_call_bin=$1
  shift

  case "$governed_kernel_call_timeout" in
    ""|*[!0-9]*)
      governed_kernel_call_timeout=2
      ;;
  esac
  [ "$governed_kernel_call_timeout" -gt 0 ] || governed_kernel_call_timeout=2

  governed_kernel_call_out=$(mktemp "${TMPDIR:-/tmp}/artificer-governed-kernel.XXXXXX") || return 1
  governed_kernel_call_err=$(mktemp "${TMPDIR:-/tmp}/artificer-governed-kernel-err.XXXXXX") || {
    rm -f "$governed_kernel_call_out"
    return 1
  }

  governed_kernel_call_use_sh=0
  if [ -f "$governed_kernel_call_bin" ] && sed -n '1p' "$governed_kernel_call_bin" 2>/dev/null | grep -Eq '^#!.*(/| )sh([[:space:]]|$)'; then
    governed_kernel_call_use_sh=1
  fi
  if [ "$governed_kernel_call_use_sh" -eq 1 ]; then
    ( sh "$governed_kernel_call_bin" "$@" > "$governed_kernel_call_out" 2>"$governed_kernel_call_err" ) &
  else
    ( "$governed_kernel_call_bin" "$@" > "$governed_kernel_call_out" 2>"$governed_kernel_call_err" ) &
  fi
  governed_kernel_call_pid=$!
  governed_kernel_call_timeout_marker=$(mktemp "${TMPDIR:-/tmp}/artificer-governed-kernel-timeout.XXXXXX") || {
    kill -TERM "$governed_kernel_call_pid" 2>/dev/null || true
    rm -f "$governed_kernel_call_out" "$governed_kernel_call_err"
    return 1
  }
  rm -f "$governed_kernel_call_timeout_marker"

  (
    sleep "$governed_kernel_call_timeout"
    : > "$governed_kernel_call_timeout_marker"
    kill -TERM "$governed_kernel_call_pid" 2>/dev/null || true
    sleep 1
    kill -KILL "$governed_kernel_call_pid" 2>/dev/null || true
  ) &
  governed_kernel_call_watchdog_pid=$!

  if wait "$governed_kernel_call_pid"; then
    governed_kernel_call_status=0
  else
    governed_kernel_call_status=$?
  fi
  kill -TERM "$governed_kernel_call_watchdog_pid" 2>/dev/null || true
  wait "$governed_kernel_call_watchdog_pid" 2>/dev/null || true
  if [ -f "$governed_kernel_call_timeout_marker" ]; then
    rm -f "$governed_kernel_call_out" "$governed_kernel_call_err" "$governed_kernel_call_timeout_marker"
    return 124
  fi
  cat "$governed_kernel_call_out"
  rm -f "$governed_kernel_call_out" "$governed_kernel_call_err" "$governed_kernel_call_timeout_marker"
  return "$governed_kernel_call_status"
}

governed_kernel_is_available() {
  kernel_bin=$(governed_kernel_bin 2>/dev/null || true)
  [ -n "$kernel_bin" ] || return 1
  kernel_status=$(governed_kernel_call 2 "$kernel_bin" status 2>/dev/null || true)
  printf '%s\n' "$kernel_status" | grep -q '^status=installed$'
}

governed_kernel_source_dir() {
  kernel_bin=$(governed_kernel_bin 2>/dev/null || true)
  [ -n "$kernel_bin" ] || return 0
  governed_kernel_call 2 "$kernel_bin" source 2>/dev/null | sed -n '1p'
}

governed_kernel_license_value() {
  kernel_bin=$(governed_kernel_bin 2>/dev/null || true)
  [ -n "$kernel_bin" ] || return 0

  license_value=$(governed_kernel_call 2 "$kernel_bin" status 2>/dev/null | awk -F= '/^license=/ { print $2; exit }' || true)
  license_value=$(governed_work_trim "$license_value")
  if [ -n "$license_value" ]; then
    printf '%s\n' "$license_value"
    return 0
  fi

  license_value=$(governed_kernel_call 2 "$kernel_bin" license 2>/dev/null | awk '
    /AGPL-3.0-or-later/ { print "AGPL-3.0-or-later"; found=1; exit }
    /Apache-2.0/ { print "Apache-2.0"; found=1; exit }
    /MIT/ { print "MIT"; found=1; exit }
    /BSD-3-Clause/ { print "BSD-3-Clause"; found=1; exit }
    /BSD-2-Clause/ { print "BSD-2-Clause"; found=1; exit }
    END { if (found != 1) print "" }
  ' || true)
  license_value=$(governed_work_trim "$license_value")
  if [ -n "$license_value" ]; then
    printf '%s\n' "$license_value"
    return 0
  fi

  printf '%s\n' "separate-license"
}

governed_work_record_root() {
  printf '%s/governed-work' "$ARTIFICER_STATE_ROOT"
}

governed_work_record_dir_for_run() {
  workspace_id=$1
  conversation_id=$2
  run_event_id=${3:-}
  if [ -z "$run_event_id" ]; then
    run_event_id="run-live"
  fi
  printf '%s/%s/%s/%s' "$(governed_work_record_root)" "$workspace_id" "$conversation_id" "$run_event_id"
}

governed_work_marker_file() {
  record_dir=$1
  marker_name=$2
  printf '%s/markers/%s' "$record_dir" "$marker_name"
}

governed_work_counter_file() {
  record_dir=$1
  counter_name=$2
  printf '%s/counters/%s' "$record_dir" "$counter_name"
}

governed_work_counter_add() {
  record_dir=$1
  counter_name=$2
  increment_value=${3:-1}
  counter_file=$(governed_work_counter_file "$record_dir" "$counter_name")
  current_value=0
  if [ -f "$counter_file" ]; then
    current_value=$(sed -n '1p' "$counter_file" 2>/dev/null || printf '0')
  fi
  case "$current_value" in
    ""|*[!0-9]*)
      current_value=0
      ;;
  esac
  case "$increment_value" in
    ""|*[!0-9]*)
      increment_value=0
      ;;
  esac
  printf '%s\n' "$((current_value + increment_value))" > "$counter_file"
}

governed_work_counter_value() {
  record_dir=$1
  counter_name=$2
  counter_file=$(governed_work_counter_file "$record_dir" "$counter_name")
  if [ ! -f "$counter_file" ]; then
    printf '0'
    return 0
  fi
  counter_value=$(sed -n '1p' "$counter_file" 2>/dev/null || printf '0')
  case "$counter_value" in
    ""|*[!0-9]*)
      counter_value=0
      ;;
  esac
  printf '%s' "$counter_value"
}

governed_work_read_first_line() {
  governed_work_read_file_path=$1
  governed_work_read_fallback=${2:-}
  if [ -f "$governed_work_read_file_path" ]; then
    sed -n '1p' "$governed_work_read_file_path" 2>/dev/null || printf '%s' "$governed_work_read_fallback"
  else
    printf '%s' "$governed_work_read_fallback"
  fi
}

governed_work_mark_phase() {
  record_dir=$1
  phase_name=$(printf '%s' "${2-}" | tr '[:upper:]' '[:lower:]')
  phase_name=$(governed_work_trim "$phase_name")
  [ -n "$phase_name" ] || return 0
  mkdir -p "$record_dir/markers"
  : > "$(governed_work_marker_file "$record_dir" "phase-$phase_name")"
}

governed_work_phase_seen() {
  record_dir=$1
  phase_name=$(printf '%s' "${2-}" | tr '[:upper:]' '[:lower:]')
  [ -f "$(governed_work_marker_file "$record_dir" "phase-$phase_name")" ]
}

governed_work_request_is_verification_audit() {
  record_dir=$1
  request_text=$(cat "$record_dir/request.txt" 2>/dev/null || true)
  request_text=$(printf '%s' "$request_text" | tr '[:upper:]' '[:lower:]')
  request_primary=$(printf '%s' "$request_text" | sed 's/^[[:space:]]*//')
  strong_verification=0
  if printf '%s' "$request_text" | grep -Eq '(^|[^a-z])(re-verify|verify|confirm|check|validate|audit)([^a-z]|$)|satisf(y|ies)|clean committed worktree|command-backed verification|refresh[^a-z].*(device|release|evidence)|device/release evidence|blocker-honest'; then
    strong_verification=1
  fi
  if [ "$strong_verification" -eq 1 ] && ! printf '%s' "$request_text" | grep -Eq '(^|[^a-z])(edit|patch|rewrite|refactor|implement|build|create|regenerate)([^a-z]|$)'; then
    return 0
  fi
  if printf '%s' "$request_primary" | grep -Eq '^(implement|build|create|update|deepen|extend|add|regenerate|complete|repair|fix)[^a-z]'; then
    return 1
  fi
  [ "$strong_verification" -eq 1 ]
}

governed_work_record_count() {
  record_root=$(governed_work_record_root)
  if [ ! -d "$record_root" ]; then
    printf '0'
    return 0
  fi
  find "$record_root" -mindepth 3 -maxdepth 3 -type d 2>/dev/null | wc -l | tr -d '[:space:]'
}

governed_kernel_status_json() {
  record_root=$(governed_work_record_root)
  mkdir -p "$record_root" 2>/dev/null || true
  kernel_bin=$(governed_kernel_bin 2>/dev/null || true)
  kernel_installed=false
  source_dir=""
  license_value=""

  if [ -n "$kernel_bin" ] && governed_kernel_is_available; then
    kernel_installed=true
    source_dir=$(governed_kernel_source_dir)
    license_value=$(governed_kernel_license_value)
  fi

  printf '{"required_for_reasoning":true,"required_for_programming":true,"installed":%s,"bin":"%s","source_dir":"%s","license":"%s","record_root":"%s","record_count":"%s"}' \
    "$kernel_installed" \
    "$(json_escape "$kernel_bin")" \
    "$(json_escape "$source_dir")" \
    "$(json_escape "$license_value")" \
    "$(json_escape "$record_root")" \
    "$(json_escape "$(governed_work_record_count)")"
}

governed_work_init_record() {
  record_dir=$1
  workspace_id=$2
  conversation_id=$3
  run_event_id=$4
  workspace_path=$5
  prompt_text=$6
  run_mode_value=$7
  model_name=$8

  mkdir -p "$record_dir/markers" "$record_dir/counters"
  mkdir -p "$(dirname "$record_dir")"
  governed_work_mark_phase "$record_dir" "requested"
  printf '%s\n' "$prompt_text" > "$record_dir/request.txt"
  printf '%s\n' "$workspace_path" > "$record_dir/workspace-path.txt"
  printf '%s\n' "$run_mode_value" > "$record_dir/run-mode.txt"
  printf '%s\n' "$model_name" > "$record_dir/model.txt"

  started_at=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  kernel_json=$(governed_kernel_status_json)
  cat > "$record_dir/record.json" <<EOF
{"workspace_id":"$(json_escape "$workspace_id")","conversation_id":"$(json_escape "$conversation_id")","run_event_id":"$(json_escape "$run_event_id")","workspace_path":"$(json_escape "$workspace_path")","run_mode":"$(json_escape "$run_mode_value")","model":"$(json_escape "$model_name")","started_at":"$(json_escape "$started_at")","status":"active","kernel":$kernel_json}
EOF
}

governed_work_append_reasoning_transform() {
  record_dir=$1
  transform_name=$2
  prompt_text=$3
  plan_text=$4
  assistant_text=$5
  evidence_text=${6-}
  status_text=${7:-ok}

  if [ ! -d "$record_dir" ]; then
    return 0
  fi

  governed_work_mark_phase "$record_dir" "understand"
  governed_work_mark_phase "$record_dir" "transform"
  governed_work_mark_phase "$record_dir" "validate"
  governed_work_counter_add "$record_dir" "reasoning-total" 1
  case "$status_text" in
    ok|done)
      governed_work_counter_add "$record_dir" "reasoning-ok" 1
      ;;
    awaiting_approval)
      governed_work_counter_add "$record_dir" "reasoning-awaiting-approval" 1
      ;;
    *)
      governed_work_counter_add "$record_dir" "reasoning-failed" 1
      ;;
  esac

  reasoned_at=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  printf '{"reasoned_at":"%s","transform":"%s","status":"%s","prompt_excerpt":"%s","plan_excerpt":"%s","output_excerpt":"%s","evidence_excerpt":"%s"}\n' \
    "$(json_escape "$reasoned_at")" \
    "$(json_escape "$transform_name")" \
    "$(json_escape "$status_text")" \
    "$(json_escape "$(printf '%s' "$prompt_text" | sed -n '1,40p')")" \
    "$(json_escape "$(printf '%s' "$plan_text" | sed -n '1,80p')")" \
    "$(json_escape "$(printf '%s' "$assistant_text" | sed -n '1,80p')")" \
    "$(json_escape "$(printf '%s' "$evidence_text" | sed -n '1,80p')")" >> "$record_dir/reasoning.ndjson"
}

governed_work_append_check() {
  record_dir=$1
  check_name=$2
  check_status=$3
  detail_text=${4-}
  mkdir -p "$record_dir"
  checked_at=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  printf '{"checked_at":"%s","name":"%s","status":"%s","detail":"%s"}\n' \
    "$(json_escape "$checked_at")" \
    "$(json_escape "$check_name")" \
    "$(json_escape "$check_status")" \
    "$(json_escape "$detail_text")" >> "$record_dir/checks.ndjson"
}

governed_work_append_transition() {
  record_dir=$1
  iteration_value=$2
  from_mode=$3
  to_mode=$4
  reason_text=$5
  checkpoint_text=$6
  confidence_value=$7
  done_claim_value=$8

  from_mode_norm=$(printf '%s' "$from_mode" | tr '[:upper:]' '[:lower:]')
  to_mode_norm=$(printf '%s' "$to_mode" | tr '[:upper:]' '[:lower:]')
  governed_work_mark_phase "$record_dir" "$from_mode_norm"
  governed_work_mark_phase "$record_dir" "$to_mode_norm"

  transitioned_at=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  printf '{"transitioned_at":"%s","iteration":"%s","from_mode":"%s","to_mode":"%s","reason":"%s","checkpoint":"%s","confidence":"%s","done_claim":"%s"}\n' \
    "$(json_escape "$transitioned_at")" \
    "$(json_escape "$iteration_value")" \
    "$(json_escape "$from_mode_norm")" \
    "$(json_escape "$to_mode_norm")" \
    "$(json_escape "$reason_text")" \
    "$(json_escape "$checkpoint_text")" \
    "$(json_escape "$confidence_value")" \
    "$(json_escape "$done_claim_value")" >> "$record_dir/transitions.ndjson"
}

governed_work_append_command() {
  record_dir=$1
  command_text=$2
  status_text=$3
  output_file=$4

  if [ ! -d "$record_dir" ]; then
    return 0
  fi

  governed_work_counter_add "$record_dir" "commands-total" 1
  case "$status_text" in
    ok)
      governed_work_counter_add "$record_dir" "commands-ok" 1
      ;;
    approval_required)
      governed_work_counter_add "$record_dir" "commands-approval" 1
      ;;
    blocked)
      governed_work_counter_add "$record_dir" "commands-blocked" 1
      ;;
    *)
      governed_work_counter_add "$record_dir" "commands-failed" 1
      ;;
  esac

  output_excerpt=""
  if [ -f "$output_file" ]; then
    output_excerpt=$(sed -n '1,40p' "$output_file" 2>/dev/null || true)
  fi
  executed_at=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  printf '{"executed_at":"%s","command":"%s","status":"%s","output_excerpt":"%s"}\n' \
    "$(json_escape "$executed_at")" \
    "$(json_escape "$command_text")" \
    "$(json_escape "$status_text")" \
    "$(json_escape "$output_excerpt")" >> "$record_dir/commands.ndjson"
}

governed_work_done_gate_reason() {
  record_dir=$1
  state_mode=$2
  next_mode=$3

  run_mode_value=$(governed_work_read_first_line "$record_dir/run-mode.txt" "")
  run_mode_value=$(printf '%s' "$run_mode_value" | tr '[:upper:]' '[:lower:]')
  staged_required=0
  case "$run_mode_value" in
    programming|pentest|security-audit)
      staged_required=1
      ;;
  esac
  if governed_work_phase_seen "$record_dir" "design" || \
     governed_work_phase_seen "$record_dir" "implement" || \
     governed_work_phase_seen "$record_dir" "verify"; then
    staged_required=1
  fi

  design_seen=0
  implement_seen=0
  verify_seen=0

  if governed_work_phase_seen "$record_dir" "design" || [ "$state_mode" = "DESIGN" ] || [ "$next_mode" = "DESIGN" ]; then
    design_seen=1
  fi
  if governed_work_phase_seen "$record_dir" "implement" || [ "$state_mode" = "IMPLEMENT" ] || [ "$next_mode" = "IMPLEMENT" ]; then
    implement_seen=1
  fi
  if governed_work_phase_seen "$record_dir" "verify" || [ "$state_mode" = "VERIFY" ] || [ "$next_mode" = "VERIFY" ]; then
    verify_seen=1
  fi

  verification_audit=0
  if [ "$run_mode_value" = "programming" ] && governed_work_request_is_verification_audit "$record_dir"; then
    verification_audit=1
  fi

  if [ "$staged_required" -eq 1 ] && [ "$verification_audit" -ne 1 ]; then
    if [ "$design_seen" -ne 1 ]; then
      printf '%s' "design phase has not been recorded"
      return 0
    fi
    if [ "$implement_seen" -ne 1 ]; then
      printf '%s' "implement phase has not been recorded"
      return 0
    fi
    if [ "$verify_seen" -ne 1 ]; then
      printf '%s' "verify phase has not been recorded"
      return 0
    fi
  fi

  ok_commands=$(governed_work_counter_value "$record_dir" "commands-ok")
  approval_commands=$(governed_work_counter_value "$record_dir" "commands-approval")
  if [ "$ok_commands" -le 0 ] && [ "$approval_commands" -gt 0 ]; then
    printf '%s' "verification command is still awaiting approval"
    return 0
  fi

  printf '%s' ""
}

governed_work_reasoning_gate_reason() {
  record_dir=$1
  assistant_text=${2-}

  if ! governed_work_phase_seen "$record_dir" "understand"; then
    printf '%s' "reasoning intake phase has not been recorded"
    return 0
  fi
  if ! governed_work_phase_seen "$record_dir" "transform"; then
    printf '%s' "reasoning transform phase has not been recorded"
    return 0
  fi
  if ! governed_work_phase_seen "$record_dir" "validate"; then
    printf '%s' "reasoning validation phase has not been recorded"
    return 0
  fi

  reasoning_ok=$(governed_work_counter_value "$record_dir" "reasoning-ok")
  if [ "$reasoning_ok" -le 0 ]; then
    printf '%s' "no successful reasoning transform has been recorded"
    return 0
  fi

  assistant_trimmed=$(governed_work_trim "$assistant_text")
  case "$assistant_trimmed" in
    ""|NONE)
      printf '%s' "final reasoning output is empty"
      return 0
      ;;
  esac

  printf '%s' ""
}

governed_work_acceptance_gate_reason() {
  record_dir=$1
  state_mode=$2
  next_mode=$3
  assistant_text=${4-}

  stage_reason=$(governed_work_done_gate_reason "$record_dir" "$state_mode" "$next_mode")
  if [ -n "$stage_reason" ]; then
    printf '%s' "$stage_reason"
    return 0
  fi

  reasoning_reason=$(governed_work_reasoning_gate_reason "$record_dir" "$assistant_text")
  if [ -n "$reasoning_reason" ]; then
    printf '%s' "$reasoning_reason"
    return 0
  fi

  printf '%s' ""
}

governed_work_acceptance_gate_ok() {
  record_dir=$1
  state_mode=$2
  next_mode=$3
  assistant_text=${4-}
  gate_reason=$(governed_work_acceptance_gate_reason "$record_dir" "$state_mode" "$next_mode" "$assistant_text")
  [ -z "$gate_reason" ]
}

governed_work_done_gate_ok() {
  record_dir=$1
  state_mode=$2
  next_mode=$3
  gate_reason=$(governed_work_done_gate_reason "$record_dir" "$state_mode" "$next_mode")
  [ -z "$gate_reason" ]
}

governed_work_finalize() {
  record_dir=$1
  final_status=$2
  assistant_text=$3
  git_status_text=$4
  git_diff_text=$5
  error_text=${6-}

  if [ ! -d "$record_dir" ]; then
    return 0
  fi

  finished_at=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  printf '%s\n' "$assistant_text" > "$record_dir/final.txt"
  printf '%s\n' "$git_status_text" > "$record_dir/git-status.txt"
  printf '%s\n' "$git_diff_text" > "$record_dir/git-diff.txt"
  printf '%s\n' "$final_status" > "$record_dir/status.txt"
  if [ -n "$error_text" ]; then
    printf '%s\n' "$error_text" > "$record_dir/error.txt"
  fi

  kernel_json=$(governed_kernel_status_json)
  printf '{"status":"%s","finished_at":"%s","assistant":"%s","error":"%s","kernel":%s,"commands_total":"%s","commands_ok":"%s","commands_blocked":"%s","commands_approval":"%s","commands_failed":"%s","reasoning_total":"%s","reasoning_ok":"%s","reasoning_failed":"%s"}\n' \
    "$(json_escape "$final_status")" \
    "$(json_escape "$finished_at")" \
    "$(json_escape "$assistant_text")" \
    "$(json_escape "$error_text")" \
    "$kernel_json" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "commands-total")")" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "commands-ok")")" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "commands-blocked")")" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "commands-approval")")" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "commands-failed")")" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "reasoning-total")")" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "reasoning-ok")")" \
    "$(json_escape "$(governed_work_counter_value "$record_dir" "reasoning-failed")")" > "$record_dir/final-state.json"
}
