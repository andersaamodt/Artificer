# action: approval_answer
    workspace_id=$(trim "$(param "workspace_id")")
    conversation_id=$(trim "$(param "conversation_id")")
    decision=$(trim "$(param "decision")")
    scope=$(trim "$(param "scope")")
    match_mode=$(trim "$(param "match_mode")")
    pattern=$(normalize_rule_field "$(param "pattern")")
    command_text=$(normalize_rule_field "$(param "command")")

    if ! valid_id "$workspace_id"; then
      emit_error "invalid workspace_id"
      exit 0
    fi
    if ! valid_id "$conversation_id"; then
      emit_error "invalid conversation_id"
      exit 0
    fi
    conv_dir=$(conversation_dir_for "$workspace_id" "$conversation_id")
    if [ ! -d "$conv_dir" ]; then
      emit_error "conversation not found"
      exit 0
    fi
    case "$decision" in
      allow|deny) ;;
      *) emit_error "invalid decision"; exit 0 ;;
    esac
    case "$scope" in
      once|remember) ;;
      *) scope="once" ;;
    esac
    case "$match_mode" in
      exact|regex) ;;
      *) match_mode="exact" ;;
    esac

    if [ -z "$command_text" ]; then
      command_text=$(trim "$(read_file_line "$(approval_request_command_file_for "$conv_dir")" "")")
    fi
    if [ -n "$command_text" ]; then
      if [ "$match_mode" = "exact" ]; then
        pattern=$command_text
      fi
      if [ "$match_mode" = "regex" ] && [ -z "$pattern" ]; then
        pattern=$(command_text_to_rule_pattern_default "$command_text")
      fi
      append_command_rule "$workspace_id" "$scope" "$decision" "$match_mode" "$pattern"
    else
      if [ "$scope" = "remember" ]; then
        emit_error "no pending command approval"
        exit 0
      fi
    fi

    ensure_queue_layout "$conv_dir"
    queue_dir=$(conversation_queue_dir_for "$conv_dir")
    clear_approval_request "$conv_dir"

    if [ "$decision" = "deny" ]; then
      denied_run_id=$(run_ledger_current_field_for_conversation "$conv_dir" "run_id")
      printf '%s\n' "cancelled" > "$queue_dir/last_status"
      rm -f "$queue_dir/last_error"
      date +%s > "$queue_dir/last_done"
      if valid_id "$denied_run_id"; then
        run_ledger_mark_finished_for_conversation "$conv_dir" "$denied_run_id" "cancelled" "Command approval denied."
      fi
      queue_info=$(queue_state_for_conversation "$conv_dir")
      queue_pending=$(kv_get "pending" "$queue_info")
      queue_running=$(kv_get "running" "$queue_info")
      queue_done=$(kv_get "done" "$queue_info")
      queue_first_id=$(kv_get "first_id" "$queue_info")
      queue_last_status=$(kv_get "last_status" "$queue_info")
      [ -n "$queue_pending" ] || queue_pending=0
      [ -n "$queue_running" ] || queue_running=0
      [ -n "$queue_done" ] || queue_done=0
      printf '{"success":true,"item_id":"","queue_pending":%s,"queue_running":%s,"queue_done":%s,"queue_first_id":"%s","queue_last_status":"%s","approval_request":null}\n' \
        "$queue_pending" "$queue_running" "$queue_done" "$(json_escape "$queue_first_id")" "$(json_escape "$queue_last_status")"
      exit 0
    fi

    retry_prompt=$(latest_user_message_for_conversation "$conv_dir")
    retry_prompt=$(trim "$retry_prompt")
    if [ -z "$retry_prompt" ]; then
      retry_reason=$(trim "$(read_file_line "$(approval_request_reason_file_for "$conv_dir")" "")")
      retry_prompt=$(cat <<EOF
Continue the current task using this approved command.

Approved command:
$command_text
EOF
)
      if [ -n "$retry_reason" ]; then
        retry_prompt="${retry_prompt}

