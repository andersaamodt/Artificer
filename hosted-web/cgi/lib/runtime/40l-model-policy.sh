model_policy_capability_catalog_json() {
  cat <<'EOF'
[{"id":"architecture_planning","label":"Architecture and planning","description":"Use a consultant for project strategy, architecture tradeoffs, and long-horizon planning."},{"id":"programming_implementation","label":"Programming implementation","description":"Use a consultant for hard implementation or recovery when the primary model is struggling."},{"id":"code_review","label":"Code review","description":"Use a consultant for reviewer passes, risk checks, and patch critiques."},{"id":"general_reasoning","label":"General reasoning","description":"Use a consultant for broad synthesis, explanation, and non-code reasoning."},{"id":"long_context_synthesis","label":"Long-context synthesis","description":"Use a consultant for large specs, long threads, and cross-file summaries."}]
EOF
}

model_policy_default_json() {
  cat <<'EOF'
{"version":1,"preserve_primary_model":true,"disclosure":"collapsed","capabilities":{"architecture_planning":{"behavior":"ask","model":"","allowed_models":[]},"programming_implementation":{"behavior":"ask","model":"","allowed_models":[]},"code_review":{"behavior":"ask","model":"","allowed_models":[]},"general_reasoning":{"behavior":"ask","model":"","allowed_models":[]},"long_context_synthesis":{"behavior":"ask","model":"","allowed_models":[]}}}
EOF
}

model_policy_read_json() {
  if [ -f "$model_policy_file" ]; then
    python3 - "$model_policy_file" <<'PY'
import json
import sys

try:
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        data = json.load(f)
    if isinstance(data, dict):
        print(json.dumps(data, separators=(",", ":")))
        raise SystemExit(0)
except Exception:
    pass
raise SystemExit(1)
PY
    return $?
  fi
  return 1
}

model_policy_installed_models_json() {
  models=$(list_models_raw || true)
  first_model_line=$(printf '%s\n' "$models" | sed '/^[[:space:]]*$/d' | sed -n '1p')
  if [ -z "$first_model_line" ]; then
    models=$(list_models_from_workspace_data || true)
  fi
  printf '%s\n' "$models" | awk '
    BEGIN { printf "["; first = 1 }
    {
      model = $0
      gsub(/^[[:space:]]+/, "", model)
      gsub(/[[:space:]]+$/, "", model)
      if (model == "") {
        next
      }
      lower = tolower(model)
      if (lower ~ /(embed|embedding|nomic-embed|bge-|e5-|minilm|clip|whisper)/) {
        next
      }
      if (seen[model]) {
        next
      }
      seen[model] = 1
      gsub(/\\/, "\\\\", model)
      gsub(/"/, "\\\"", model)
      if (!first) {
        printf ","
      }
      first = 0
      printf "\"%s\"", model
    }
    END { printf "]" }
  '
}

model_policy_recommendations_json() {
  architecture_model=$(best_model_for_mode_with_capability_guidance "assistant" '{"summary":"planning_architecture","items":[{"id":"planning_architecture","severity_weight":160}],"count":1}' || true)
  programming_model=$(best_programming_model_for_lane "deep" || true)
  review_model=$(best_model_for_mode_with_capability_guidance "assistant" '{"summary":"review_document","items":[{"id":"review_document","severity_weight":120}],"count":1}' || true)
  reasoning_model=$(best_model_for_mode "chat" || true)
  synthesis_model=$(best_model_for_mode_with_capability_guidance "assistant" '{"summary":"research_integration","items":[{"id":"research_integration","severity_weight":140}],"count":1}' || true)
  printf '{"architecture_planning":"%s","programming_implementation":"%s","code_review":"%s","general_reasoning":"%s","long_context_synthesis":"%s"}' \
    "$(json_escape "$architecture_model")" \
    "$(json_escape "$programming_model")" \
    "$(json_escape "$review_model")" \
    "$(json_escape "$reasoning_model")" \
    "$(json_escape "$synthesis_model")"
}

