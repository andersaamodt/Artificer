# action: session_goal
    workspace_id=$(trim "$(param "workspace_id")")
    conversation_id=$(trim "$(param "conversation_id")")
    op=$(trim "$(param "op")")
    goal_text=$(param "goal")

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

    case "$op" in
      ""|set|start)
        goal_text=$(trim "$goal_text")
        if [ -z "$goal_text" ]; then
          emit_error "goal is required"
          exit 0
        fi
        conversation_goal_write "$conv_dir" "$goal_text" "active" "0"
        ;;
      edit)
        goal_text=$(trim "$goal_text")
        if [ -z "$goal_text" ]; then
          emit_error "goal is required"
          exit 0
        fi
        current_status=$(conversation_goal_status "$conv_dir")
        [ -n "$current_status" ] || current_status="active"
        conversation_goal_write "$conv_dir" "$goal_text" "$current_status"
        ;;
      pause)
        current_goal=$(conversation_goal_text "$conv_dir")
        if [ -n "$(trim "$current_goal")" ]; then
          conversation_goal_mark_paused "$conv_dir" "Paused by user."
        fi
        ;;
      resume)
        current_goal=$(conversation_goal_text "$conv_dir")
        if [ -n "$(trim "$current_goal")" ]; then
          conversation_goal_write "$conv_dir" "$current_goal" "active"
        fi
        ;;
      complete)
        if [ -n "$(trim "$(conversation_goal_text "$conv_dir")")" ]; then
          conversation_goal_mark_complete "$conv_dir"
        fi
        ;;
      delete|clear)
        conversation_goal_clear "$conv_dir"
        ;;
      *)
        emit_error "unknown goal operation"
        exit 0
        ;;
    esac

    queue_fields_json=$(queue_response_fields_for_conversation "$conv_dir")

    printf '{"success":true,"goal":%s,%s}\n' \
      "$(conversation_goal_json_for "$conv_dir")" \
      "$queue_fields_json"
    exit 0
