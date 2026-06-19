# action: assay_inject_approval_request
    workspace_id=$(trim "$(param "workspace_id")")
    conversation_id=$(trim "$(param "conversation_id")")
    command_text=$(trim "$(param "command")")
    reason_text=$(trim "$(param "reason")")

    if ! valid_id "$workspace_id"; then
      emit_error "invalid workspace_id"
      exit 0
    fi
    if ! valid_id "$conversation_id"; then
      emit_error "invalid conversation_id"
      exit 0
    fi
    if [ -z "$command_text" ]; then
      command_text="./deploy.sh --env production"
    fi
    if [ -z "$reason_text" ]; then
      reason_text="manual-lifecycle-smoke"
    fi

    conv_dir=$(conversation_dir_for "$workspace_id" "$conversation_id")
    if [ ! -d "$conv_dir" ]; then
      emit_error "conversation not found"
      exit 0
    fi

    if ! save_approval_request "$conv_dir" "$command_text" "$reason_text"; then
      emit_error "could not save approval request"
      exit 0
    fi

    ensure_queue_layout "$conv_dir"
    queue_dir=$(conversation_queue_dir_for "$conv_dir")
    printf '%s\n' "awaiting_approval" > "$queue_dir/last_status"
    rm -f "$queue_dir/last_error"
    date +%s > "$queue_dir/last_done"

    approval_request_json=$(approval_request_json_for_conversation "$conv_dir")
    queue_fields_json=$(queue_response_fields_for_conversation "$conv_dir")
    printf '{"success":true,%s,"approval_request":%s}\n' \
      "$queue_fields_json" "$approval_request_json"
    exit 0