Approval reason:
$retry_reason"
      fi
    elif [ -n "$command_text" ]; then
      retry_prompt=$(cat <<EOF
$retry_prompt

Resume context:
- previously approved command: $command_text
- continue from the interrupted verification step instead of restarting from scratch
EOF
)
    fi

    item_id=$(new_id)
    order=$(queue_allocate_order "$conv_dir" "head")
    queue_item_file=$(queue_item_file_for "$conv_dir" "$order" "$item_id")
    queue_item_meta=$(queue_item_meta_for_path "$queue_item_file")
    printf '%s' "$retry_prompt" > "$queue_item_file"
    retry_run_mode=$(read_file_line "$(queue_last_mode_file_for "$conv_dir")" "")
    retry_assistant_mode=$(read_file_line "$(queue_last_assistant_mode_file_for "$conv_dir")" "")
    retry_compute_budget=$(read_file_line "$(queue_last_compute_budget_file_for "$conv_dir")" "")
    retry_command_exec_mode=$(read_file_line "$(queue_last_command_exec_mode_file_for "$conv_dir")" "")
    retry_command_exec_mode="all"
    retry_permission_mode=$(read_file_line "$(queue_last_permission_mode_file_for "$conv_dir")" "")
    retry_programmer_review=$(read_file_line "$(queue_last_programmer_review_file_for "$conv_dir")" "")
    retry_programmer_review_rounds=$(read_file_line "$(queue_last_programmer_review_rounds_file_for "$conv_dir")" "")
    retry_assay_task_id=$(read_file_line "$(queue_last_assay_task_id_file_for "$conv_dir")" "")
    retry_reflexive_knowledge=$(read_file_line "$(queue_last_reflexive_knowledge_file_for "$conv_dir")" "")
    retry_self_actuation=$(read_file_line "$(queue_last_self_actuation_file_for "$conv_dir")" "")
    retry_empty_skills=$(mktemp)
    retry_empty_attachments=$(mktemp)
    : > "$retry_empty_skills"
    : > "$retry_empty_attachments"
    queue_meta_write "$queue_item_meta" \
      "$retry_run_mode" \
      "$retry_assistant_mode" \
      "$retry_compute_budget" \
      "$retry_command_exec_mode" \
      "$retry_permission_mode" \
      "$retry_programmer_review" \
      "$retry_programmer_review_rounds" \
      "$retry_empty_skills" \
      "$retry_empty_attachments" \
      "$retry_assay_task_id" \
      "" \
      "$retry_reflexive_knowledge" \
      "$retry_self_actuation" \
      ""
    rm -f "$retry_empty_skills" "$retry_empty_attachments"
    printf '%s\n' "queued" > "$queue_dir/last_status"
    rm -f "$queue_dir/last_error"
    date +%s > "$queue_dir/last_done"
    run_ledger_create_queued_for_conversation "$conv_dir" "$item_id" "queue"

    queue_info=$(queue_state_for_conversation "$conv_dir")
    queue_pending=$(kv_get "pending" "$queue_info")
    queue_running=$(kv_get "running" "$queue_info")
    queue_done=$(kv_get "done" "$queue_info")
    queue_first_id=$(kv_get "first_id" "$queue_info")
    queue_last_status=$(kv_get "last_status" "$queue_info")
    [ -n "$queue_pending" ] || queue_pending=0
    [ -n "$queue_running" ] || queue_running=0
    [ -n "$queue_done" ] || queue_done=0

    printf '{"success":true,"item_id":"%s","queue_pending":%s,"queue_running":%s,"queue_done":%s,"queue_first_id":"%s","queue_last_status":"%s","approval_request":null}\n' \
      "$(json_escape "$item_id")" "$queue_pending" "$queue_running" "$queue_done" "$(json_escape "$queue_first_id")" "$(json_escape "$queue_last_status")"
    exit 0
