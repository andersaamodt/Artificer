# action: assay_clear_lifecycle_requests
    workspace_id=$(trim "$(param "workspace_id")")
    conversation_id=$(trim "$(param "conversation_id")")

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

    clear_decision_request "$conv_dir"
    clear_approval_request "$conv_dir"

    ensure_queue_layout "$conv_dir"
    queue_dir=$(conversation_queue_dir_for "$conv_dir")
    queue_last_status=$(trim "$(read_file_line "$queue_dir/last_status" "")")
    case "$queue_last_status" in
      awaiting_decision|awaiting_approval)
        printf '%s\n' "done" > "$queue_dir/last_status"
        rm -f "$queue_dir/last_error"
        date +%s > "$queue_dir/last_done"
        ;;
    esac

    queue_fields_json=$(queue_response_fields_for_conversation "$conv_dir")
    printf '{"success":true,%s,"decision_request":null,"approval_request":null}\n' "$queue_fields_json"
    exit 0
