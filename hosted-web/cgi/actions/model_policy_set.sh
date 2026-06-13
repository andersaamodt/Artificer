# action: model_policy_set
    policy_json=$(param "policy")
    if [ -z "$(trim "$policy_json")" ]; then
      emit_error "policy is required"
      exit 0
    fi
    if ! printf '%s' "$policy_json" | python3 -m json.tool >/dev/null 2>&1; then
      emit_error "policy must be valid JSON"
      exit 0
    fi
    set_model_policy_json "$policy_json"
    exit 0