model_policy_normalize_json() {
  raw_json=$1
  installed_json=${2:-[]}
  ARTIFICER_MODEL_POLICY_RAW=$raw_json ARTIFICER_MODEL_POLICY_INSTALLED=$installed_json python3 - <<'PY'
import json
import os

CAPABILITIES = [
    "architecture_planning",
    "programming_implementation",
    "code_review",
    "general_reasoning",
    "long_context_synthesis",
]
BEHAVIORS = {"off", "ask", "automatic-hard-runs"}
DISCLOSURES = {"collapsed", "inline", "off"}

def load_json_env(name, fallback):
    try:
        value = json.loads(os.environ.get(name, "") or "")
        return value
    except Exception:
        return fallback

raw = load_json_env("ARTIFICER_MODEL_POLICY_RAW", {})
installed = load_json_env("ARTIFICER_MODEL_POLICY_INSTALLED", [])
if not isinstance(raw, dict):
    raw = {}
if not isinstance(installed, list):
    installed = []
installed_set = {str(item) for item in installed if str(item)}

out = {
    "version": 1,
    "preserve_primary_model": True,
    "disclosure": "collapsed",
    "capabilities": {},
}
if str(raw.get("disclosure", "")).strip() in DISCLOSURES:
    out["disclosure"] = str(raw.get("disclosure")).strip()

raw_caps = raw.get("capabilities")
if not isinstance(raw_caps, dict):
    raw_caps = {}

for capability_id in CAPABILITIES:
    slot = raw_caps.get(capability_id)
    if not isinstance(slot, dict):
        slot = {}
    behavior = str(slot.get("behavior", "ask")).strip()
    if behavior not in BEHAVIORS:
        behavior = "ask"
    model = str(slot.get("model", "")).strip()
    if model and installed_set and model not in installed_set:
        model = ""
    allowed = slot.get("allowed_models")
    if not isinstance(allowed, list):
        allowed = []
    allowed_out = []
    for item in allowed:
        model_name = str(item).strip()
        if not model_name:
            continue
        if installed_set and model_name not in installed_set:
            continue
        if model_name not in allowed_out:
            allowed_out.append(model_name)
    out["capabilities"][capability_id] = {
        "behavior": behavior,
        "model": model,
        "allowed_models": allowed_out,
    }

print(json.dumps(out, separators=(",", ":")))
PY
}

model_policy_json() {
  installed_json=$(model_policy_installed_models_json)
  current_json=$(model_policy_read_json 2>/dev/null || model_policy_default_json)
  normalized_json=$(model_policy_normalize_json "$current_json" "$installed_json")
  printf '%s' "$normalized_json"
}

model_policy_settings_json() {
  policy_json=$(model_policy_json)
  capabilities_json=$(model_policy_capability_catalog_json)
  installed_json=$(model_policy_installed_models_json)
  recommendations_json=$(model_policy_recommendations_json)
  printf '{"success":true,"provider":"ollama","policy":%s,"capabilities":%s,"installed_models":%s,"recommendations":%s}\n' \
    "$policy_json" \
    "$capabilities_json" \
    "$installed_json" \
    "$recommendations_json"
}

set_model_policy_json() {
  next_json=$1
  installed_json=$(model_policy_installed_models_json)
  normalized_json=$(model_policy_normalize_json "$next_json" "$installed_json")
  mkdir -p "$llm_settings_dir"
  tmp_file=$(mktemp "${TMPDIR:-/tmp}/artificer-model-policy.XXXXXX")
  printf '%s\n' "$normalized_json" > "$tmp_file"
  mv "$tmp_file" "$model_policy_file"
  printf '{"success":true,"provider":"ollama","policy":%s,"capabilities":%s,"installed_models":%s,"recommendations":%s}\n' \
    "$normalized_json" \
    "$(model_policy_capability_catalog_json)" \
    "$installed_json" \
    "$(model_policy_recommendations_json)"
}

model_policy_consultant_for_capability() {
  capability_id=$1
  policy_json=$(model_policy_json)
  ARTIFICER_MODEL_POLICY_JSON=$policy_json ARTIFICER_MODEL_POLICY_CAPABILITY=$capability_id python3 - <<'PY'
import json
import os

try:
    policy = json.loads(os.environ.get("ARTIFICER_MODEL_POLICY_JSON", "") or "{}")
except Exception:
    policy = {}
capability_id = os.environ.get("ARTIFICER_MODEL_POLICY_CAPABILITY", "")
slot = policy.get("capabilities", {}).get(capability_id, {})
if not isinstance(slot, dict):
    raise SystemExit(0)
if slot.get("behavior") != "automatic-hard-runs":
    raise SystemExit(0)
model = str(slot.get("model", "")).strip()
if model:
    print(model)
PY
}
