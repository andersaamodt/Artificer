# action: control_plane_sessions
    op=$(trim "$(param "op")")
    workspace_id=$(trim "$(param "workspace_id")")
    conversation_id=$(trim "$(param "conversation_id")")
    title=$(trim "$(param "title")")
    model=$(trim "$(param "model")")
    prompt_text=$(param "prompt")
    position=$(trim "$(param "position")")
    attachments=$(param "attachments")
    run_mode=$(trim "$(param "run_mode")")
    assistant_mode_id=$(trim "$(param "assistant_mode_id")")
    compute_budget=$(trim "$(param "compute_budget")")
    reasoning_effort=$(trim "$(param "reasoning_effort")")
    command_exec_mode=$(trim "$(param "command_exec_mode")")
    permission_mode=$(trim "$(param "permission_mode")")
    reflexive_knowledge=$(trim "$(param "reflexive_knowledge")")
    self_actuation=$(trim "$(param "self_actuation")")
    programmer_review=$(trim "$(param "programmer_review")")
    programmer_review_rounds=$(trim "$(param "programmer_review_rounds")")
    assay_task_id=$(trim "$(param "assay_task_id")")
    explicit_skill_ids=$(param "explicit_skill_ids")
    offset=$(trim "$(param "offset")")
    limit=$(trim "$(param "limit")")
    stream_session=$(trim "$(param "stream_session")")
    include_events=$(trim "$(param "include_events")")
    event_id=$(trim "$(param "event_id")")

    case "$op" in
      ""|list)
        control_plane_sessions_list_json "$workspace_id" "$limit"
        ;;
      get)
        if ! valid_workspace_id "$workspace_id" || ! valid_id "$conversation_id"; then
          emit_error "invalid session coordinates"
          exit 0
        fi
        include_events_flag=1
        case "$include_events" in
          0|false|no)
            include_events_flag=0
            ;;
        esac
        session_json=$(control_plane_session_object_json "$workspace_id" "$conversation_id" 1 "$include_events_flag" || true)
        if [ -z "$session_json" ]; then
          emit_error "session not found"
          exit 0
        fi
        printf '{"success":true,"api_version":"%s","session":%s}\n' "$(json_escape "$(control_plane_api_version)")" "$session_json"
        ;;
      create)
        create_json=$(control_plane_call_action_post_json "new_conversation" "workspace_id" "$workspace_id" "title" "$title" "model" "$model")
        if ! control_plane_json_success "$create_json"; then
          printf '%s\n' "$create_json"
          exit 0
        fi
        created_conversation_id=$(control_plane_json_extract_scalar "$create_json" '((data.get("conversation") or {}).get("id") or "")')
        session_json=$(control_plane_session_object_json "$workspace_id" "$created_conversation_id" 1 1 || true)
        printf '{"success":true,"api_version":"%s","session":%s}\n' "$(json_escape "$(control_plane_api_version)")" "$session_json"
        ;;
      archive)
        archive_json=$(control_plane_call_action_post_json "archive_conversation" "workspace_id" "$workspace_id" "conversation_id" "$conversation_id")
        printf '%s\n' "$archive_json"
        ;;
      codex-check)
        if ! valid_workspace_id "$workspace_id" || ! valid_id "$conversation_id"; then
          emit_error "invalid session coordinates"
          exit 0
        fi
        review_json=$(codex_work_check_request_for_event_json "$workspace_id" "$conversation_id" "$event_id")
        if ! control_plane_json_success "$review_json"; then
          printf '%s\n' "$review_json"
          exit 0
        fi
        session_json=$(control_plane_session_object_json "$workspace_id" "$conversation_id" 1 1 || true)
        printf '{"success":true,"api_version":"%s","review":%s,"session":%s}\n' \
          "$(json_escape "$(control_plane_api_version)")" \
          "$review_json" \
          "$session_json"
        ;;
      message)
        enqueue_json=$(control_plane_call_action_post_json "queue_enqueue" \
          "workspace_id" "$workspace_id" \
          "conversation_id" "$conversation_id" \
          "prompt" "$prompt_text" \
          "position" "$position" \
          "attachments" "$attachments" \
          "run_mode" "$run_mode" \
          "assistant_mode_id" "$assistant_mode_id" \
          "compute_budget" "$compute_budget" \
          "reasoning_effort" "$reasoning_effort" \
          "command_exec_mode" "$command_exec_mode" \
          "permission_mode" "$permission_mode" \
          "reflexive_knowledge" "$reflexive_knowledge" \
          "self_actuation" "$self_actuation" \
          "programmer_review" "$programmer_review" \
          "programmer_review_rounds" "$programmer_review_rounds" \
          "assay_task_id" "$assay_task_id" \
          "explicit_skill_ids" "$explicit_skill_ids")
        if ! control_plane_json_success "$enqueue_json"; then
          printf '%s\n' "$enqueue_json"
          exit 0
        fi
        item_id=$(control_plane_json_extract_scalar "$enqueue_json" 'data.get("item_id", "")')
        session_json=$(control_plane_session_object_json "$workspace_id" "$conversation_id" 1 1 || true)
        printf '{"success":true,"api_version":"%s","item_id":"%s","session":%s}\n' \
          "$(json_escape "$(control_plane_api_version)")" \
          "$(json_escape "$item_id")" \
          "$session_json"
        ;;
      run-next)
        if ! valid_workspace_id "$workspace_id" || ! valid_id "$conversation_id"; then
          emit_error "invalid session coordinates"
          exit 0
        fi
        conv_dir=$(conversation_dir_for "$workspace_id" "$conversation_id")
        if [ ! -d "$conv_dir" ]; then
          emit_error "session not found"
          exit 0
        fi
        effective_stream_session=$stream_session
        if ! valid_id "$effective_stream_session"; then
          effective_stream_session=""
        fi
        if [ -n "$(trim "$prompt_text")" ]; then
          enqueue_json=$(control_plane_call_action_post_json "queue_enqueue" \
            "workspace_id" "$workspace_id" \
            "conversation_id" "$conversation_id" \
            "prompt" "$prompt_text" \
            "position" "$position" \
            "attachments" "$attachments" \
            "run_mode" "$run_mode" \
            "assistant_mode_id" "$assistant_mode_id" \
            "compute_budget" "$compute_budget" \
            "reasoning_effort" "$reasoning_effort" \
            "command_exec_mode" "$command_exec_mode" \
            "permission_mode" "$permission_mode" \
            "reflexive_knowledge" "$reflexive_knowledge" \
            "self_actuation" "$self_actuation" \
            "programmer_review" "$programmer_review" \
            "programmer_review_rounds" "$programmer_review_rounds" \
            "assay_task_id" "$assay_task_id" \
            "explicit_skill_ids" "$explicit_skill_ids")
          if ! control_plane_json_success "$enqueue_json"; then
            printf '%s\n' "$enqueue_json"
            exit 0
          fi
        fi
        take_json=$(control_plane_call_action_post_json "queue_take" \
          "workspace_id" "$workspace_id" \
          "conversation_id" "$conversation_id")
        if ! control_plane_json_success "$take_json"; then
          printf '%s\n' "$take_json"
          exit 0
        fi
        take_busy=$(control_plane_json_extract_scalar "$take_json" 'data.get("busy", False)')
        take_has_item=$(control_plane_json_extract_scalar "$take_json" 'data.get("has_item", False)')
        case "$take_busy" in
          true) take_busy_json=true ;;
          *) take_busy_json=false ;;
        esac
        case "$take_has_item" in
          true)
            if ! valid_id "$effective_stream_session"; then
              effective_stream_session=$(control_plane_stream_session_id)
            fi
            item_id=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("id") or "")')
            item_prompt=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("prompt") or "")')
            attachment_ids_csv=$(control_plane_json_array_csv "$take_json" '[(item.get("id") or "") for item in (((data.get("item") or {}).get("attachments") or [])) if (item.get("id") or "")]')
            explicit_skill_ids_csv=$(control_plane_json_array_csv "$take_json" '((data.get("item") or {}).get("explicit_skill_ids") or [])')
            item_run_mode=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("run_mode") or "")')
            item_assistant_mode_id=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("assistant_mode_id") or "")')
            item_compute_budget=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("compute_budget") or "")')
            item_reasoning_effort=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("reasoning_effort") or "")')
            item_command_exec_mode=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("command_exec_mode") or "")')
            item_permission_mode=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("permission_mode") or "")')
            item_reflexive_knowledge=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("reflexive_knowledge") or "")')
            item_self_actuation=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("self_actuation") or "")')
            item_programmer_review=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("programmer_review") or "")')
            item_programmer_review_rounds=$(control_plane_json_extract_scalar "$take_json" '((data.get("item") or {}).get("programmer_review_rounds") or "")')
            run_next_override_applied=0
            override_run_mode=$(normalize_run_mode_name "$run_mode")
            if [ -n "$run_mode" ] && [ "$override_run_mode" != "$item_run_mode" ]; then
              item_run_mode=$override_run_mode
              run_next_override_applied=1
            fi
            override_assistant_mode_id=$(normalize_assistant_mode_id "$assistant_mode_id")
            if [ -n "$assistant_mode_id" ] && [ "$override_assistant_mode_id" != "$item_assistant_mode_id" ]; then
              item_assistant_mode_id=$override_assistant_mode_id
              run_next_override_applied=1
            fi
            override_compute_budget=$(normalize_compute_budget "$compute_budget")
            if [ -n "$compute_budget" ] && [ "$override_compute_budget" != "$item_compute_budget" ]; then
              item_compute_budget=$override_compute_budget
              run_next_override_applied=1
            fi
            override_reasoning_effort=$(queue_normalize_reasoning_effort "$reasoning_effort")
            if [ -n "$reasoning_effort" ] && [ "$override_reasoning_effort" != "$item_reasoning_effort" ]; then
              item_reasoning_effort=$override_reasoning_effort
              run_next_override_applied=1
            fi
            override_command_exec_mode=$(normalize_command_exec_mode_value "$command_exec_mode")
            if [ -n "$command_exec_mode" ] && [ "$override_command_exec_mode" != "$item_command_exec_mode" ]; then
              item_command_exec_mode=$override_command_exec_mode
              run_next_override_applied=1
            fi
            override_permission_mode=$(normalize_permission_mode_value "$permission_mode")
            if [ -n "$permission_mode" ] && [ "$override_permission_mode" != "$item_permission_mode" ]; then
              item_permission_mode=$override_permission_mode
              run_next_override_applied=1
            fi
            override_reflexive_knowledge=$(normalize_reflexive_knowledge_value "$reflexive_knowledge")
            if [ -n "$reflexive_knowledge" ] && [ "$override_reflexive_knowledge" != "$item_reflexive_knowledge" ]; then
              item_reflexive_knowledge=$override_reflexive_knowledge
              run_next_override_applied=1
            fi
            override_self_actuation=$(normalize_self_actuation_value "$self_actuation")
            if [ -n "$self_actuation" ] && [ "$override_self_actuation" != "$item_self_actuation" ]; then
              item_self_actuation=$override_self_actuation
              run_next_override_applied=1
            fi
            override_programmer_review=$(normalize_programmer_review_enabled_value "$programmer_review")
            if [ -n "$programmer_review" ] && [ "$override_programmer_review" != "$item_programmer_review" ]; then
              item_programmer_review=$override_programmer_review
              run_next_override_applied=1
            fi
            override_programmer_review_rounds=$(normalize_programmer_review_rounds_value "$programmer_review_rounds" 2)
            if [ -n "$programmer_review_rounds" ] && [ "$override_programmer_review_rounds" != "$item_programmer_review_rounds" ]; then
              item_programmer_review_rounds=$override_programmer_review_rounds
              run_next_override_applied=1
            fi
            if [ "$item_run_mode" != "assistant" ]; then
              item_assistant_mode_id=""
            fi
            if [ "$item_run_mode" != "programming" ] && [ "$item_run_mode" != "pentest" ] && [ "$item_run_mode" != "security-audit" ]; then
              item_programmer_review=0
              item_programmer_review_rounds=0
            fi
            if [ "$item_programmer_review" != "1" ]; then
              item_programmer_review_rounds=0
            fi
            if [ "$run_next_override_applied" -eq 1 ]; then
              running_meta_file=$(queue_running_meta_file_for "$conv_dir")
              override_attachments_file=$(mktemp)
              override_skills_file=$(mktemp)
              attachment_ids_to_file "$attachment_ids_csv" "$override_attachments_file"
              skill_ids_to_file "$explicit_skill_ids_csv" "$override_skills_file"
              queue_meta_write "$running_meta_file" "$item_run_mode" "$item_assistant_mode_id" "$item_compute_budget" "$item_command_exec_mode" "$item_permission_mode" "$item_programmer_review" "$item_programmer_review_rounds" "$override_skills_file" "$override_attachments_file" "" "" "$item_reflexive_knowledge" "$item_self_actuation" "$item_reasoning_effort"
              rm -f "$override_attachments_file" "$override_skills_file"
            fi
            run_json=$(control_plane_call_action_post_json "run" \
              "workspace_id" "$workspace_id" \
              "conversation_id" "$conversation_id" \
              "prompt" "$item_prompt" \
              "attachment_ids" "$attachment_ids_csv" \
              "explicit_skill_ids" "$explicit_skill_ids_csv" \
              "run_mode" "$item_run_mode" \
              "assistant_mode_id" "$item_assistant_mode_id" \
              "compute_budget" "$item_compute_budget" \
              "reasoning_effort" "$item_reasoning_effort" \
              "command_exec_mode" "$item_command_exec_mode" \
              "permission_mode" "$item_permission_mode" \
              "reflexive_knowledge" "$item_reflexive_knowledge" \
              "self_actuation" "$item_self_actuation" \
              "programmer_review" "$item_programmer_review" \
              "programmer_review_rounds" "$item_programmer_review_rounds" \
              "queue_item_id" "$item_id" \
              "stream_session" "$effective_stream_session")
            if ! control_plane_json_success "$run_json"; then
              run_error_text=$(control_plane_json_extract_scalar "$run_json" 'data.get("error", "")')
              control_plane_session_run_finalize_if_stuck "$workspace_id" "$conversation_id" "$item_id" "$run_error_text"
              session_json=$(control_plane_session_object_json "$workspace_id" "$conversation_id" 1 1 || true)
              printf '{"success":false,"api_version":"%s","busy":false,"has_item":true,"item_id":"%s","stream_session":"%s","run":%s,"session":%s}\n' \
                "$(json_escape "$(control_plane_api_version)")" \
                "$(json_escape "$item_id")" \
                "$(json_escape "$effective_stream_session")" \
                "$run_json" \
                "$session_json"
              exit 0
            fi
            session_json=$(control_plane_session_object_json "$workspace_id" "$conversation_id" 1 1 || true)
            printf '{"success":true,"api_version":"%s","busy":false,"has_item":true,"item_id":"%s","stream_session":"%s","run":%s,"session":%s}\n' \
              "$(json_escape "$(control_plane_api_version)")" \
              "$(json_escape "$item_id")" \
              "$(json_escape "$effective_stream_session")" \
              "$run_json" \
              "$session_json"
            ;;
          *)
            queue_pending=$(control_plane_json_extract_scalar "$take_json" 'data.get("queue_pending", 0)')
            queue_running=$(control_plane_json_extract_scalar "$take_json" 'data.get("queue_running", 0)')
            queue_done=$(control_plane_json_extract_scalar "$take_json" 'data.get("queue_done", 0)')
            running_item_id=$(control_plane_json_extract_scalar "$take_json" 'data.get("running_item_id", "")')
            queue_first_id=$(control_plane_json_extract_scalar "$take_json" 'data.get("queue_first_id", "")')
            queue_last_status=$(control_plane_json_extract_scalar "$take_json" 'data.get("queue_last_status", "")')
            queue_work_owner=$(control_plane_json_extract_scalar "$take_json" 'data.get("queue_work_owner", "")')
            queue_progress_label=$(control_plane_json_extract_scalar "$take_json" 'data.get("queue_progress_label", "")')
            session_json=$(control_plane_session_object_json "$workspace_id" "$conversation_id" 1 1 || true)
            if [ "$take_busy_json" = "true" ]; then
              running_stream_session=$(trim "$(read_file_line "$(queue_running_stream_session_file_for "$conv_dir")" "")")
              if valid_id "$running_stream_session"; then
                effective_stream_session=$running_stream_session
              else
                effective_stream_session=""
              fi
            fi
            printf '{"success":true,"api_version":"%s","busy":%s,"has_item":false,"item_id":"","running_item_id":"%s","stream_session":"%s","queue_pending":%s,"queue_running":%s,"queue_done":%s,"queue_first_id":"%s","queue_last_status":"%s","queue_work_owner":"%s","queue_progress_label":"%s","session":%s}\n' \
              "$(json_escape "$(control_plane_api_version)")" \
              "$take_busy_json" \
              "$(json_escape "$running_item_id")" \
              "$(json_escape "$effective_stream_session")" \
              "$queue_pending" \
              "$queue_running" \
              "$queue_done" \
              "$(json_escape "$queue_first_id")" \
              "$(json_escape "$queue_last_status")" \
              "$(json_escape "$queue_work_owner")" \
              "$(json_escape "$queue_progress_label")" \
              "$session_json"
            ;;
        esac
        ;;
      events)
        if ! valid_workspace_id "$workspace_id" || ! valid_id "$conversation_id"; then
          emit_error "invalid session coordinates"
          exit 0
        fi
        conv_dir=$(conversation_dir_for "$workspace_id" "$conversation_id")
        if [ ! -d "$conv_dir" ]; then
          emit_error "session not found"
          exit 0
        fi
        printf '{"success":true,"api_version":"%s","session_id":"%s","trace":%s}\n' \
          "$(json_escape "$(control_plane_api_version)")" \
          "$(json_escape "$conversation_id")" \
          "$(control_plane_trace_json_for_conversation "$conv_dir" 1)"
        ;;
      stream)
        control_plane_call_action_get_json "run_stream_poll" "workspace_id" "$workspace_id" "conversation_id" "$conversation_id" "stream_session" "$stream_session" "offset" "$offset"
        ;;
      *)
        emit_error "unsupported control_plane_sessions op"
        ;;
    esac
    exit 0
