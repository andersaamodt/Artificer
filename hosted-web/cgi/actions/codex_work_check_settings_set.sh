# action: codex_work_check_settings_set
    requested_mode=$(trim "$(param "mode")")
    persisted_mode=$(set_codex_work_check_mode "$requested_mode")
    printf '{"success":true,"mode":"%s"}\n' "$(json_escape "$persisted_mode")"
    exit 0
