#!/bin/sh

case "${1-}" in
--help|--usage|-h)
  cat <<'USAGE'
Usage: artificer-native-backend.sh ACTION [ARGS...]

Actions:
  doctor
  state-root
  prefs-get
  prefs-set-core-root CORE_ROOT
  desktop-prefs-get
  desktop-prefs-set KEY ENABLED
  desktop-value-set KEY VALUE
  desktop-selection-set WORKSPACE_ID CONVERSATION_ID
  remote-status
  remote-enable
  remote-disable
  remote-restart
  remote-install-tor
  remote-set KEY VALUE
  health
  core-status
  core-capabilities
  core-run-context-path WORKSPACE_ID CONVERSATION_ID QUEUE_ITEM_ID
  core-run-context-write WORKSPACE_ID CONVERSATION_ID QUEUE_ITEM_ID PROMPT
  experimental-state
  experimental-set FEATURE ENABLED
  desktop-pilot-state
  desktop-pilot-observe
  desktop-pilot-plan GOAL [EXPECTED] [FALSIFIER]
  desktop-pilot-act ACTION [ARGS...]
  desktop-pilot-verify OUTCOME [PREDICTION_ID] [EVIDENCE]
  desktop-pilot-audit
  verification-state
  verification-predict SCOPE CLAIM EXPECTED [FALSIFIER]
  verification-record OUTCOME [PREDICTION_ID] [EVIDENCE]
  verification-audit
  cognitive-workspace-state
  cognitive-workspace-publish KIND SUMMARY [EVIDENCE] [WORKSPACE_ID] [CONVERSATION_ID]
  cognitive-workspace-list
  cognitive-workspace-audit
  reasoning-policy-state
  reasoning-policy-resolve [POLICY]
  reasoning-policy-set-default POLICY
  memory-evolution-state
  memory-evolution-propose SOURCE SUMMARY [CONFIDENCE]
  memory-evolution-list
  memory-evolution-audit
  knowledge-ingest-state
  knowledge-ingest SOURCE TITLE CONTENT
  knowledge-ingest-list
  knowledge-ingest-audit
  formal-check-state
  formal-check SCOPE INVARIANT SUBJECT CLAIM EXPECTED
  formal-check-list
  formal-check-audit
  run-interpretability-state
  run-interpretability-report RUN_ID OUTCOME FAILURE_MODE EVIDENCE
  run-interpretability-list
  run-interpretability-audit
  harness-evolution-state
  harness-evolution-propose CANDIDATE RATIONALE [METRIC]
  harness-evolution-promote ID STATE EVIDENCE
  harness-evolution-list
  harness-evolution-audit
  model-faculty-state
  model-faculty-register FACULTY PROVIDER PURPOSE [RISK]
  model-faculty-list
  model-faculty-audit
  artifact-regenerator-state
  artifact-regenerator-propose ARTIFACT INTENT FACULTY PROVIDER
  artifact-regenerator-list
  artifact-regenerator-audit
  desktop-snapshot
  memory-state
  memory-search QUERY
  memory-propose TEXT [SCOPE] [SOURCE]
  memory-commit TEXT [SCOPE] [SOURCE]
  memory-forget MEMORY_ID
  memory-list
  memory-review
  memory-audit
  image-generation-status
  image-provider-set COMMAND
  image-provider-clear
  image-generate PROMPT [SIZE]
  image-inspect IMAGE_ID
  image-list
  vision-status
  vision-provider-set PROVIDER [COMMAND]
  vision-provider-clear
  vision-recommendations
  desktop-control-status
  desktop-control-provider-set COMMAND
  desktop-control-provider-clear
  desktop-control-install [PROVIDER]
  desktop-control-observe [APP_NAME]
  desktop-control-snapshot
  desktop-control-front-window-controls [APP_NAME]
  desktop-control-focused-element [APP_NAME]
  desktop-control-open-url URL
  desktop-control-open-app NAME
  desktop-control-reveal-path PATH
  desktop-control-type-text TEXT
  desktop-control-set-focused-value TEXT [APP_NAME]
  desktop-control-click X Y
  desktop-control-click-label LABEL [APP_NAME]
  desktop-control-scroll AMOUNT
  desktop-control-keystroke KEY
  macos-control-status
  macos-control-snapshot
  macos-control-front-window-controls [APP_NAME]
  macos-control-focused-element [APP_NAME]
  macos-control-open-url URL
  macos-control-open-app NAME
  macos-control-reveal-path PATH
  macos-control-type-text TEXT
  macos-control-set-focused-value TEXT [APP_NAME]
  macos-control-click X Y
  macos-control-click-label LABEL [APP_NAME]
  macos-control-scroll AMOUNT
  macos-control-keystroke KEY
  background-agents-state
  background-agents-list
  background-agent-upsert RESIDENT_ID [MANDATE] [ENABLED]
  background-agents-tick
  background-agents-audit
  projects
  projects-state
  projects-state-light
  projects-state-light-uncached
  project-add PATH NAME [COMMAND_EXEC_MODE]
  project-rename WORKSPACE_ID NAME
  project-delete WORKSPACE_ID
  sessions WORKSPACE_ID
  session WORKSPACE_ID CONVERSATION_ID
  session-light WORKSPACE_ID CONVERSATION_ID
  session-create WORKSPACE_ID TITLE [MODEL]
  session-archive WORKSPACE_ID CONVERSATION_ID
  session-set-model WORKSPACE_ID CONVERSATION_ID MODEL
  session-message WORKSPACE_ID CONVERSATION_ID PROMPT RUN_MODE COMPUTE_BUDGET COMMAND_EXEC_MODE PERMISSION_MODE PROGRAMMER_REVIEW PROGRAMMER_REVIEW_ROUNDS REFLEXIVE_KNOWLEDGE SELF_ACTUATION [ATTACHMENT_IDS] [REASONING_EFFORT] [ASSISTANT_MODE_ID]
  draft-get WORKSPACE_ID
  draft-save WORKSPACE_ID DRAFT
  conversation-draft-save WORKSPACE_ID CONVERSATION_ID DRAFT
  attachment-upload WORKSPACE_ID CONVERSATION_ID FILE_PATH [MIME]
  session-run-next WORKSPACE_ID CONVERSATION_ID
  session-events WORKSPACE_ID CONVERSATION_ID [STREAM_SESSION] [OFFSET]
  git-status WORKSPACE_ID
  git-diff WORKSPACE_ID
  git-branches WORKSPACE_ID
  git-checkout-branch WORKSPACE_ID BRANCH [CREATE]
  git-commit WORKSPACE_ID INCLUDE_UNSTAGED MESSAGE [PUSH]
  git-push WORKSPACE_ID
  open-project-target WORKSPACE_ID TARGET
  queue-list WORKSPACE_ID CONVERSATION_ID [LIMIT]
  queue-update WORKSPACE_ID CONVERSATION_ID ITEM_ID PROMPT
  queue-reorder WORKSPACE_ID CONVERSATION_ID ITEM_IDS
  queue-steer WORKSPACE_ID CONVERSATION_ID ITEM_ID
  queue-cancel WORKSPACE_ID CONVERSATION_ID [ITEM_ID]
  queue-stop WORKSPACE_ID CONVERSATION_ID
  session-goal WORKSPACE_ID CONVERSATION_ID OP [GOAL]
  approval-answer WORKSPACE_ID CONVERSATION_ID DECISION SCOPE MATCH_MODE [PATTERN] [COMMAND]
  command-rules-list WORKSPACE_ID
  command-rules-clear WORKSPACE_ID SCOPE
  command-rule-delete WORKSPACE_ID SCOPE INDEX
  decision-answer WORKSPACE_ID CONVERSATION_ID ANSWER
  terminal-session-start WORKSPACE_ID
  terminal-session-poll WORKSPACE_ID SESSION_ID [OFFSET]
  terminal-session-input WORKSPACE_ID SESSION_ID INPUT
  terminal-session-stop WORKSPACE_ID SESSION_ID
  dictation-status
  dictation-language-get
  dictation-language-set LANGUAGE
  dictation-prewarm-get
  dictation-prewarm-set ENABLED
  dictation-shortcuts-get
  dictation-shortcuts-set HOLD TOGGLE
  dictation-install-start
  dictation-install-status JOB_ID
  dictation-install-cancel JOB_ID
  dictation-start [LANGUAGE]
  dictation-levels [SESSION_ID]
  dictation-stop SESSION_ID
  dictation-transcribe-file AUDIO_PATH [LANGUAGE]
  codex-work-check-settings
  codex-work-check-mode-set MODE
  self-improve-settings
  session-codex-check WORKSPACE_ID CONVERSATION_ID [EVENT_ID]
  self-improve-run-options-set OBJECTIVE COMPETITION_ENABLED CHALLENGER_MODEL SOURCE_PAPERS SOURCE_WEB SOURCE_RUNTIME SOURCE_REPO SOURCE_PLATFORM
  self-improve-run MODEL OBJECTIVE COMPETITION_ENABLED CHALLENGER_MODEL SOURCE_PAPERS SOURCE_WEB SOURCE_RUNTIME SOURCE_REPO SOURCE_PLATFORM
  self-improve-plugin-set PLUGIN_ID ENABLED OPERATOR_POLICY OPERATOR_LOCK
  self-improve-plugin-delete PLUGIN_ID
  self-improve-archived-plugin-restore ARCHIVE_ENTRY_ID
  self-improve-archived-plugin-delete ARCHIVE_ENTRY_ID
  automations
  automation-upsert WORKSPACE_ID CONVERSATION_ID NAME PROMPT SCHEDULE_KIND SCHEDULE_VALUE ENABLED ALLOW_SELF_RESCHEDULE RUN_MODE COMPUTE_BUDGET COMMAND_EXEC_MODE PERMISSION_MODE PROGRAMMER_REVIEW PROGRAMMER_REVIEW_ROUNDS NEXT_RUN [AUTOMATION_ID]
  automation-run AUTOMATION_ID
  automation-toggle AUTOMATION_ID ENABLED
  automation-delete AUTOMATION_ID
  triage-list
  triage-decide PROPOSAL_ID DECISION
  triage-suppress PROPOSAL_ID SCOPE
  triage-cleanup DIRECTIVE
  multi-agent-state
  multi-agent-get WORKSPACE_ID
  multi-agent-workspace-update WORKSPACE_ID CONTEXT_SHARING DILEMMA_SURFACING AMENDMENTS INTERPRETATION_LOG COMMITMENTS ATTENTION_POLICIES
  multi-agent-resident-spawn WORKSPACE_ID RESIDENT_ID VISIBLE BACKGROUND RESERVE_COMPUTE MODEL
  multi-agent-resident-update WORKSPACE_ID RESIDENT_ID ENABLED VISIBLE BACKGROUND RESERVE_COMPUTE MODEL
  mode-runtime-state
  mode-runtime-tick [WORKSPACE_ID] [CONVERSATION_ID]
  mode-runtime-generate-proposals
  improvement-proposal-decide PROPOSAL_ID DECISION NOTE
  controller-variant-promote VARIANT_ID
  controller-variant-rollback
  failure-taxonomy-query CATEGORY SEVERITY SURFACE MODE LIMIT
  models
  model-catalog
  model-install-start MODEL
  model-install-status JOB_ID
  model-uninstall MODEL
  llm-runtime-settings-get
  llm-runtime-settings-set USE_GPU DEFAULT_MODEL SMART_TITLES
  git-runtime-settings-get
  git-runtime-settings-set WORKFLOW_POLICY AMBIGUITY_POLICY
  automation-daemon-status
  automation-daemon-enable
  automation-daemon-pause
  automation-daemon-resume
  automation-daemon-disable
  automation-daemon-tick
  open-web
USAGE
  exit 0
  ;;
esac

set -eu

action=${1-}
shift || true

home=${HOME:?}
nl='
'
cr=$(printf '\r')
script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
project_dir=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
. "$script_dir/artificer-paths.sh"
wizardry_dir=${WIZARDRY_DIR:-"$home/.wizardry"}
PATH="$wizardry_dir/spells/.imps/cgi:${CARGO_HOME:-$home/.cargo}/bin:$home/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin:/opt/homebrew/bin${PATH:+:$PATH}"

config_root() {
  printf '%s\n' "${XDG_CONFIG_HOME:-"$home/.config"}/wizardry-apps/artificer-native"
}

prefs_file() {
  printf '%s\n' "$(config_root)/ui-prefs.conf"
}

desktop_prefs_dir() {
  printf '%s\n' "${XDG_CONFIG_HOME:-"$home/.config"}/artificer"
}

desktop_prefs_file() {
  printf '%s\n' "$(desktop_prefs_dir)/ui-prefs.env"
}

legacy_voice_state_dir() {
  printf '%s\n' "${XDG_STATE_HOME:-$home/.local/state}/artificer-native/voice-automations"
}

run_path_command_compat() {
  cmd_name=$1
  shift
  cmd_path=$(command -v "$cmd_name" 2>/dev/null || true)
  [ -n "$cmd_path" ] || return 127
  if [ -f "$cmd_path" ]; then
    sh "$cmd_path" "$@"
    return $?
  fi
  "$cmd_name" "$@"
}

artificer_state_root_dir() {
  if [ -n "${ARTIFICER_DATA_ROOT-}" ]; then
    printf '%s\n' "$ARTIFICER_DATA_ROOT"
    return 0
  fi
  if command -v get-site-data-dir >/dev/null 2>&1; then
    run_path_command_compat get-site-data-dir "artificer"
    return 0
  fi
  printf '%s\n' "${ARTIFICER_STATE_ROOT:-${XDG_STATE_HOME:-$home/.local/state}/artificer}"
}

workspaces_root_dir() {
  printf '%s\n' "$(artificer_state_root_dir)/workspaces"
}

reject_line_breaks() {
  value=${1-}
  label=${2-value}
  case "$value" in
    *"$nl"*|*"$cr"*)
      printf '%s\n' "artificer-native-backend: $label must not contain line breaks" >&2
      exit 2
      ;;
  esac
}

voice_recognition_root_dir() {
  if [ -n "${VOICE_RECOGNITION_ROOT_DIR-}" ]; then
    reject_line_breaks "$VOICE_RECOGNITION_ROOT_DIR" "voice recognition root"
    printf '%s\n' "$VOICE_RECOGNITION_ROOT_DIR"
    return 0
  fi
  if [ -n "${WIZARDRY_VOICE_RECOGNITION_DIR-}" ]; then
    reject_line_breaks "$WIZARDRY_VOICE_RECOGNITION_DIR" "voice recognition root"
    printf '%s\n' "$WIZARDRY_VOICE_RECOGNITION_DIR"
    return 0
  fi
  root="${XDG_STATE_HOME:-"$home/.local/state"}/wizardry/voice-recognition"
  reject_line_breaks "$root" "voice recognition root"
  printf '%s\n' "$root"
}

json_escape() {
  python3 - "$1" <<'PY'
import json
import sys
print(json.dumps(sys.argv[1] if len(sys.argv) > 1 else ""))
PY
}

json_get_field() {
  python3 - "$1" "$2" <<'PY'
import json
import sys

try:
    data = json.loads(sys.argv[1])
except Exception:
    print("")
    raise SystemExit(0)
value = data.get(sys.argv[2], "")
if value is None:
    value = ""
print(str(value))
PY
}

json_is_object() {
  python3 - "$1" <<'PY'
import json
import sys

try:
    data = json.loads(sys.argv[1])
except Exception:
    print("0")
    raise SystemExit(0)
print("1" if isinstance(data, dict) else "0")
PY
}

json_has_field() {
  python3 - "$1" "$2" <<'PY'
import json
import sys

try:
    data = json.loads(sys.argv[1])
except Exception:
    print("0")
    raise SystemExit(0)
print("1" if sys.argv[2] in data else "0")
PY
}

json_get_json_field() {
  python3 - "$1" "$2" <<'PY'
import json
import sys

try:
    data = json.loads(sys.argv[1])
except Exception:
    print("null")
    raise SystemExit(0)
value = data.get(sys.argv[2], None)
print(json.dumps(value))
PY
}

json_error() {
  message=${1-error}
  printf '{"success":false,"error":%s}\n' "$(json_escape "$message")"
}

normalize_native_reasoning_effort() {
  value=$(printf '%s' "${1-}" | tr '[:upper:]' '[:lower:]')
  case "$value" in
    low|medium|high|extra-high|auto)
      printf '%s' "$value"
      ;;
    *)
      printf '%s' "auto"
      ;;
  esac
}

auto_native_reasoning_effort_for_query() {
  prompt_text=${1-}
  run_mode_value=$(printf '%s' "${2-auto}" | tr '[:upper:]' '[:lower:]')
  compute_budget_value=$(printf '%s' "${3-auto}" | tr '[:upper:]' '[:lower:]')
  attachments_value=${4-}
  prompt_lower=$(printf '%s' "$prompt_text" | tr '[:upper:]' '[:lower:]')
  prompt_chars=$(printf '%s' "$prompt_text" | wc -c | tr -d '[:space:]')
  [ -n "$prompt_chars" ] || prompt_chars=0

  case "$run_mode_value" in
    pentest|security-audit)
      printf '%s' "extra-high"
      return 0
      ;;
  esac

  case "$prompt_lower" in
    *"security audit"*|*"pentest"*|*"threat model"*|*"exploit"*|*"vulnerability"*|*"cve"*|*"adversarial"*|*"auth bypass"*|*"permission model"*|*"data loss"*|*"cryptograph"*|*"prompt injection"*)
      printf '%s' "extra-high"
      return 0
      ;;
  esac

  case "$run_mode_value" in
    programming|report|gui-testing|assistant)
      printf '%s' "high"
      return 0
      ;;
  esac

  case "$compute_budget_value" in
    long|until-complete)
      printf '%s' "high"
      return 0
      ;;
  esac

  if [ -n "$attachments_value" ]; then
    printf '%s' "high"
    return 0
  fi

  case "$prompt_lower" in
    *"architecture"*|*"migration"*|*"refactor"*|*"debug"*|*"investigate"*|*"root cause"*|*"failing ci"*|*"implement"*|*"build"*|*"design"*|*"compare"*|*"analyze"*|*"research"*|*"review"*|*"verify"*|*"regression"*|*"race condition"*|*"concurrency"*|*"native"*|*"frontend"*|*"backend"*)
      printf '%s' "high"
      return 0
      ;;
  esac

  case "$run_mode_value" in
    chat|instant|auto|"")
      if [ "$prompt_chars" -le 140 ]; then
        case "$prompt_lower" in
          hi|hello|hey|thanks|thank\ you|ok|okay|yes|no|*" what time"*|*" date"*|*" status"*|*" list "*|*" show "*)
            printf '%s' "low"
            return 0
            ;;
        esac
      fi
      ;;
  esac

  printf '%s' "medium"
}

read_pref() {
  key=$1
  file=$(prefs_file)
  [ -f "$file" ] || return 1
  awk -F= -v wanted="$key" '$1 == wanted { print substr($0, index($0, "=") + 1); found = 1 } END { exit found ? 0 : 1 }' "$file"
}

write_pref() {
  key=$1
  value=$2
  reject_line_breaks "$key" "preference key"
  reject_line_breaks "$value" "preference value"
  case "$key" in
    core_root) ;;
    *)
      printf '%s\n' "artificer-native-backend: unsupported preference key" >&2
      exit 2
      ;;
  esac
  mkdir -p "$(config_root)"
  file=$(prefs_file)
  tmp_file=$(mktemp "${TMPDIR:-/tmp}/artificer-native-prefs.XXXXXX")
  if [ -f "$file" ]; then
    awk -F= -v wanted="$key" '$1 != wanted' "$file" > "$tmp_file"
  fi
  printf '%s=%s\n' "$key" "$value" >> "$tmp_file"
  mv "$tmp_file" "$file"
}

canonical_desktop_pref_key() {
  key=$1
  reject_line_breaks "$key" "desktop preference key"
  case "$key" in
    background_mode|menu_bar_icon|remote_bridge|remote_tor|remote_lan|remote_allow_execute|remote_allow_self_actuation)
      printf '%s\n' "$key"
      ;;
    *)
      printf '%s\n' "artificer-native-backend: unsupported desktop preference key" >&2
      exit 2
      ;;
  esac
}

canonical_desktop_value_key() {
  key=$1
  reject_line_breaks "$key" "desktop preference key"
  case "$key" in
    selected_workspace_id|selected_conversation_id|theme_id|organize_mode|organize_sort|organize_show|workspace_order|conversation_order_by_workspace)
      printf '%s\n' "$key"
      ;;
    *)
      printf '%s\n' "artificer-native-backend: unsupported desktop value key" >&2
      exit 2
      ;;
  esac
}

bool_pref_value() {
  value=$1
  reject_line_breaks "$value" "desktop preference value"
  case "$value" in
    1|true|yes|on|enabled) printf '%s\n' 1 ;;
    0|false|no|off|disabled) printf '%s\n' 0 ;;
    *)
      printf '%s\n' "artificer-native-backend: desktop preference value must be boolean" >&2
      exit 2
      ;;
  esac
}

read_desktop_pref() {
  prune_legacy_voice_runtime
  key=$(canonical_desktop_pref_key "$1")
  file=$(desktop_prefs_file)
  [ -f "$file" ] || return 1
  awk -F= -v wanted="$key" '$1 == wanted { print substr($0, index($0, "=") + 1); found = 1 } END { exit found ? 0 : 1 }' "$file"
}

write_desktop_pref() {
  prune_legacy_voice_runtime
  key=$(canonical_desktop_pref_key "$1")
  value=$(bool_pref_value "$2")
  mkdir -p "$(desktop_prefs_dir)"
  file=$(desktop_prefs_file)
  tmp_file=$(mktemp "${TMPDIR:-/tmp}/artificer-native-desktop-prefs.XXXXXX")
  if [ -f "$file" ]; then
    awk -F= -v wanted="$key" '$1 != wanted' "$file" > "$tmp_file"
  fi
  printf '%s=%s\n' "$key" "$value" >> "$tmp_file"
  mv "$tmp_file" "$file"
}

write_desktop_value() {
  prune_legacy_voice_runtime
  key=$(canonical_desktop_value_key "$1")
  value=$2
  reject_line_breaks "$value" "desktop preference value"
  mkdir -p "$(desktop_prefs_dir)"
  file=$(desktop_prefs_file)
  tmp_file=$(mktemp "${TMPDIR:-/tmp}/artificer-native-desktop-prefs.XXXXXX")
  if [ -f "$file" ]; then
    awk -F= -v wanted="$key" '$1 != wanted' "$file" > "$tmp_file"
  fi
  printf '%s=%s\n' "$key" "$value" >> "$tmp_file"
  mv "$tmp_file" "$file"
}

read_desktop_value() {
  prune_legacy_voice_runtime
  key=$(canonical_desktop_value_key "$1")
  file=$(desktop_prefs_file)
  [ -f "$file" ] || return 1
  awk -F= -v wanted="$key" '$1 == wanted { print substr($0, index($0, "=") + 1); found = 1 } END { exit found ? 0 : 1 }' "$file"
}

prune_legacy_voice_runtime() {
  if [ "${ARTIFICER_LEGACY_VOICE_PRUNED-0}" = 1 ]; then
    return 0
  fi
  ARTIFICER_LEGACY_VOICE_PRUNED=1

  file=$(desktop_prefs_file)
  if [ -f "$file" ]; then
    tmp_file=$(mktemp "${TMPDIR:-/tmp}/artificer-native-desktop-prefs.XXXXXX")
    awk -F= '$1 !~ /^voice_/' "$file" > "$tmp_file"
    if cmp -s "$file" "$tmp_file"; then
      rm -f "$tmp_file"
    else
      mv "$tmp_file" "$file"
    fi
  fi

  rm -rf "$(legacy_voice_state_dir)"
  rm -f "$home/Library/LaunchAgents/com.artificer.voice-automations.plist" \
        "$home/Library/LaunchAgents/com.artificer.voice-commands.plist"
}

workspace_exists() {
  workspace_id=$1
  [ -n "$workspace_id" ] || return 1
  [ -d "$(workspaces_root_dir)/$workspace_id" ]
}

workspace_for_conversation() {
  conversation_id=$1
  [ -n "$conversation_id" ] || return 1
  for ws_dir in "$(workspaces_root_dir)"/*; do
    [ -d "$ws_dir" ] || continue
    if [ -d "$ws_dir/conversations/$conversation_id" ]; then
      basename "$ws_dir"
      return 0
    fi
  done
  return 1
}

normalize_desktop_selection() {
  workspace_id=$1
  conversation_id=$2
  normalized_workspace_id=$workspace_id
  normalized_conversation_id=$conversation_id

  if [ -n "$normalized_workspace_id" ] && ! workspace_exists "$normalized_workspace_id"; then
    normalized_workspace_id=
  fi

  if [ -n "$normalized_conversation_id" ]; then
    conversation_workspace_id=$(workspace_for_conversation "$normalized_conversation_id" 2>/dev/null || printf '')
    if [ -n "$conversation_workspace_id" ]; then
      normalized_workspace_id=$conversation_workspace_id
    else
      normalized_conversation_id=
    fi
  fi

  printf '%s\n%s\n' "$normalized_workspace_id" "$normalized_conversation_id"
}

desktop_prefs_json() {
  background_mode=$(read_desktop_pref background_mode 2>/dev/null || printf '%s\n' 0)
  menu_bar_icon=$(read_desktop_pref menu_bar_icon 2>/dev/null || printf '%s\n' 0)
  theme_id=$(read_desktop_value theme_id 2>/dev/null || printf 'system')
  organize_mode=$(read_desktop_value organize_mode 2>/dev/null || printf 'project')
  organize_sort=$(read_desktop_value organize_sort 2>/dev/null || printf 'updated')
  organize_show=$(read_desktop_value organize_show 2>/dev/null || printf 'all')
  workspace_order=$(read_desktop_value workspace_order 2>/dev/null || printf '[]')
  conversation_order_by_workspace=$(read_desktop_value conversation_order_by_workspace 2>/dev/null || printf '{}')
  selected_workspace_id=$(read_desktop_value selected_workspace_id 2>/dev/null || printf '')
  selected_conversation_id=$(read_desktop_value selected_conversation_id 2>/dev/null || printf '')
  remote_bridge=$(read_desktop_pref remote_bridge 2>/dev/null || printf '%s\n' 0)
  remote_tor=$(read_desktop_pref remote_tor 2>/dev/null || printf '%s\n' 0)
  remote_lan=$(read_desktop_pref remote_lan 2>/dev/null || printf '%s\n' 0)
  remote_allow_execute=$(read_desktop_pref remote_allow_execute 2>/dev/null || printf '%s\n' 0)
  remote_allow_self_actuation=$(read_desktop_pref remote_allow_self_actuation 2>/dev/null || printf '%s\n' 0)
  background_mode=$(bool_pref_value "$background_mode" 2>/dev/null || printf '%s\n' 0)
  menu_bar_icon=$(bool_pref_value "$menu_bar_icon" 2>/dev/null || printf '%s\n' 0)
  case "$organize_mode" in project|chrono) ;; *) organize_mode=project ;; esac
  case "$organize_sort" in updated|created) ;; *) organize_sort=updated ;; esac
  case "$organize_show" in all|relevant|running) ;; *) organize_show=all ;; esac
  remote_bridge=$(bool_pref_value "$remote_bridge" 2>/dev/null || printf '%s\n' 0)
  remote_tor=$(bool_pref_value "$remote_tor" 2>/dev/null || printf '%s\n' 0)
  remote_lan=$(bool_pref_value "$remote_lan" 2>/dev/null || printf '%s\n' 0)
  remote_allow_execute=$(bool_pref_value "$remote_allow_execute" 2>/dev/null || printf '%s\n' 0)
  remote_allow_self_actuation=$(bool_pref_value "$remote_allow_self_actuation" 2>/dev/null || printf '%s\n' 0)
  normalized_selection=$(normalize_desktop_selection "$selected_workspace_id" "$selected_conversation_id")
  selected_workspace_id_normalized=$(printf '%s\n' "$normalized_selection" | sed -n '1p')
  selected_conversation_id_normalized=$(printf '%s\n' "$normalized_selection" | sed -n '2p')
  if [ "$selected_workspace_id" != "$selected_workspace_id_normalized" ]; then
    write_desktop_value selected_workspace_id "$selected_workspace_id_normalized"
  fi
  if [ "$selected_conversation_id" != "$selected_conversation_id_normalized" ]; then
    write_desktop_value selected_conversation_id "$selected_conversation_id_normalized"
  fi
  selected_workspace_id=$selected_workspace_id_normalized
  selected_conversation_id=$selected_conversation_id_normalized
  printf '{"success":true,"background_mode":%s,"menu_bar_icon":%s,"theme_id":%s,"organize_mode":%s,"organize_sort":%s,"organize_show":%s,"workspace_order":%s,"conversation_order_by_workspace":%s,"selected_workspace_id":%s,"selected_conversation_id":%s,"remote_bridge":%s,"remote_tor":%s,"remote_lan":%s,"remote_allow_execute":%s,"remote_allow_self_actuation":%s}\n' \
    "$([ "$background_mode" = 1 ] && printf true || printf false)" \
    "$([ "$menu_bar_icon" = 1 ] && printf true || printf false)" \
    "$(json_escape "$theme_id")" \
    "$(json_escape "$organize_mode")" \
    "$(json_escape "$organize_sort")" \
    "$(json_escape "$organize_show")" \
    "$(json_escape "$workspace_order")" \
    "$(json_escape "$conversation_order_by_workspace")" \
    "$(json_escape "$selected_workspace_id")" \
    "$(json_escape "$selected_conversation_id")" \
    "$([ "$remote_bridge" = 1 ] && printf true || printf false)" \
    "$([ "$remote_tor" = 1 ] && printf true || printf false)" \
    "$([ "$remote_lan" = 1 ] && printf true || printf false)" \
    "$([ "$remote_allow_execute" = 1 ] && printf true || printf false)" \
    "$([ "$remote_allow_self_actuation" = 1 ] && printf true || printf false)"
}

candidate_core_roots() {
  if [ -n "${ARTIFICER_CORE_ROOT-}" ]; then
    printf '%s\n' "$ARTIFICER_CORE_ROOT"
  fi
  case "$project_dir" in
    *.app/Contents/Resources/artificer-app)
      printf '%s\n' "$project_dir"
      ;;
  esac
  if value=$(read_pref core_root 2>/dev/null); then
    [ -n "$value" ] && printf '%s\n' "$value"
  fi
  printf '%s\n' "$project_dir"
  printf '%s\n' "$project_dir/vendor/artificer"
  printf '%s\n' "$project_dir/../artificer"
  printf '%s\n' "$home/git/artificer-nonnative"
  printf '%s\n' "$home/.local/share/artificer/app"
  printf '%s\n' "$home/git/artificer"
}

resolve_core_root() {
  candidate_core_roots | while IFS= read -r candidate; do
    [ -n "$candidate" ] || continue
    reject_line_breaks "$candidate" "core root"
    if [ -x "$candidate/hosted-web/scripts/artificer-runtime-client" ] && [ -x "$candidate/hosted-web/cgi/artificer-api" ]; then
      cd "$candidate" 2>/dev/null && pwd -P
      exit 0
    fi
  done
}

core_root_cached=
core_root_resolved=0

current_core_root() {
  if [ "${core_root_resolved:-0}" != 1 ]; then
    core_root_cached=$(resolve_core_root 2>/dev/null || true)
    core_root_resolved=1
  fi
  printf '%s\n' "$core_root_cached"
}

resolve_artificer_core_binary() {
  if [ -n "${ARTIFICER_CORE_BIN-}" ]; then
    reject_line_breaks "$ARTIFICER_CORE_BIN" "Artificer core binary"
    if [ -x "$ARTIFICER_CORE_BIN" ]; then
      printf '%s\n' "$ARTIFICER_CORE_BIN"
      return 0
    fi
  fi
  candidate=$(resolve_responsive_artificer_core_binary $(artificer_core_candidate_paths) 2>/dev/null || true)
  [ -n "$candidate" ] && {
    printf '%s\n' "$candidate"
    return 0
  }
  return 1
}

artificer_core_candidate_paths() {
  core_root=$(current_core_root)
  if [ -n "${ARTIFICER_CORE_BIN-}" ]; then
    reject_line_breaks "$ARTIFICER_CORE_BIN" "Artificer core binary"
    [ -x "$ARTIFICER_CORE_BIN" ] && printf '%s\n' "$ARTIFICER_CORE_BIN"
    return 0
  fi
  if [ -n "${ARTIFICER_CORE_CANDIDATES-}" ]; then
    reject_line_breaks "$ARTIFICER_CORE_CANDIDATES" "Artificer core candidates"
    old_ifs=$IFS
    IFS=:
    set -- $ARTIFICER_CORE_CANDIDATES
    IFS=$old_ifs
    for candidate_path in "$@"; do
      [ -n "$candidate_path" ] && printf '%s\n' "$candidate_path"
    done
    return 0
  fi
  if [ -n "$core_root" ] && [ "$core_root" != "$project_dir" ]; then
    printf '%s\n' \
      "$project_dir/bin/artificer-core" \
      "$(artificer_core_binary_path debug)" \
      "$(artificer_core_binary_path release)" \
      "$core_root/bin/artificer-core"
  else
    printf '%s\n' \
      "$project_dir/bin/artificer-core" \
      "$(artificer_core_binary_path debug)" \
      "$(artificer_core_binary_path release)"
  fi
}

artificer_core_probe_cache_file() {
  printf '%s\n' "${XDG_STATE_HOME:-$home/.local/state}/artificer/compiled-core-probe-cache.json"
}

resolve_responsive_artificer_core_binary() {
  command -v python3 >/dev/null 2>&1 || return 1
  artificer_core_probe_timeout=${ARTIFICER_CORE_PROBE_TIMEOUT_SEC:-1}
  artificer_core_probe_negative_ttl=${ARTIFICER_CORE_PROBE_NEGATIVE_TTL_SEC:-90}
  artificer_core_probe_positive_ttl=${ARTIFICER_CORE_PROBE_POSITIVE_TTL_SEC:-5}
  cache_file=$(artificer_core_probe_cache_file)
  cache_dir=${cache_file%/*}
  mkdir -p "$cache_dir"
  python3 - "$artificer_core_probe_timeout" "$artificer_core_probe_negative_ttl" "$artificer_core_probe_positive_ttl" "$cache_file" "$@" <<'PY'
import json
import os
import subprocess
import sys
import time

try:
    timeout_seconds = max(float(sys.argv[1]), 0.05)
except ValueError:
    timeout_seconds = 1.0
try:
    negative_ttl = max(float(sys.argv[2]), 0.0)
except ValueError:
    negative_ttl = 90.0
try:
    positive_ttl = max(float(sys.argv[3]), 0.0)
except ValueError:
    positive_ttl = 5.0
cache_path = sys.argv[4]
paths = [path for path in sys.argv[5:] if path and os.access(path, os.X_OK)]
if not paths:
    raise SystemExit(1)
xattr_command = os.environ.get("ARTIFICER_CORE_XATTR_COMMAND", "xattr")
spctl_command = os.environ.get("ARTIFICER_CORE_SPCTL_COMMAND", "spctl")
seen = set()
unique_paths = []
for path in paths:
    normalized = os.path.realpath(path)
    if normalized in seen:
        continue
    seen.add(normalized)
    unique_paths.append(path)
unique_paths.sort(key=lambda path: os.stat(path).st_mtime, reverse=True)

cache = {}
try:
    with open(cache_path, "r", encoding="utf-8") as handle:
        loaded = json.load(handle)
        if isinstance(loaded, dict):
            cache = loaded
except Exception:
    cache = {}

now = time.time()
pending = []
cached_responsive = []
updated_cache = {}

for candidate in unique_paths:
    try:
        stat = os.stat(candidate)
    except OSError:
        continue
    signature = f"{os.path.realpath(candidate)}|{stat.st_size}|{getattr(stat, 'st_mtime_ns', int(stat.st_mtime * 1_000_000_000))}"
    cache_entry = cache.get(signature)
    if isinstance(cache_entry, dict):
        checked_at = float(cache_entry.get("checked_at", 0.0) or 0.0)
        age = max(0.0, now - checked_at)
        status = str(cache_entry.get("status", ""))
        if status == "responsive" and age <= positive_ttl:
            cached_responsive.append((candidate, stat.st_mtime, signature))
            updated_cache[signature] = cache_entry
            continue
        if status == "unresponsive" and age <= negative_ttl:
            updated_cache[signature] = cache_entry
            continue
    pending.append((candidate, stat.st_mtime, signature))

responsive = []
processes = {}
platform = sys.platform

def has_policy_xattr(candidate):
    # macOS now attaches provenance broadly inside installed app bundles, and in
    # practice that metadata can persist even after explicit xattr deletes. It
    # is not a reliable signal that a candidate needs a Gatekeeper-style
    # execution probe. Quarantine is the meaningful "downloaded / policy-gated"
    # marker for the blocked-policy diagnostic path.
    for attr_name in ("com.apple.quarantine",):
        try:
            probe = subprocess.run(
                [xattr_command, "-p", attr_name, candidate],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=0.5,
                check=False,
            )
            if probe.returncode == 0:
                return True
        except Exception:
            continue
    return False

for candidate, mtime, signature in pending:
    if platform == "darwin":
        if has_policy_xattr(candidate):
            try:
                assessment = subprocess.run(
                    [spctl_command, "-a", "-t", "exec", candidate],
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                    timeout=min(max(timeout_seconds, 0.1), 2.0),
                    check=False,
                )
                if assessment.returncode != 0:
                    detail = (assessment.stdout or "").strip()
                    updated_cache[signature] = {
                        "status": "blocked-execution-policy",
                        "checked_at": now,
                        "path": candidate,
                        "detail": detail[:400],
                    }
                    continue
            except Exception:
                pass
    try:
        process = subprocess.Popen(
            [candidate, "status"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    except OSError:
        updated_cache[signature] = {
            "status": "launch-error",
            "checked_at": now,
            "path": candidate,
        }
        continue
    processes[process.pid] = (process, candidate, mtime, signature)

deadline = time.time() + timeout_seconds
while processes and time.time() < deadline:
    remaining = list(processes.items())
    for pid, (process, candidate, mtime, signature) in remaining:
        return_code = process.poll()
        if return_code is None:
            continue
        status = "responsive" if return_code == 0 else "unresponsive"
        updated_cache[signature] = {
            "status": status,
            "checked_at": time.time(),
            "path": candidate,
        }
        if return_code == 0:
            responsive.append((candidate, mtime, signature))
        del processes[pid]
    if processes:
        time.sleep(0.02)

for process, candidate, mtime, signature in processes.values():
    try:
        process.kill()
        process.wait(timeout=0.2)
    except Exception:
        pass
    updated_cache[signature] = {
        "status": "unresponsive",
        "checked_at": time.time(),
        "path": candidate,
    }

if cached_responsive and not responsive:
    cached_responsive.sort(key=lambda item: item[1], reverse=True)
    responsive.append(cached_responsive[0])

cache_dir = os.path.dirname(cache_path)
if cache_dir:
    os.makedirs(cache_dir, exist_ok=True)
retention_window = max(negative_ttl, positive_ttl, timeout_seconds) * 4
pruned = {}
for key, value in cache.items():
    if key in updated_cache:
        continue
    if not isinstance(value, dict):
        continue
    if now - float(value.get("checked_at", 0.0) or 0.0) <= retention_window:
        pruned[key] = value
for key, value in updated_cache.items():
    if not isinstance(value, dict):
        continue
    if now - float(value.get("checked_at", 0.0) or 0.0) <= retention_window:
        pruned[key] = value
tmp_path = cache_path + ".tmp"
with open(tmp_path, "w", encoding="utf-8") as handle:
    json.dump(pruned, handle, sort_keys=True)
os.replace(tmp_path, cache_path)

if responsive:
    responsive.sort(key=lambda item: item[1], reverse=True)
    print(responsive[0][0])
    raise SystemExit(0)
raise SystemExit(1)
PY
}

artificer_core_latest_probe_issue() {
  command -v python3 >/dev/null 2>&1 || return 1
  cache_file=$(artificer_core_probe_cache_file)
  [ -f "$cache_file" ] || return 1
  python3 - "$cache_file" "$@" <<'PY'
import json
import os
import sys

cache_path = sys.argv[1]
paths = [path for path in sys.argv[2:] if path and os.access(path, os.X_OK)]
if not paths:
    raise SystemExit(1)

try:
    with open(cache_path, "r", encoding="utf-8") as handle:
        cache = json.load(handle)
        if not isinstance(cache, dict):
            raise SystemExit(1)
except Exception:
    raise SystemExit(1)

seen = set()
unique_paths = []
for path in paths:
    normalized = os.path.realpath(path)
    if normalized in seen:
        continue
    seen.add(normalized)
    unique_paths.append(path)

latest = None
for candidate in unique_paths:
    try:
        stat = os.stat(candidate)
    except OSError:
        continue
    signature = f"{os.path.realpath(candidate)}|{stat.st_size}|{getattr(stat, 'st_mtime_ns', int(stat.st_mtime * 1_000_000_000))}"
    entry = cache.get(signature)
    if not isinstance(entry, dict):
        continue
    status = str(entry.get("status", "") or "")
    if status == "responsive" or not status:
        continue
    checked_at = float(entry.get("checked_at", 0.0) or 0.0)
    detail = str(entry.get("detail", "") or "")
    candidate_record = {
        "path": candidate,
        "status": status,
        "detail": detail,
        "checked_at": checked_at,
        "mtime": float(stat.st_mtime),
    }
    if latest is None or candidate_record["mtime"] > latest["mtime"]:
        latest = candidate_record

if latest is None:
    raise SystemExit(1)

print(json.dumps(latest, separators=(",", ":")))
PY
}

artificer_core_binary_responds() {
  artificer_core_probe_candidate=${1-}
  [ -n "$artificer_core_probe_candidate" ] || return 1
  resolved_candidate=$(resolve_responsive_artificer_core_binary "$artificer_core_probe_candidate" 2>/dev/null || true)
  [ "$resolved_candidate" = "$artificer_core_probe_candidate" ]
}

artificer_core_bin_cached=
artificer_core_bin_resolved=0

current_artificer_core_bin() {
  if [ "${artificer_core_bin_resolved:-0}" != 1 ]; then
    artificer_core_bin_cached=$(resolve_artificer_core_binary 2>/dev/null || true)
    artificer_core_bin_resolved=1
  fi
  printf '%s\n' "$artificer_core_bin_cached"
}

run_artificer_core() {
  default_timeout=$(artificer_core_timeout_seconds "${ARTIFICER_CORE_TIMEOUT_SEC:-15}" 15)
  run_artificer_core_with_timeout "$default_timeout" "$@"
}

artificer_core_timeout_seconds() {
  value=${1-}
  fallback=${2:-15}
  case "$value" in
    ''|*[!0-9]*)
      printf '%s\n' "$fallback"
      return 0
      ;;
  esac
  if [ "$value" -lt 1 ]; then
    printf '%s\n' "$fallback"
    return 0
  fi
  printf '%s\n' "$value"
}

run_artificer_core_with_timeout() {
  timeout_seconds=${1-15}
  shift
  artificer_core_bin=$(current_artificer_core_bin)
  if [ -n "$artificer_core_bin" ] && [ -x "$artificer_core_bin" ]; then
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$timeout_seconds" "$artificer_core_bin" "$@" <<'PY'
import subprocess
import sys

timeout_seconds = float(sys.argv[1])
argv = sys.argv[2:]
try:
    result = subprocess.run(argv, capture_output=True, text=True, timeout=timeout_seconds)
except subprocess.TimeoutExpired:
    sys.stderr.write(f"Compiled Artificer core timed out after {int(timeout_seconds)}s.\n")
    raise SystemExit(124)

sys.stdout.write(result.stdout)
sys.stderr.write(result.stderr)
raise SystemExit(result.returncode)
PY
      return $?
    fi
    "$artificer_core_bin" "$@"
    return $?
  fi
  if [ "${ARTIFICER_CORE_ALLOW_CARGO_FALLBACK:-0}" = "1" ] && [ -f "$project_dir/Cargo.toml" ] && command -v cargo >/dev/null 2>&1; then
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$timeout_seconds" "$project_dir" "$@" <<'PY'
import subprocess
import sys

timeout_seconds = float(sys.argv[1])
project_dir = sys.argv[2]
argv = sys.argv[3:]
cmd = ["cargo", "run", "--quiet", "--", *argv]
try:
    result = subprocess.run(cmd, cwd=project_dir, capture_output=True, text=True, timeout=timeout_seconds)
except subprocess.TimeoutExpired:
    sys.stderr.write(f"Compiled Artificer core timed out after {int(timeout_seconds)}s.\n")
    raise SystemExit(124)

sys.stdout.write(result.stdout)
sys.stderr.write(result.stderr)
raise SystemExit(result.returncode)
PY
      return $?
    fi
    (cd "$project_dir" && sh "$project_dir/scripts/artificer-cargo" run --quiet -- "$@")
    return $?
  fi
  json_error "Compiled Artificer core was not found. Build artificer-core or install a release bundle that includes bin/artificer-core."
  exit 1
}

require_core_root() {
  core_root=$(current_core_root)
  [ -n "$core_root" ] || {
    json_error "Artificer core runtime was not found. Set the core root in Preferences."
    exit 1
  }
}

runtime_client() {
  require_core_root
  sh "$core_root/hosted-web/scripts/artificer-runtime-client" "$@"
}

automations_script() {
  require_core_root
  sh "$core_root/scripts/artificer-automations.sh" "$@"
}

remote_bridge_script() {
  sh "$script_dir/artificer-remote-bridge.sh" "$@"
}

api_script() {
  require_core_root
  printf '%s\n' "$core_root/hosted-web/cgi/artificer-api"
}

url_encode_arg() {
  python3 - "$1" <<'PY'
import sys
import urllib.parse
print(urllib.parse.quote(sys.argv[1] if len(sys.argv) > 1 else "", safe=""))
PY
}

build_form_encoded_args() {
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$@" <<'PY'
import sys
import urllib.parse

args = sys.argv[1:]
if len(args) % 2 != 0:
    raise SystemExit(1)

pairs = []
for index in range(0, len(args), 2):
    key = args[index]
    value = args[index + 1]
    pairs.append(
        urllib.parse.quote(key, safe="") + "=" + urllib.parse.quote(value, safe="")
    )

print("&".join(pairs))
PY
    return 0
  fi

  result=""
  while [ "$#" -gt 0 ]; do
    key=$1
    value=$2
    shift 2
    pair="$(url_encode_arg "$key")=$(url_encode_arg "$value")"
    if [ -n "$result" ]; then
      result="${result}&${pair}"
    else
      result=$pair
    fi
  done
  printf '%s\n' "$result"
}

strip_cgi_headers() {
  awk '
    BEGIN { body = 0 }
    {
      line = $0
      sub(/\r$/, "", line)
      if (body == 1) {
        print line
        next
      }
      if (line == "") {
        body = 1
      }
    }
  '
}

api_get() {
  action_name=$1
  shift
  query=$(build_form_encoded_args action "$action_name" "$@")
  voice_root=$(voice_recognition_root_dir)
  voice_hf_home="$voice_root/huggingface"
  VOICE_RECOGNITION_ROOT_DIR="$voice_root" WIZARDRY_VOICE_RECOGNITION_DIR="$voice_root" WIZARDRY_VOICE_RECOGNITION_HF_HOME="$voice_hf_home" REQUEST_METHOD=GET QUERY_STRING="$query" sh "$(api_script)" 2>&1 | strip_cgi_headers
}

api_get_state() {
  level_value=${1-}
  cached_value=${2-}
  if [ -n "$level_value" ] && [ -n "$cached_value" ]; then
    api_get state level "$level_value" cached "$cached_value"
    return
  fi
  if [ -n "$level_value" ]; then
    api_get state level "$level_value"
    return
  fi
  api_get state
}

emit_projects_state_light_fast() {
  command -v python3 >/dev/null 2>&1 || return 1
  python3 - "$(workspaces_root_dir)" "$(artificer_state_root_dir)/state.revision" <<'PY'
import json
import os
import sys

workspaces_dir = sys.argv[1]
state_revision_file = sys.argv[2]

def read_text(path, default=""):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            value = handle.read().strip()
            return value if value else default
    except OSError:
        return default

def read_int(path, default=0):
    try:
        return int(read_text(path, str(default)))
    except ValueError:
        return default

def legacy_queue_status(status):
    return {
        "succeeded": "done",
        "failed": "error",
        "cancelled": "cancelled",
        "awaiting_approval": "awaiting_approval",
        "awaiting_decision": "awaiting_decision",
        "running": "running",
        "finalizing": "running",
        "queued": "queued",
        "dispatching": "queued",
    }.get(status, status)

def queue_progress_label(status, work_owner="queue"):
    if status in ("queued", "dispatching"):
        return "Goal queued" if work_owner == "goal" else "Queued"
    if status in ("running", "finalizing"):
        return "Pursuing goal" if work_owner == "goal" else "Thinking"
    if status == "awaiting_approval":
        return "Waiting for approval"
    if status == "awaiting_decision":
        return "Waiting for decision"
    if status in ("succeeded", "done"):
        return "Done"
    if status in ("failed", "error", "timeout"):
        return "Error"
    if status == "cancelled":
        return "Cancelled"
    return ""

def run_projection(conv_dir):
    current = os.path.join(conv_dir, "run-ledger", "current.json")
    try:
        with open(current, "r", encoding="utf-8") as handle:
            record = json.load(handle)
    except (OSError, ValueError, TypeError):
        return None
    status = str(record.get("status") or "")
    run_id = str(record.get("run_id") or "")
    queue_item_id = str(record.get("queue_item_id") or "")
    work_owner = str(record.get("work_owner") or "queue")
    if not run_id:
        return None
    pending = 1 if status in ("queued", "dispatching") else 0
    running = 1 if status in ("running", "finalizing") else 0
    done = 1 if status == "succeeded" else 0
    if status not in (
        "queued",
        "dispatching",
        "running",
        "finalizing",
        "succeeded",
        "failed",
        "cancelled",
        "awaiting_approval",
        "awaiting_decision",
    ):
        return None
    return {
        "queue_pending": str(pending),
        "queue_running": str(running),
        "queue_done": str(done),
        "queue_last_status": legacy_queue_status(status),
        "queue_progress_label": queue_progress_label(status, work_owner),
        "pending": str(pending),
        "running": str(running),
        "done": str(done),
        "last_status": status,
        "progress_label": queue_progress_label(status, work_owner),
        "status": status,
        "work_owner": work_owner,
        "queue_first_id": queue_item_id if pending or running else "",
        "first_id": queue_item_id if pending or running else "",
        "active_run_id": run_id if pending or running else "",
        "live_phase_label": str(record.get("live_phase_label") or ""),
        "failure_kind": str(record.get("failure_kind") or ""),
        "present": True,
    }

def queue_state(conv_dir):
    projection = run_projection(conv_dir)
    if projection:
        return {
            "queue_pending": projection["queue_pending"],
            "queue_running": projection["queue_running"],
            "queue_done": projection["queue_done"],
            "queue_last_status": legacy_queue_status(projection["queue_last_status"]),
            "queue_progress_label": projection["queue_progress_label"],
            "queue_first_id": projection["queue_first_id"],
            "work_owner": projection["work_owner"],
            "decision_request": None,
            "approval_request": None,
        }
    queue_dir = os.path.join(conv_dir, "queue")
    pending_dir = os.path.join(queue_dir, "pending")
    last_status = read_text(os.path.join(queue_dir, "last_status"), "")
    running = 1 if (
        os.path.isfile(os.path.join(queue_dir, "running.txt"))
        or os.path.isfile(os.path.join(queue_dir, "running.id"))
    ) else 0
    done = 1 if running == 0 and last_status == "done" else 0
    try:
        pending = len(
            [
                entry for entry in os.listdir(pending_dir)
                if not entry.startswith(".")
            ]
        ) if os.path.isdir(pending_dir) else 0
    except OSError:
        pending = 0
    return {
        "queue_pending": str(pending),
        "queue_running": str(running),
        "queue_done": str(done),
        "queue_last_status": last_status,
        "queue_progress_label": queue_progress_label(last_status),
        "queue_first_id": "",
        "work_owner": "queue",
        "decision_request": None,
        "approval_request": None,
    }

def goal_state(conv_dir):
    goal_dir = os.path.join(conv_dir, "goal")
    text = read_text(os.path.join(goal_dir, "text"), "").strip()
    status = read_text(os.path.join(goal_dir, "status"), "").strip().lower()
    if status not in ("active", "paused", "complete"):
        status = "active" if text else "none"
    return {
        "text": text,
        "status": status,
        "rounds": read_int(os.path.join(goal_dir, "rounds"), 0),
        "updated": read_int(os.path.join(goal_dir, "updated"), 0),
        "completed": read_int(os.path.join(goal_dir, "completed"), 0),
        "pause_reason": read_text(os.path.join(goal_dir, "pause_reason"), "").strip(),
        "active": bool(text and status == "active"),
    }

state_revision = read_text(state_revision_file, "0")
payload = {
    "success": True,
    "state_revision": state_revision,
    "workspaces": [],
    "triage": {"count": "0", "cards": []},
    "multi_agent_catalog": {
        "curated_residents": [],
        "target_types": [],
        "escalation_classes": [],
    },
    "automations": [],
}

try:
    workspace_ids = sorted(
        entry for entry in os.listdir(workspaces_dir)
        if os.path.isdir(os.path.join(workspaces_dir, entry))
    )
except OSError:
    workspace_ids = []

for workspace_id in workspace_ids:
    ws_dir = os.path.join(workspaces_dir, workspace_id)
    workspace_path = read_text(os.path.join(ws_dir, "path"), "")
    draft_path = os.path.join(ws_dir, "draft-first-message.txt")
    workspace = {
        "id": workspace_id,
        "name": read_text(os.path.join(ws_dir, "name"), workspace_id),
        "path": workspace_path,
        "path_exists": "1" if workspace_path and os.path.isdir(workspace_path) else "0",
        "draft_exists": "1" if os.path.isfile(draft_path) and os.path.getsize(draft_path) > 0 else "0",
        "multi_agent_background_residents": "0",
        "multi_agent_residents": [],
        "multi_agent_unratified_amendments": [],
        "multi_agent_toggles": {
            "context_sharing": 1,
            "dilemma_surfacing": 1,
            "amendments": 1,
            "interpretation_log": 1,
            "commitments": 1,
            "attention_policies": 1,
        },
        "conversations": [],
    }
    conv_parent = os.path.join(ws_dir, "conversations")
    try:
        conversation_ids = [
            entry for entry in os.listdir(conv_parent)
            if os.path.isdir(os.path.join(conv_parent, entry))
        ]
    except OSError:
        conversation_ids = []
    conversations = []
    for conversation_id in conversation_ids:
        conv_dir = os.path.join(conv_parent, conversation_id)
        conversation = {
            "id": conversation_id,
            "title": read_text(os.path.join(conv_dir, "title"), conversation_id),
            "model": read_text(os.path.join(conv_dir, "model"), ""),
            "created": str(read_int(os.path.join(conv_dir, "created"), 0)),
            "updated": str(read_int(os.path.join(conv_dir, "updated"), 0)),
            "goal": goal_state(conv_dir),
        }
        conversation.update(queue_state(conv_dir))
        conversations.append(conversation)
    conversations.sort(
        key=lambda item: (
            -int(item.get("updated", "0") or "0"),
            -int(item.get("created", "0") or "0"),
            item.get("id", ""),
        )
    )
    workspace["conversations"] = conversations
    payload["workspaces"].append(workspace)

print(json.dumps(payload, separators=(",", ":")))
PY
}

emit_sessions_fast() {
  workspace_id=$1
  reject_line_breaks "$workspace_id" "workspace id"
  command -v python3 >/dev/null 2>&1 || return 1
  python3 - "$(workspaces_root_dir)" "$workspace_id" <<'PY'
import json
import os
import sys

workspaces_dir = sys.argv[1]
workspace_id = sys.argv[2]
workspace_dir = os.path.join(workspaces_dir, workspace_id)
if not os.path.isdir(workspace_dir):
    raise SystemExit(1)

def read_text(path, default=""):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            value = handle.read().strip()
            return value if value else default
    except OSError:
        return default

def read_int(path, default=0):
    try:
        return int(read_text(path, str(default)))
    except ValueError:
        return default

def legacy_queue_status(status):
    return {
        "succeeded": "done",
        "failed": "error",
        "cancelled": "cancelled",
        "awaiting_approval": "awaiting_approval",
        "awaiting_decision": "awaiting_decision",
        "running": "running",
        "finalizing": "running",
        "queued": "queued",
        "dispatching": "queued",
    }.get(status, status)

def queue_progress_label(status, work_owner="queue"):
    if status in ("queued", "dispatching"):
        return "Goal queued" if work_owner == "goal" else "Queued"
    if status in ("running", "finalizing"):
        return "Pursuing goal" if work_owner == "goal" else "Thinking"
    if status == "awaiting_approval":
        return "Waiting for approval"
    if status == "awaiting_decision":
        return "Waiting for decision"
    if status in ("succeeded", "done"):
        return "Done"
    if status in ("failed", "error", "timeout"):
        return "Error"
    if status == "cancelled":
        return "Cancelled"
    return ""

def run_projection(conv_dir):
    current = os.path.join(conv_dir, "run-ledger", "current.json")
    try:
        with open(current, "r", encoding="utf-8") as handle:
            record = json.load(handle)
    except (OSError, ValueError, TypeError):
        return None
    status = str(record.get("status") or "")
    run_id = str(record.get("run_id") or "")
    queue_item_id = str(record.get("queue_item_id") or "")
    work_owner = str(record.get("work_owner") or "queue")
    if not run_id:
        return None
    pending = 1 if status in ("queued", "dispatching") else 0
    running = 1 if status in ("running", "finalizing") else 0
    done = 1 if status == "succeeded" else 0
    if status not in (
        "queued",
        "dispatching",
        "running",
        "finalizing",
        "succeeded",
        "failed",
        "cancelled",
        "awaiting_approval",
        "awaiting_decision",
    ):
        return None
    return {
        "pending": str(pending),
        "running": str(running),
        "done": str(done),
        "last_status": status,
        "progress_label": queue_progress_label(status, work_owner),
        "queue_pending": str(pending),
        "queue_running": str(running),
        "queue_done": str(done),
        "queue_last_status": legacy_queue_status(status),
        "queue_progress_label": queue_progress_label(status, work_owner),
        "status": status,
        "work_owner": work_owner,
        "first_id": queue_item_id if pending or running else "",
        "queue_first_id": queue_item_id if pending or running else "",
        "active_run_id": run_id if pending or running else "",
        "live_phase_label": str(record.get("live_phase_label") or ""),
        "failure_kind": str(record.get("failure_kind") or ""),
        "present": True,
    }

def queue_state(conv_dir):
    projection = run_projection(conv_dir)
    if projection:
        return {
            "pending": projection["pending"],
            "running": projection["running"],
            "done": projection["done"],
            "last_status": legacy_queue_status(projection["last_status"]),
            "progress_label": projection["progress_label"],
            "first_id": projection["first_id"],
        }
    queue_dir = os.path.join(conv_dir, "queue")
    pending_dir = os.path.join(queue_dir, "pending")
    last_status = read_text(os.path.join(queue_dir, "last_status"), "")
    running = 1 if (
        os.path.isfile(os.path.join(queue_dir, "running.txt"))
        or os.path.isfile(os.path.join(queue_dir, "running.id"))
    ) else 0
    done = 1 if running == 0 and last_status == "done" else 0
    try:
        pending = len(
            [
                entry for entry in os.listdir(pending_dir)
                if not entry.startswith(".")
            ]
        ) if os.path.isdir(pending_dir) else 0
    except OSError:
        pending = 0
    return {
        "pending": str(pending),
        "running": str(running),
        "done": str(done),
        "last_status": last_status,
        "progress_label": queue_progress_label(last_status),
    }

def goal_state(conv_dir):
    goal_dir = os.path.join(conv_dir, "goal")
    text = read_text(os.path.join(goal_dir, "text"), "").strip()
    status = read_text(os.path.join(goal_dir, "status"), "").strip().lower()
    if status not in ("active", "paused", "complete"):
        status = "active" if text else "none"
    return {
        "text": text,
        "status": status,
        "rounds": read_int(os.path.join(goal_dir, "rounds"), 0),
        "updated": read_int(os.path.join(goal_dir, "updated"), 0),
        "completed": read_int(os.path.join(goal_dir, "completed"), 0),
        "pause_reason": read_text(os.path.join(goal_dir, "pause_reason"), "").strip(),
        "active": bool(text and status == "active"),
    }

conv_parent = os.path.join(workspace_dir, "conversations")
try:
    conversation_ids = [
        entry for entry in os.listdir(conv_parent)
        if os.path.isdir(os.path.join(conv_parent, entry))
    ]
except OSError:
    conversation_ids = []

sessions = []
for conversation_id in conversation_ids:
    conv_dir = os.path.join(conv_parent, conversation_id)
    sessions.append({
        "id": conversation_id,
        "workspace_id": workspace_id,
        "title": read_text(os.path.join(conv_dir, "title"), conversation_id),
        "model": read_text(os.path.join(conv_dir, "model"), ""),
        "created": str(read_int(os.path.join(conv_dir, "created"), 0)),
        "updated": str(read_int(os.path.join(conv_dir, "updated"), 0)),
        "queue": queue_state(conv_dir),
        "goal": goal_state(conv_dir),
    })

sessions.sort(
    key=lambda item: (
        -int(item.get("updated", "0") or "0"),
        -int(item.get("created", "0") or "0"),
        item.get("id", ""),
    )
)

print(json.dumps({"success": True, "api_version": "v1", "sessions": sessions}, separators=(",", ":")))
PY
}

emit_session_light_fast() {
  workspace_id=$1
  conversation_id=$2
  reject_line_breaks "$workspace_id" "workspace id"
  reject_line_breaks "$conversation_id" "conversation id"
  command -v python3 >/dev/null 2>&1 || return 1
  python3 - "$(workspaces_root_dir)" "$workspace_id" "$conversation_id" <<'PY'
import json
import os
import sys

workspaces_dir = sys.argv[1]
workspace_id = sys.argv[2]
conversation_id = sys.argv[3]
workspace_dir = os.path.join(workspaces_dir, workspace_id)
conversation_dir = os.path.join(workspace_dir, "conversations", conversation_id)
if not os.path.isdir(conversation_dir):
    raise SystemExit(1)

def read_text(path, default=""):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            value = handle.read()
            return value if value else default
    except OSError:
        return default

def read_trimmed_text(path, default=""):
    return read_text(path, default).strip() or default

def read_int(path, default=0):
    try:
        return int(read_trimmed_text(path, str(default)))
    except ValueError:
        return default

def legacy_queue_status(status):
    return {
        "succeeded": "done",
        "failed": "error",
        "cancelled": "cancelled",
        "awaiting_approval": "awaiting_approval",
        "awaiting_decision": "awaiting_decision",
        "running": "running",
        "finalizing": "running",
        "queued": "queued",
        "dispatching": "queued",
    }.get(status, status)

def queue_progress_label(status, work_owner="queue"):
    if status in ("queued", "dispatching"):
        return "Goal queued" if work_owner == "goal" else "Queued"
    if status in ("running", "finalizing"):
        return "Pursuing goal" if work_owner == "goal" else "Thinking"
    if status == "awaiting_approval":
        return "Waiting for approval"
    if status == "awaiting_decision":
        return "Waiting for decision"
    if status in ("succeeded", "done"):
        return "Done"
    if status in ("failed", "error", "timeout"):
        return "Error"
    if status == "cancelled":
        return "Cancelled"
    return ""

def run_projection(conv_dir):
    current = os.path.join(conv_dir, "run-ledger", "current.json")
    try:
        with open(current, "r", encoding="utf-8") as handle:
            record = json.load(handle)
    except (OSError, ValueError, TypeError):
        return None
    status = str(record.get("status") or "")
    run_id = str(record.get("run_id") or "")
    queue_item_id = str(record.get("queue_item_id") or "")
    work_owner = str(record.get("work_owner") or "queue")
    if not run_id:
        return None
    pending = 1 if status in ("queued", "dispatching") else 0
    running = 1 if status in ("running", "finalizing") else 0
    done = 1 if status == "succeeded" else 0
    if status not in (
        "queued",
        "dispatching",
        "running",
        "finalizing",
        "succeeded",
        "failed",
        "cancelled",
        "awaiting_approval",
        "awaiting_decision",
    ):
        return None
    return {
        "pending": str(pending),
        "running": str(running),
        "done": str(done),
        "last_status": status,
        "progress_label": queue_progress_label(status, work_owner),
        "queue_pending": str(pending),
        "queue_running": str(running),
        "queue_done": str(done),
        "queue_last_status": legacy_queue_status(status),
        "queue_progress_label": queue_progress_label(status, work_owner),
        "status": status,
        "work_owner": work_owner,
        "first_id": queue_item_id if pending or running else "",
        "queue_first_id": queue_item_id if pending or running else "",
        "active_run_id": run_id if pending or running else "",
        "live_phase_label": str(record.get("live_phase_label") or ""),
        "failure_kind": str(record.get("failure_kind") or ""),
        "present": True,
    }

def queue_state(conv_dir):
    projection = run_projection(conv_dir)
    if projection:
        return {
            "pending": projection["pending"],
            "running": projection["running"],
            "done": projection["done"],
            "last_status": legacy_queue_status(projection["last_status"]),
            "progress_label": projection["progress_label"],
            "first_id": projection["first_id"],
        }
    queue_dir = os.path.join(conv_dir, "queue")
    pending_dir = os.path.join(queue_dir, "pending")
    last_status = read_trimmed_text(os.path.join(queue_dir, "last_status"), "")
    running = 1 if (
        os.path.isfile(os.path.join(queue_dir, "running.txt"))
        or os.path.isfile(os.path.join(queue_dir, "running.id"))
    ) else 0
    done = 1 if running == 0 and last_status == "done" else 0
    try:
        pending = len(
            [
                entry for entry in os.listdir(pending_dir)
                if not entry.startswith(".")
            ]
        ) if os.path.isdir(pending_dir) else 0
    except OSError:
        pending = 0
    return {
        "pending": str(pending),
        "running": str(running),
        "done": str(done),
        "last_status": last_status,
        "progress_label": queue_progress_label(last_status),
    }

def goal_state(conv_dir):
    goal_dir = os.path.join(conv_dir, "goal")
    text = read_trimmed_text(os.path.join(goal_dir, "text"), "")
    status = read_trimmed_text(os.path.join(goal_dir, "status"), "").lower()
    if status not in ("active", "paused", "complete"):
        status = "active" if text else "none"
    return {
        "text": text,
        "status": status,
        "rounds": read_int(os.path.join(goal_dir, "rounds"), 0),
        "updated": read_int(os.path.join(goal_dir, "updated"), 0),
        "completed": read_int(os.path.join(goal_dir, "completed"), 0),
        "pause_reason": read_trimmed_text(os.path.join(goal_dir, "pause_reason"), ""),
        "active": bool(text and status == "active"),
    }

messages_dir = os.path.join(conversation_dir, "messages")
try:
    message_files = [
        entry for entry in os.listdir(messages_dir)
        if entry.endswith(".txt") and os.path.isfile(os.path.join(messages_dir, entry))
    ]
except OSError:
    message_files = []
message_files.sort()
messages = []

def assistant_transport_failure_kind(content):
    normalized = " ".join(str(content or "").strip().lower().split())
    if not normalized:
        return ""
    if "timed out while waiting for ollama /api/generate" in normalized:
        return "model_timeout"
    if normalized in ("empty response from model", "controller returned empty output"):
        return "empty_model_response"
    return ""

def humane_assistant_failure_message(failure_kind):
    if failure_kind == "model_timeout":
        return "I couldn't finish a reliable answer before the local model timed out. You can retry from here."
    if failure_kind == "empty_model_response":
        return "I couldn't get a usable answer from the local model. You can retry from here."
    return "I couldn't finish a reliable answer in this run. You can retry from here."

for name in message_files:
    content = read_text(os.path.join(messages_dir, name), "")
    if not content.strip():
        continue
    lower = os.path.splitext(name)[0].lower()
    if "user" in lower:
        role = "user"
    elif "assistant" in lower:
        role = "assistant"
    elif "system" in lower:
        role = "system"
    else:
        role = "assistant"
    message = {"role": role, "content": content}
    if role == "assistant":
        failure_kind = assistant_transport_failure_kind(content)
        if failure_kind:
            message = {
                "role": "assistant",
                "content": humane_assistant_failure_message(failure_kind),
                "surface": "model_transport_error",
                "failure_kind": failure_kind,
                "inspect_content": content,
            }
    messages.append(message)

workspace_name = read_trimmed_text(os.path.join(workspace_dir, "name"), workspace_id)
workspace_path = read_trimmed_text(os.path.join(workspace_dir, "path"), "")

payload = {
    "success": True,
    "api_version": "v1",
    "session": {
        "id": conversation_id,
        "workspace_id": workspace_id,
        "workspace_name": workspace_name,
        "workspace_path": workspace_path,
        "title": read_trimmed_text(os.path.join(conversation_dir, "title"), conversation_id),
        "model": read_trimmed_text(os.path.join(conversation_dir, "model"), ""),
        "created": str(read_int(os.path.join(conversation_dir, "created"), 0)),
        "updated": str(read_int(os.path.join(conversation_dir, "updated"), 0)),
        "draft": read_text(os.path.join(conversation_dir, "draft-message.txt"), ""),
        "queue": queue_state(conversation_dir),
        "run": run_projection(conversation_dir) or {
            "queue_pending": 0,
            "queue_running": 0,
            "queue_done": 0,
            "queue_last_status": "",
            "active_run_id": "",
            "live_phase_label": "",
            "failure_kind": "",
            "present": False,
        },
        "goal": goal_state(conversation_dir),
        "decision_request": None,
        "approval_request": None,
        "trace": {
            "active_stream_session": "",
            "running_event_id": "",
            "running_started_at": None,
            "task_status": None,
            "events": [],
            "tool_hooks": [],
        },
        "messages": messages,
    },
}

print(json.dumps(payload, separators=(",", ":")))
PY
}

api_post() {
  action_name=$1
  shift
  body=$(build_form_encoded_args action "$action_name" "$@")
  content_length=$(printf '%s' "$body" | wc -c | tr -d ' ')
  voice_root=$(voice_recognition_root_dir)
  voice_hf_home="$voice_root/huggingface"
  printf '%s' "$body" | VOICE_RECOGNITION_ROOT_DIR="$voice_root" WIZARDRY_VOICE_RECOGNITION_DIR="$voice_root" WIZARDRY_VOICE_RECOGNITION_HF_HOME="$voice_hf_home" REQUEST_METHOD=POST CONTENT_TYPE='application/x-www-form-urlencoded' CONTENT_LENGTH="$content_length" sh "$(api_script)" 2>&1 | strip_cgi_headers
}

upload_attachment_file() {
  workspace_id=$1
  conversation_id=$2
  file_path=$3
  mime_value=${4-}
  reject_line_breaks "$workspace_id" "workspace id"
  reject_line_breaks "$conversation_id" "conversation id"
  reject_line_breaks "$file_path" "attachment path"
  reject_line_breaks "$mime_value" "attachment MIME type"
  [ -f "$file_path" ] || {
    json_error "Attachment file not found."
    exit 1
  }
  if [ -z "$mime_value" ]; then
    mime_value=$(file -b --mime-type "$file_path" 2>/dev/null || printf 'application/octet-stream')
  fi
  python3 - "$(api_script)" "$workspace_id" "$conversation_id" "$file_path" "$mime_value" <<'PY'
import base64
import json
import mimetypes
import os
import subprocess
import sys
import urllib.parse

api_script, workspace_id, conversation_id, file_path, mime_value = sys.argv[1:6]
try:
    size = os.path.getsize(file_path)
except OSError as exc:
    print(json.dumps({"success": False, "error": str(exc)}))
    raise SystemExit(1)
if size > 15 * 1024 * 1024:
    print(json.dumps({"success": False, "error": "attachment exceeds 15 MB limit"}))
    raise SystemExit(0)
name = os.path.basename(file_path)
if not mime_value or mime_value == "application/octet-stream":
    guessed, _ = mimetypes.guess_type(file_path)
    if guessed:
        mime_value = guessed
with open(file_path, "rb") as handle:
    encoded = base64.b64encode(handle.read()).decode("ascii")
body = urllib.parse.urlencode({
    "action": "upload_attachment",
    "workspace_id": workspace_id,
    "conversation_id": conversation_id,
    "name": name,
    "mime": mime_value,
    "data": encoded,
})
env = os.environ.copy()
env.update({
    "REQUEST_METHOD": "POST",
    "CONTENT_TYPE": "application/x-www-form-urlencoded",
    "CONTENT_LENGTH": str(len(body.encode("utf-8"))),
})
proc = subprocess.run([api_script], input=body, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, check=False)
payload = proc.stdout.replace("\r\n", "\n")
if "\n\n" in payload:
    payload = payload.split("\n\n", 1)[1]
print(payload.strip())
PY
}

daemon_fast_status_json() {
  require_core_root
  state_root=${ARTIFICER_STATE_ROOT:-${XDG_STATE_HOME:-$home/.local/state}/artificer}
  label="com.artificer.automations"
  method="none"
  enabled=false
  active=false
  paused=false
  detail=""
  os=$(uname -s 2>/dev/null || printf unknown)
  case "$os" in
    Darwin)
      method="launchd"
      detail="$home/Library/LaunchAgents/$label.plist"
      [ -f "$detail" ] && enabled=true
      if launchctl list 2>/dev/null | grep -F "$label" >/dev/null 2>&1; then
        active=true
      fi
      ;;
    Linux)
      if command -v systemctl >/dev/null 2>&1 && systemctl --user list-unit-files >/dev/null 2>&1; then
        method="systemd"
        detail="artificer-automations.timer"
        if systemctl --user is-enabled artificer-automations.timer >/dev/null 2>&1; then
          enabled=true
        fi
        if systemctl --user is-active artificer-automations.timer >/dev/null 2>&1; then
          active=true
        fi
      elif command -v crontab >/dev/null 2>&1; then
        method="cron"
        detail="crontab"
        if crontab -l 2>/dev/null | grep -F "ARTIFICER_AUTOMATIONS" >/dev/null 2>&1; then
          enabled=true
          active=true
        fi
      fi
      ;;
  esac
  [ -f "$state_root/automation-daemon.paused" ] && paused=true
  status="disabled"
  if [ "$enabled" = true ]; then
    status="idle"
    [ "$paused" = true ] && status="paused"
  fi
  printf '{"success":true,"supported":%s,"enabled":%s,"active":%s,"paused":%s,"method":%s,"status":%s,"label":%s,"detail":%s,"log_path":%s,"state_root":%s,"worker_busy":false,"worker_pid":"","worker_stale_lock":false,"last_tick_at":"0","last_tick_message":"","last_error":"","checked":"0","triggered":"0","errors":"0","attempted":"0","processed":"0","failures":"0","task_pending":"0","task_running":"0","task_total":"0","recent_tasks":[]}\n' \
    "$([ "$method" = none ] && printf false || printf true)" \
    "$enabled" \
    "$active" \
    "$paused" \
    "$(json_escape "$method")" \
    "$(json_escape "$status")" \
    "$(json_escape "$label")" \
    "$(json_escape "$detail")" \
    "$(json_escape "$state_root/automation-daemon.log")" \
    "$(json_escape "$state_root")"
}

open_url() {
  url=$1
  if command -v open >/dev/null 2>&1; then
    open "$url" >/dev/null 2>&1 || true
    return 0
  fi
  if command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$url" >/dev/null 2>&1 &
    return 0
  fi
  return 1
}

case "$action" in
  doctor)
    core_root=$(current_core_root)
    artificer_core_bin=$(current_artificer_core_bin)
    compiled_core_issue_json='{}'
    candidate_paths=$(artificer_core_candidate_paths 2>/dev/null || true)
    if [ -n "$candidate_paths" ]; then
      compiled_core_issue_json=$(artificer_core_latest_probe_issue $candidate_paths 2>/dev/null || printf '{}')
    fi
    core_json=$(json_escape "$core_root")
    compiled_core_json=$(json_escape "$artificer_core_bin")
    project_json=$(json_escape "$project_dir")
    prefs_json=$(json_escape "$(prefs_file)")
    jq_status=false
    python_status=false
    ollama_status=false
    command -v jq >/dev/null 2>&1 && jq_status=true
    command -v python3 >/dev/null 2>&1 && python_status=true
    command -v ollama >/dev/null 2>&1 && ollama_status=true
    core_ready=false
    [ -n "$core_root" ] && core_ready=true
    compiled_core_ready=false
    if [ -n "$artificer_core_bin" ] && artificer_core_binary_responds "$artificer_core_bin"; then
      compiled_core_ready=true
    fi
    printf '{"success":true,"project_dir":%s,"core_root":%s,"compiled_core_bin":%s,"compiled_core_issue":%s,"prefs_file":%s,"core_ready":%s,"compiled_core_ready":%s,"jq_ready":%s,"python3_ready":%s,"ollama_cli_ready":%s}\n' \
      "$project_json" "$core_json" "$compiled_core_json" "$compiled_core_issue_json" "$prefs_json" "$core_ready" "$compiled_core_ready" "$jq_status" "$python_status" "$ollama_status"
    ;;
  state-root)
    artificer_state_root_dir
    ;;
  core-status)
    run_artificer_core status
    ;;
  core-capabilities)
    run_artificer_core capabilities
    ;;
  core-run-context-path)
    workspace_id=${1-}
    conversation_id=${2-}
    queue_item_id=${3-}
    run_artificer_core run-context path --workspace-id "$workspace_id" --conversation-id "$conversation_id" --queue-item-id "$queue_item_id"
    ;;
  core-run-context-write)
    workspace_id=${1-}
    conversation_id=${2-}
    queue_item_id=${3-}
    prompt=${4-}
    run_artificer_core run-context write --workspace-id "$workspace_id" --conversation-id "$conversation_id" --queue-item-id "$queue_item_id" --prompt "$prompt"
    ;;
  experimental-state)
    run_artificer_core experimental state
    ;;
  experimental-set)
    feature=${1-}
    enabled_value=${2-0}
    run_artificer_core experimental set --feature "$feature" --enabled "$enabled_value"
    ;;
  desktop-pilot-state)
    run_artificer_core desktop-pilot state
    ;;
  desktop-pilot-observe)
    run_artificer_core desktop-pilot observe
    ;;
  desktop-pilot-plan)
    goal=${1-}
    expected=${2-}
    falsifier=${3-}
    run_artificer_core desktop-pilot plan --goal "$goal" --expected "$expected" --falsifier "$falsifier"
    ;;
  desktop-pilot-act)
    action_value=${1-}
    shift || true
    run_artificer_core desktop-pilot act --action "$action_value" "$@"
    ;;
  desktop-pilot-verify)
    outcome=${1-}
    prediction_id=${2-}
    evidence=${3-}
    run_artificer_core desktop-pilot verify --outcome "$outcome" --prediction-id "$prediction_id" --evidence "$evidence"
    ;;
  desktop-pilot-audit)
    run_artificer_core desktop-pilot audit
    ;;
  verification-state)
    run_artificer_core verification state
    ;;
  verification-predict)
    scope=${1:-run}
    claim=${2-}
    expected=${3-}
    falsifier=${4-}
    run_artificer_core verification predict --scope "$scope" --claim "$claim" --expected "$expected" --falsifier "$falsifier"
    ;;
  verification-record)
    outcome=${1-}
    prediction_id=${2-}
    evidence=${3-}
    run_artificer_core verification record --outcome "$outcome" --prediction-id "$prediction_id" --evidence "$evidence"
    ;;
  verification-audit)
    run_artificer_core verification audit
    ;;
  cognitive-workspace-state)
    run_artificer_core cognitive-workspace state
    ;;
  cognitive-workspace-publish)
    entry_kind=${1-}
    summary=${2-}
    evidence=${3-}
    workspace_id=${4-}
    conversation_id=${5-}
    run_artificer_core cognitive-workspace publish --kind "$entry_kind" --summary "$summary" --evidence "$evidence" --workspace-id "$workspace_id" --conversation-id "$conversation_id"
    ;;
  cognitive-workspace-list)
    run_artificer_core cognitive-workspace list
    ;;
  cognitive-workspace-audit)
    run_artificer_core cognitive-workspace audit
    ;;
  reasoning-policy-state)
    run_artificer_core reasoning-policy state
    ;;
  reasoning-policy-resolve)
    policy=${1-}
    if [ -n "$policy" ]; then
      run_artificer_core reasoning-policy resolve --policy "$policy"
    else
      run_artificer_core reasoning-policy resolve
    fi
    ;;
  reasoning-policy-set-default)
    policy=${1-}
    run_artificer_core reasoning-policy set-default --policy "$policy"
    ;;
  memory-evolution-state)
    run_artificer_core memory-evolution state
    ;;
  memory-evolution-propose)
    source=${1:-run}
    summary=${2-}
    confidence=${3:-0.50}
    run_artificer_core memory-evolution propose --source "$source" --summary "$summary" --confidence "$confidence"
    ;;
  memory-evolution-list)
    run_artificer_core memory-evolution list
    ;;
  memory-evolution-audit)
    run_artificer_core memory-evolution audit
    ;;
  knowledge-ingest-state)
    run_artificer_core knowledge-ingest state
    ;;
  knowledge-ingest)
    source=${1-}
    title=${2-}
    content=${3-}
    run_artificer_core knowledge-ingest ingest --source "$source" --title "$title" --content "$content"
    ;;
  knowledge-ingest-list)
    run_artificer_core knowledge-ingest list
    ;;
  knowledge-ingest-audit)
    run_artificer_core knowledge-ingest audit
    ;;
  formal-check-state)
    run_artificer_core formal-check state
    ;;
  formal-check)
    scope=${1:-run}
    invariant=${2-}
    subject=${3-}
    claim=${4-}
    expected=${5-}
    run_artificer_core formal-check check --scope "$scope" --invariant "$invariant" --subject "$subject" --claim "$claim" --expected "$expected"
    ;;
  formal-check-list)
    run_artificer_core formal-check list
    ;;
  formal-check-audit)
    run_artificer_core formal-check audit
    ;;
  run-interpretability-state)
    run_artificer_core run-interpretability state
    ;;
  run-interpretability-report)
    run_id=${1-}
    outcome=${2-}
    failure_mode=${3:-unknown}
    evidence=${4-}
    run_artificer_core run-interpretability report --run-id "$run_id" --outcome "$outcome" --failure-mode "$failure_mode" --evidence "$evidence"
    ;;
  run-interpretability-list)
    run_artificer_core run-interpretability list
    ;;
  run-interpretability-audit)
    run_artificer_core run-interpretability audit
    ;;
  harness-evolution-state)
    run_artificer_core harness-evolution state
    ;;
  harness-evolution-propose)
    candidate=${1-}
    rationale=${2-}
    metric=${3:-unscored}
    run_artificer_core harness-evolution propose --candidate "$candidate" --rationale "$rationale" --metric "$metric"
    ;;
  harness-evolution-promote)
    id=${1-}
    state=${2-}
    evidence=${3-}
    run_artificer_core harness-evolution promote --id "$id" --state "$state" --evidence "$evidence"
    ;;
  harness-evolution-list)
    run_artificer_core harness-evolution list
    ;;
  harness-evolution-audit)
    run_artificer_core harness-evolution audit
    ;;
  model-faculty-state)
    run_artificer_core model-faculty state
    ;;
  model-faculty-register)
    faculty=${1-}
    provider=${2-}
    purpose=${3-}
    risk=${4:-experimental}
    run_artificer_core model-faculty register --faculty "$faculty" --provider "$provider" --purpose "$purpose" --risk "$risk"
    ;;
  model-faculty-list)
    run_artificer_core model-faculty list
    ;;
  model-faculty-audit)
    run_artificer_core model-faculty audit
    ;;
  artifact-regenerator-state)
    run_artificer_core artifact-regenerator state
    ;;
  artifact-regenerator-propose)
    artifact=${1-}
    intent=${2-}
    faculty=${3-}
    provider=${4-}
    run_artificer_core artifact-regenerator propose --artifact "$artifact" --intent "$intent" --faculty "$faculty" --provider "$provider"
    ;;
  artifact-regenerator-list)
    run_artificer_core artifact-regenerator list
    ;;
  artifact-regenerator-audit)
    run_artificer_core artifact-regenerator audit
    ;;
  desktop-snapshot)
    run_artificer_core desktop-snapshot
    ;;
  memory-state)
    run_artificer_core memory state
    ;;
  memory-search)
    query=${1-}
    run_artificer_core memory search --query "$query"
    ;;
  memory-propose)
    text=${1-}
    scope=${2:-workspace}
    source=${3:-operator}
    run_artificer_core memory propose --text "$text" --scope "$scope" --source "$source"
    ;;
  memory-commit)
    text=${1-}
    scope=${2:-workspace}
    source=${3:-operator}
    run_artificer_core memory commit --text "$text" --scope "$scope" --source "$source"
    ;;
  memory-forget)
    memory_id=${1-}
    run_artificer_core memory forget --id "$memory_id"
    ;;
  memory-list)
    run_artificer_core memory list
    ;;
  memory-review)
    run_artificer_core memory review
    ;;
  memory-audit)
    run_artificer_core memory audit
    ;;
  image-generation-status)
    run_artificer_core image status
    ;;
  image-provider-set)
    provider_command=${1-}
    run_artificer_core image configure --command "$provider_command"
    ;;
  image-provider-clear)
    run_artificer_core image clear-config
    ;;
  image-generate)
    prompt=${1-}
    size=${2:-1024x1024}
    image_timeout=$(artificer_core_timeout_seconds "${ARTIFICER_CORE_IMAGE_TIMEOUT_SEC:-180}" 180)
    run_artificer_core_with_timeout "$image_timeout" image generate --prompt "$prompt" --size "$size"
    ;;
  image-list)
    run_artificer_core image list
    ;;
  image-inspect)
    image_id=${1-}
    run_artificer_core image inspect --id "$image_id"
    ;;
  vision-status)
    run_artificer_core vision status
    ;;
  vision-provider-set)
    provider=${1-}
    command_value=${2-}
    run_artificer_core vision configure --provider "$provider" --command "$command_value"
    ;;
  vision-provider-clear)
    run_artificer_core vision clear-config
    ;;
  vision-recommendations)
    run_artificer_core vision recommendations
    ;;
  desktop-control-status)
    run_artificer_core desktop-control status
    ;;
  desktop-control-provider-set)
    provider_command=${1-}
    run_artificer_core desktop-control configure --command "$provider_command"
    ;;
  desktop-control-provider-clear)
    run_artificer_core desktop-control clear-config
    ;;
  desktop-control-install)
    provider=${1:-agent-desktop}
    sh "$script_dir/install-desktop-control-provider.sh" "$provider"
    ;;
  desktop-control-observe)
    app_name=${1-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control observe --app "$app_name"
    else
      run_artificer_core desktop-control observe
    fi
    ;;
  desktop-control-snapshot)
    run_artificer_core desktop-control snapshot
    ;;
  desktop-control-front-window-controls)
    app_name=${1-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control front-window-controls --app "$app_name"
    else
      run_artificer_core desktop-control front-window-controls
    fi
    ;;
  desktop-control-focused-element)
    app_name=${1-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control focused-element --app "$app_name"
    else
      run_artificer_core desktop-control focused-element
    fi
    ;;
  desktop-control-open-url)
    url=${1-}
    run_artificer_core desktop-control open-url --url "$url"
    ;;
  desktop-control-open-app)
    app_name=${1-}
    run_artificer_core desktop-control open-app --name "$app_name"
    ;;
  desktop-control-reveal-path)
    path_value=${1-}
    run_artificer_core desktop-control reveal-path --path "$path_value"
    ;;
  desktop-control-type-text)
    text_value=${1-}
    run_artificer_core desktop-control type-text --text "$text_value"
    ;;
  desktop-control-set-focused-value)
    text_value=${1-}
    app_name=${2-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control set-focused-value --text "$text_value" --app "$app_name"
    else
      run_artificer_core desktop-control set-focused-value --text "$text_value"
    fi
    ;;
  desktop-control-click)
    x_value=${1-}
    y_value=${2-}
    run_artificer_core desktop-control click --x "$x_value" --y "$y_value"
    ;;
  desktop-control-click-label)
    label_value=${1-}
    app_name=${2-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control click-label --label "$label_value" --app "$app_name"
    else
      run_artificer_core desktop-control click-label --label "$label_value"
    fi
    ;;
  desktop-control-scroll)
    amount_value=${1-}
    run_artificer_core desktop-control scroll --amount "$amount_value"
    ;;
  desktop-control-keystroke)
    key_value=${1-}
    run_artificer_core desktop-control keystroke --key "$key_value"
    ;;
  macos-control-status)
    run_artificer_core desktop-control status
    ;;
  macos-control-snapshot)
    run_artificer_core desktop-control snapshot
    ;;
  macos-control-front-window-controls)
    app_name=${1-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control front-window-controls --app "$app_name"
    else
      run_artificer_core desktop-control front-window-controls
    fi
    ;;
  macos-control-focused-element)
    app_name=${1-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control focused-element --app "$app_name"
    else
      run_artificer_core desktop-control focused-element
    fi
    ;;
  macos-control-open-url)
    url=${1-}
    run_artificer_core desktop-control open-url --url "$url"
    ;;
  macos-control-open-app)
    app_name=${1-}
    run_artificer_core desktop-control open-app --name "$app_name"
    ;;
  macos-control-reveal-path)
    path_value=${1-}
    run_artificer_core desktop-control reveal-path --path "$path_value"
    ;;
  macos-control-type-text)
    text_value=${1-}
    run_artificer_core desktop-control type-text --text "$text_value"
    ;;
  macos-control-set-focused-value)
    text_value=${1-}
    app_name=${2-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control set-focused-value --text "$text_value" --app "$app_name"
    else
      run_artificer_core desktop-control set-focused-value --text "$text_value"
    fi
    ;;
  macos-control-click)
    x_value=${1-}
    y_value=${2-}
    run_artificer_core desktop-control click --x "$x_value" --y "$y_value"
    ;;
  macos-control-click-label)
    label_value=${1-}
    app_name=${2-}
    if [ -n "$app_name" ]; then
      run_artificer_core desktop-control click-label --label "$label_value" --app "$app_name"
    else
      run_artificer_core desktop-control click-label --label "$label_value"
    fi
    ;;
  macos-control-scroll)
    amount_value=${1-}
    run_artificer_core desktop-control scroll --amount "$amount_value"
    ;;
  macos-control-keystroke)
    key_value=${1-}
    run_artificer_core desktop-control keystroke --key "$key_value"
    ;;
  background-agents-state)
    run_artificer_core background-agents state
    ;;
  background-agents-list)
    run_artificer_core background-agents list
    ;;
  background-agent-upsert)
    resident_id=${1-}
    mandate=${2:-Resident background agent}
    enabled=${3:-true}
    run_artificer_core background-agents upsert --id "$resident_id" --mandate "$mandate" --enabled "$enabled"
    ;;
  background-agents-tick)
    run_artificer_core background-agents tick
    ;;
  background-agents-audit)
    run_artificer_core background-agents audit
    ;;
  prefs-get)
    value=""
    if value=$(read_pref core_root 2>/dev/null); then :; fi
    resolved_core_root=$(current_core_root)
    printf '{"success":true,"core_root":%s,"resolved_core_root":%s,"prefs_file":%s}\n' \
      "$(json_escape "$value")" "$(json_escape "$resolved_core_root")" "$(json_escape "$(prefs_file)")"
    ;;
  prefs-set-core-root)
    value=${1-}
    reject_line_breaks "$value" "core root"
    [ -n "$value" ] || {
      printf '%s\n' "artificer-native-backend: core root is required" >&2
      exit 2
    }
    [ -d "$value" ] || {
      printf '%s\n' "artificer-native-backend: core root directory not found" >&2
      exit 1
    }
    abs_value=$(cd "$value" && pwd -P)
    [ -x "$abs_value/hosted-web/scripts/artificer-runtime-client" ] || {
      printf '%s\n' "artificer-native-backend: missing hosted-web/scripts/artificer-runtime-client" >&2
      exit 1
    }
    write_pref core_root "$abs_value"
    printf '{"success":true,"core_root":%s}\n' "$(json_escape "$abs_value")"
    ;;
  desktop-prefs-get)
    desktop_prefs_json
    ;;
  desktop-prefs-set)
    key=${1-}
    enabled_value=${2-0}
    write_desktop_pref "$key" "$enabled_value"
    if [ "$key" = "remote_bridge" ]; then
      normalized_enabled=$(bool_pref_value "$enabled_value")
      if [ "$normalized_enabled" = 1 ]; then
        remote_bridge_script enable >/dev/null
      else
        remote_bridge_script disable >/dev/null
      fi
    elif [ "$key" = "remote_tor" ]; then
      normalized_enabled=$(bool_pref_value "$enabled_value")
      remote_bridge_script set tor_enabled "$normalized_enabled" >/dev/null
      if [ "$(read_desktop_pref remote_bridge 2>/dev/null || printf 0)" = 1 ]; then
        remote_bridge_script restart >/dev/null
      fi
    elif [ "$key" = "remote_lan" ]; then
      normalized_enabled=$(bool_pref_value "$enabled_value")
      if [ "$normalized_enabled" = 1 ]; then
        remote_bridge_script set bind_host 0.0.0.0 >/dev/null
      else
        remote_bridge_script set bind_host 127.0.0.1 >/dev/null
      fi
      if [ "$(read_desktop_pref remote_bridge 2>/dev/null || printf 0)" = 1 ]; then
        remote_bridge_script restart >/dev/null
      fi
    elif [ "$key" = "remote_allow_execute" ]; then
      normalized_enabled=$(bool_pref_value "$enabled_value")
      remote_bridge_script set allow_execute "$normalized_enabled" >/dev/null
      if [ "$(read_desktop_pref remote_bridge 2>/dev/null || printf 0)" = 1 ]; then
        remote_bridge_script restart >/dev/null
      fi
    elif [ "$key" = "remote_allow_self_actuation" ]; then
      normalized_enabled=$(bool_pref_value "$enabled_value")
      remote_bridge_script set allow_self_actuation "$normalized_enabled" >/dev/null
      if [ "$(read_desktop_pref remote_bridge 2>/dev/null || printf 0)" = 1 ]; then
        remote_bridge_script restart >/dev/null
      fi
    fi
    desktop_prefs_json
    ;;
  desktop-value-set)
    key=${1-}
    value=${2-}
    write_desktop_value "$key" "$value"
    desktop_prefs_json
    ;;
  desktop-selection-set)
    workspace_id=${1-}
    conversation_id=${2-}
    reject_line_breaks "$workspace_id" "workspace id"
    reject_line_breaks "$conversation_id" "conversation id"
    normalized_selection=$(normalize_desktop_selection "$workspace_id" "$conversation_id")
    workspace_id=$(printf '%s\n' "$normalized_selection" | sed -n '1p')
    conversation_id=$(printf '%s\n' "$normalized_selection" | sed -n '2p')
    write_desktop_value selected_workspace_id "$workspace_id"
    write_desktop_value selected_conversation_id "$conversation_id"
    printf '{"success":true}\n'
    ;;
  remote-status)
    remote_bridge_script status
    ;;
  remote-enable)
    write_desktop_pref remote_bridge 1
    remote_bridge_script enable
    ;;
  remote-disable)
    write_desktop_pref remote_bridge 0
    remote_bridge_script disable
    ;;
  remote-restart)
    remote_bridge_script restart
    ;;
  remote-install-tor)
    remote_bridge_script install-tor
    ;;
  remote-set)
    key=${1-}
    value=${2-}
    remote_bridge_script set "$key" "$value"
    ;;
  health)
    runtime_client health
    ;;
  projects)
    runtime_client project list
    ;;
  projects-state)
    api_get_state
    ;;
  projects-state-light)
    if emit_projects_state_light_fast; then
      exit 0
    fi
    api_get_state light 1
    ;;
  projects-state-light-uncached)
    if emit_projects_state_light_fast; then
      exit 0
    fi
    api_get_state light 0
    ;;
  project-add)
    path_value=${1-}
    name_value=${2-}
    command_exec_mode=${3:-ask-some}
    reject_line_breaks "$path_value" "workspace path"
    reject_line_breaks "$name_value" "workspace name"
    runtime_client project add --path "$path_value" --name "$name_value" --command-exec-mode "$command_exec_mode"
    ;;
  project-rename)
    workspace_id=${1-}
    name_value=${2-}
    reject_line_breaks "$workspace_id" "workspace id"
    reject_line_breaks "$name_value" "workspace name"
    runtime_client project rename --workspace-id "$workspace_id" --name "$name_value"
    ;;
  project-delete)
    workspace_id=${1-}
    reject_line_breaks "$workspace_id" "workspace id"
    runtime_client project delete --workspace-id "$workspace_id"
    ;;
  sessions)
    workspace_id=${1-}
    if ! emit_sessions_fast "$workspace_id"; then
      runtime_client session list --workspace-id "$workspace_id"
    fi
    ;;
  session)
    workspace_id=${1-}
    conversation_id=${2-}
    runtime_client session get --workspace-id "$workspace_id" --conversation-id "$conversation_id"
    ;;
  session-light)
    workspace_id=${1-}
    conversation_id=${2-}
    if ! emit_session_light_fast "$workspace_id" "$conversation_id"; then
      runtime_client session get --workspace-id "$workspace_id" --conversation-id "$conversation_id" --include-events 0
    fi
    ;;
  session-create)
    workspace_id=${1-}
    title=${2:-New session}
    model=${3-}
    reject_line_breaks "$title" "session title"
    runtime_client session create --workspace-id "$workspace_id" --title "$title" --model "$model"
    ;;
  session-archive)
    workspace_id=${1-}
    conversation_id=${2-}
    runtime_client session archive --workspace-id "$workspace_id" --conversation-id "$conversation_id"
    ;;
  session-set-model)
    workspace_id=${1-}
    conversation_id=${2-}
    model_name=${3-}
    reject_line_breaks "$workspace_id" "workspace id"
    reject_line_breaks "$conversation_id" "conversation id"
    reject_line_breaks "$model_name" "model"
    api_post set_model workspace_id "$workspace_id" conversation_id "$conversation_id" model "$model_name"
    ;;
  session-message)
    workspace_id=${1-}
    conversation_id=${2-}
    prompt=${3-}
    run_mode=${4:-auto}
    compute_budget=${5:-auto}
    command_exec_mode=${6:-ask-some}
    permission_mode=${7:-default}
    programmer_review=${8:-1}
    programmer_review_rounds=${9:-2}
    reflexive_knowledge=${10:-0}
    self_actuation=${11:-0}
    attachments=${12:-}
    reasoning_effort=$(normalize_native_reasoning_effort "${13:-auto}")
    assistant_mode_id=${14:-}
    if [ "$reasoning_effort" = "auto" ]; then
      reasoning_effort=$(auto_native_reasoning_effort_for_query "$prompt" "$run_mode" "$compute_budget" "$attachments")
    fi
    message_json=$(runtime_client session message \
      --workspace-id "$workspace_id" \
      --conversation-id "$conversation_id" \
      --prompt "$prompt" \
      --attachments "$attachments" \
      --run-mode "$run_mode" \
      --assistant-mode-id "$assistant_mode_id" \
      --compute-budget "$compute_budget" \
      --reasoning-effort "$reasoning_effort" \
      --command-exec-mode "$command_exec_mode" \
      --permission-mode "$permission_mode" \
      --programmer-review "$programmer_review" \
      --programmer-review-rounds "$programmer_review_rounds" \
      --reflexive-knowledge "$reflexive_knowledge" \
      --self-actuation "$self_actuation")
    if [ "$(json_is_object "$message_json")" != "1" ]; then
      printf '%s\n' "$message_json"
      exit 0
    fi
    queue_item_id=$(json_get_field "$message_json" "item_id")
    if [ -n "$queue_item_id" ]; then
      run_artificer_core run-context write --workspace-id "$workspace_id" --conversation-id "$conversation_id" --queue-item-id "$queue_item_id" --prompt "$prompt" >/dev/null 2>&1 || true
    fi
    if [ "$(json_has_field "$message_json" "session")" = "1" ]; then
      printf '%s\n' "$message_json"
    else
      session_json=$(runtime_client session get --workspace-id "$workspace_id" --conversation-id "$conversation_id" --include-events 1)
      if [ "$(json_has_field "$session_json" "session")" = "1" ]; then
        printf '{"success":true,"api_version":"v1","item_id":%s,"session":%s}\n' \
          "$(json_escape "$queue_item_id")" \
          "$(json_get_json_field "$session_json" "session")"
      else
        printf '%s\n' "$message_json"
      fi
    fi
    ;;
  draft-get)
    workspace_id=${1-}
    reject_line_breaks "$workspace_id" "workspace id"
    api_get get_draft workspace_id "$workspace_id"
    ;;
  draft-save)
    workspace_id=${1-}
    draft_text=${2-}
    reject_line_breaks "$workspace_id" "workspace id"
    api_post save_draft workspace_id "$workspace_id" draft "$draft_text"
    ;;
  conversation-draft-save)
    workspace_id=${1-}
    conversation_id=${2-}
    draft_text=${3-}
    reject_line_breaks "$workspace_id" "workspace id"
    reject_line_breaks "$conversation_id" "conversation id"
    api_post save_conversation_draft workspace_id "$workspace_id" conversation_id "$conversation_id" draft "$draft_text"
    ;;
  attachment-upload)
    workspace_id=${1-}
    conversation_id=${2-}
    file_path=${3-}
    mime_value=${4-}
    upload_attachment_file "$workspace_id" "$conversation_id" "$file_path" "$mime_value"
    ;;
  session-run-next)
    workspace_id=${1-}
    conversation_id=${2-}
    runtime_client session run-next --workspace-id "$workspace_id" --conversation-id "$conversation_id"
    ;;
  session-events)
    workspace_id=${1-}
    conversation_id=${2-}
    stream_session=${3-}
    offset=${4:-0}
    runtime_client session events --workspace-id "$workspace_id" --conversation-id "$conversation_id" --stream-session "$stream_session" --offset "$offset"
    ;;
  git-status)
    workspace_id=${1-}
    api_get git_status workspace_id "$workspace_id"
    ;;
  git-diff)
    workspace_id=${1-}
    api_get git_diff workspace_id "$workspace_id"
    ;;
  git-branches)
    workspace_id=${1-}
    api_get git_branches workspace_id "$workspace_id"
    ;;
  git-checkout-branch)
    workspace_id=${1-}
    branch_name=${2-}
    create_branch=${3:-0}
    reject_line_breaks "$branch_name" "branch"
    api_post git_checkout_branch workspace_id "$workspace_id" branch "$branch_name" create "$create_branch"
    ;;
  git-commit)
    workspace_id=${1-}
    include_unstaged=${2:-1}
    message=${3-}
    push_after=${4:-0}
    api_post git_commit workspace_id "$workspace_id" include_unstaged "$include_unstaged" message "$message" push "$push_after"
    ;;
  git-push)
    workspace_id=${1-}
    api_post git_push workspace_id "$workspace_id"
    ;;
  open-project-target)
    workspace_id=${1-}
    target=${2:-finder}
    reject_line_breaks "$target" "open target"
    api_post open_in workspace_id "$workspace_id" target "$target"
    ;;
  queue-list)
    workspace_id=${1-}
    conversation_id=${2-}
    limit_value=${3:-20}
    api_get queue_list workspace_id "$workspace_id" conversation_id "$conversation_id" limit "$limit_value"
    ;;
  queue-update)
    workspace_id=${1-}
    conversation_id=${2-}
    item_id=${3-}
    prompt_text=${4-}
    api_post queue_update workspace_id "$workspace_id" conversation_id "$conversation_id" item_id "$item_id" prompt "$prompt_text"
    ;;
  queue-reorder)
    workspace_id=${1-}
    conversation_id=${2-}
    item_ids=${3-}
    reject_line_breaks "$item_ids" "queue item ids"
    api_post queue_reorder workspace_id "$workspace_id" conversation_id "$conversation_id" item_ids "$item_ids"
    ;;
  queue-steer)
    workspace_id=${1-}
    conversation_id=${2-}
    item_id=${3-}
    api_post queue_steer workspace_id "$workspace_id" conversation_id "$conversation_id" item_id "$item_id"
    ;;
  queue-cancel)
    workspace_id=${1-}
    conversation_id=${2-}
    item_id=${3-}
    api_post queue_cancel workspace_id "$workspace_id" conversation_id "$conversation_id" item_id "$item_id"
    ;;
  queue-stop)
    workspace_id=${1-}
    conversation_id=${2-}
    api_post queue_stop workspace_id "$workspace_id" conversation_id "$conversation_id"
    ;;
  session-goal)
    workspace_id=${1-}
    conversation_id=${2-}
    op_value=${3:-set}
    goal_text=${4-}
    api_post session_goal workspace_id "$workspace_id" conversation_id "$conversation_id" op "$op_value" goal "$goal_text"
    ;;
  approval-answer)
    workspace_id=${1-}
    conversation_id=${2-}
    decision=${3:-deny}
    scope_value=${4:-once}
    match_mode=${5:-exact}
    pattern_value=${6-}
    command_value=${7-}
    api_post approval_answer workspace_id "$workspace_id" conversation_id "$conversation_id" decision "$decision" scope "$scope_value" match_mode "$match_mode" pattern "$pattern_value" command "$command_value"
    ;;
  command-rules-list)
    workspace_id=${1-}
    api_get command_rules_list workspace_id "$workspace_id"
    ;;
  command-rules-clear)
    workspace_id=${1-}
    scope_value=${2:-remember}
    api_post command_rules_clear workspace_id "$workspace_id" scope "$scope_value"
    ;;
  command-rule-delete)
    workspace_id=${1-}
    scope_value=${2:-remember}
    index_value=${3-}
    api_post command_rule_delete workspace_id "$workspace_id" scope "$scope_value" index "$index_value"
    ;;
  decision-answer)
    workspace_id=${1-}
    conversation_id=${2-}
    answer=${3-}
    api_post decision_answer workspace_id "$workspace_id" conversation_id "$conversation_id" answer "$answer"
    ;;
  terminal-session-start)
    workspace_id=${1-}
    api_post terminal_session_start workspace_id "$workspace_id"
    ;;
  terminal-session-poll)
    workspace_id=${1-}
    session_id=${2-}
    offset=${3:-0}
    api_get terminal_session_poll workspace_id "$workspace_id" session_id "$session_id" offset "$offset"
    ;;
  terminal-session-input)
    workspace_id=${1-}
    session_id=${2-}
    input_text=${3-}
    api_post terminal_session_input workspace_id "$workspace_id" session_id "$session_id" input "$input_text"
    ;;
  terminal-session-stop)
    workspace_id=${1-}
    session_id=${2-}
    api_post terminal_session_stop workspace_id "$workspace_id" session_id "$session_id"
    ;;
  dictation-status)
    api_get dictation_status
    ;;
  dictation-language-get)
    api_get dictation_language_get
    ;;
  dictation-language-set)
    language=${1:-auto}
    api_post dictation_language_set language "$language"
    ;;
  dictation-prewarm-get)
    api_get dictation_prewarm_get
    ;;
  dictation-prewarm-set)
    enabled_value=${1:-0}
    api_post dictation_prewarm_set enabled "$enabled_value"
    ;;
  dictation-shortcuts-get)
    api_get dictation_shortcuts_get
    ;;
  dictation-shortcuts-set)
    hold_value=${1:-none}
    toggle_value=${2:-none}
    api_post dictation_shortcuts_set hold "$hold_value" toggle "$toggle_value"
    ;;
  dictation-install-start)
    api_post dictation_install_start
    ;;
  dictation-install-status)
    job_id=${1-}
    api_get dictation_install_status job_id "$job_id"
    ;;
  dictation-install-cancel)
    job_id=${1-}
    api_post dictation_install_cancel job_id "$job_id"
    ;;
  dictation-start)
    language=${1:-auto}
    now_ms=$(perl -MTime::HiRes=time -e 'printf "%.0f\n", time()*1000' 2>/dev/null || date +%s000)
    api_post dictate_start language "$language" requested_started_ms "$now_ms"
    ;;
  dictation-levels)
    session_id=${1-}
    api_get dictate_levels session_id "$session_id"
    ;;
  dictation-stop)
    session_id=${1-}
    api_post dictate_stop session_id "$session_id"
    ;;
  dictation-transcribe-file)
    audio_path=${1-}
    language=${2:-auto}
    api_post dictate_transcribe_file audio_path "$audio_path" language "$language"
    ;;
  codex-work-check-settings)
    api_get codex_work_check_settings_get
    ;;
  codex-work-check-mode-set)
    requested_mode=${1:-off}
    api_post codex_work_check_settings_set mode "$requested_mode"
    ;;
  self-improve-settings)
    api_get self_improve_settings_get
    ;;
  session-codex-check)
    workspace_id=${1-}
    conversation_id=${2-}
    event_id=${3-}
    runtime_client session codex-check --workspace-id "$workspace_id" --conversation-id "$conversation_id" --event-id "$event_id"
    ;;
  self-improve-run-options-set)
    objective=${1-}
    competition_enabled=${2:-1}
    challenger_model=${3-}
    source_papers=${4:-1}
    source_web=${5:-1}
    source_runtime=${6:-1}
    source_repo=${7:-1}
    source_platform=${8:-1}
    api_post self_improve_run_options_set \
      objective "$objective" \
      competition_enabled "$competition_enabled" \
      challenger_model "$challenger_model" \
      source_papers "$source_papers" \
      source_web "$source_web" \
      source_runtime "$source_runtime" \
      source_repo "$source_repo" \
      source_platform "$source_platform"
    ;;
  self-improve-run)
    model_name=${1-}
    objective=${2-}
    competition_enabled=${3:-1}
    challenger_model=${4-}
    source_papers=${5:-1}
    source_web=${6:-1}
    source_runtime=${7:-1}
    source_repo=${8:-1}
    source_platform=${9:-1}
    api_post self_improve_run \
      model "$model_name" \
      objective "$objective" \
      competition_enabled "$competition_enabled" \
      challenger_model "$challenger_model" \
      source_papers "$source_papers" \
      source_web "$source_web" \
      source_runtime "$source_runtime" \
      source_repo "$source_repo" \
      source_platform "$source_platform"
    ;;
  self-improve-plugin-set)
    plugin_id=${1-}
    enabled=${2:-1}
    operator_policy=${3:-auto}
    operator_lock=${4:-0}
    api_post self_improve_plugin_set \
      plugin_id "$plugin_id" \
      enabled "$enabled" \
      operator_policy "$operator_policy" \
      operator_lock "$operator_lock"
    ;;
  self-improve-plugin-delete)
    plugin_id=${1-}
    api_post self_improve_plugin_delete plugin_id "$plugin_id"
    ;;
  self-improve-archived-plugin-restore)
    archive_entry_id=${1-}
    api_post self_improve_archived_plugin_restore archive_entry_id "$archive_entry_id"
    ;;
  self-improve-archived-plugin-delete)
    archive_entry_id=${1-}
    api_post self_improve_archived_plugin_delete archive_entry_id "$archive_entry_id"
    ;;
  automations)
    runtime_client automation list
    ;;
  automation-upsert)
    workspace_id=${1-}
    conversation_id=${2-}
    name=${3-}
    prompt=${4-}
    schedule_kind=${5-}
    schedule_value=${6-}
    enabled=${7-1}
    allow_self_reschedule=${8-0}
    run_mode=${9:-assistant}
    compute_budget=${10:-auto}
    command_exec_mode=${11:-ask-some}
    permission_mode=${12:-default}
    programmer_review=${13:-1}
    programmer_review_rounds=${14:-2}
    next_run=${15:-}
    automation_id=${16:-}
    if [ -n "$automation_id" ]; then
      runtime_client automation upsert \
        --automation-id "$automation_id" \
        --workspace-id "$workspace_id" \
        --conversation-id "$conversation_id" \
        --name "$name" \
        --prompt "$prompt" \
        --schedule-kind "$schedule_kind" \
        --schedule-value "$schedule_value" \
        --enabled "$enabled" \
        --allow-self-reschedule "$allow_self_reschedule" \
        --run-mode "$run_mode" \
        --compute-budget "$compute_budget" \
        --command-exec-mode "$command_exec_mode" \
        --permission-mode "$permission_mode" \
        --programmer-review "$programmer_review" \
        --programmer-review-rounds "$programmer_review_rounds" \
        --next-run "$next_run"
      exit $?
    fi
    runtime_client automation upsert \
      --workspace-id "$workspace_id" \
      --conversation-id "$conversation_id" \
      --name "$name" \
      --prompt "$prompt" \
      --schedule-kind "$schedule_kind" \
      --schedule-value "$schedule_value" \
      --enabled "$enabled" \
      --allow-self-reschedule "$allow_self_reschedule" \
      --run-mode "$run_mode" \
      --compute-budget "$compute_budget" \
      --command-exec-mode "$command_exec_mode" \
      --permission-mode "$permission_mode" \
      --programmer-review "$programmer_review" \
      --programmer-review-rounds "$programmer_review_rounds" \
      --next-run "$next_run"
    ;;
  automation-run)
    automation_id=${1-}
    runtime_client automation run-now --automation-id "$automation_id"
    ;;
  automation-toggle)
    automation_id=${1-}
    enabled=${2-}
    runtime_client automation toggle --automation-id "$automation_id" --enabled "$enabled"
    ;;
  automation-delete)
    automation_id=${1-}
    runtime_client automation delete --automation-id "$automation_id"
    ;;
  triage-list)
    api_get triage_list
    ;;
  triage-decide)
    proposal_id=${1-}
    decision=${2:-accepted}
    api_post triage_decide proposal_id "$proposal_id" decision "$decision"
    ;;
  triage-suppress)
    proposal_id=${1-}
    scope=${2:-workspace}
    api_post triage_suppress proposal_id "$proposal_id" scope "$scope"
    ;;
  triage-cleanup)
    directive=${1-}
    api_post triage_cleanup directive "$directive"
    ;;
  multi-agent-state)
    api_get state
    ;;
  multi-agent-get)
    workspace_id=${1-}
    api_get multi_agent_workspace_get workspace_id "$workspace_id"
    ;;
  multi-agent-workspace-update)
    workspace_id=${1-}
    context_sharing=${2:-1}
    dilemma_surfacing=${3:-1}
    amendments=${4:-1}
    interpretation_log=${5:-1}
    commitments=${6:-1}
    attention_policies=${7:-1}
    api_post multi_agent_workspace_update \
      workspace_id "$workspace_id" \
      context_sharing "$context_sharing" \
      dilemma_surfacing "$dilemma_surfacing" \
      amendments "$amendments" \
      interpretation_log "$interpretation_log" \
      commitments "$commitments" \
      attention_policies "$attention_policies"
    ;;
  multi-agent-resident-spawn)
    workspace_id=${1-}
    resident_id=${2-}
    visible=${3:-1}
    background=${4:-1}
    reserve_compute=${5:-0}
    model_name=${6-}
    api_post multi_agent_resident_spawn \
      workspace_id "$workspace_id" \
      resident_id "$resident_id" \
      visible "$visible" \
      background "$background" \
      reserve_compute "$reserve_compute" \
      model "$model_name"
    ;;
  multi-agent-resident-update)
    workspace_id=${1-}
    resident_id=${2-}
    enabled=${3:-1}
    visible=${4:-1}
    background=${5:-1}
    reserve_compute=${6:-0}
    model_name=${7-}
    api_post multi_agent_resident_update \
      workspace_id "$workspace_id" \
      resident_id "$resident_id" \
      enabled "$enabled" \
      visible "$visible" \
      background "$background" \
      reserve_compute "$reserve_compute" \
      model_present "1" \
      model "$model_name"
    ;;
  mode-runtime-state)
    api_get mode_runtime_state
    ;;
  mode-runtime-tick)
    workspace_id=${1-}
    conversation_id=${2-}
    api_post mode_runtime_tick workspace_id "$workspace_id" conversation_id "$conversation_id"
    ;;
  mode-runtime-generate-proposals)
    api_post improvement_proposal_generate
    ;;
  improvement-proposal-decide)
    proposal_id=${1-}
    decision=${2:-accept}
    note=${3-}
    manual_confirm=0
    [ "$decision" = "apply" ] && manual_confirm=1
    api_post improvement_proposal_decide \
      proposal_id "$proposal_id" \
      decision "$decision" \
      note "$note" \
      manual_confirm "$manual_confirm"
    ;;
  controller-variant-promote)
    variant_id=${1-}
    api_post controller_variant_promote variant_id "$variant_id" manual_confirm "1"
    ;;
  controller-variant-rollback)
    api_post controller_variant_rollback manual_confirm "1"
    ;;
  failure-taxonomy-query)
    category=${1-}
    severity=${2-}
    surface=${3-}
    mode=${4-}
    limit=${5:-20}
    api_get failure_taxonomy_query category "$category" severity "$severity" surface "$surface" mode "$mode" limit "$limit"
    ;;
  automation-daemon-status)
    daemon_fast_status_json
    ;;
  automation-daemon-enable)
    automations_script enable >/dev/null
    daemon_fast_status_json
    ;;
  automation-daemon-pause)
    automations_script pause >/dev/null
    daemon_fast_status_json
    ;;
  automation-daemon-resume)
    automations_script resume >/dev/null
    daemon_fast_status_json
    ;;
  automation-daemon-disable)
    automations_script disable >/dev/null
    daemon_fast_status_json
    ;;
  automation-daemon-tick)
    automations_script tick >/dev/null
    daemon_fast_status_json
    ;;
  models)
    api_get models
    ;;
  model-catalog)
    api_get model_catalog
    ;;
  model-install-start)
    model_name=${1-}
    api_post model_install_start model "$model_name"
    ;;
  model-install-status)
    job_id=${1-}
    api_get model_install_status job_id "$job_id"
    ;;
  model-uninstall)
    model_name=${1-}
    api_post model_uninstall model "$model_name"
    ;;
  llm-runtime-settings-get)
    api_get llm_runtime_settings_get
    ;;
  llm-runtime-settings-set)
    use_gpu=${1-}
    default_model=${2-}
    smart_titles=${3-}
    api_post llm_runtime_settings_set use_gpu "$use_gpu" default_model "$default_model" smart_titles "$smart_titles"
    ;;
  git-runtime-settings-get)
    api_get git_runtime_settings_get
    ;;
  git-runtime-settings-set)
    workflow_policy=${1-}
    ambiguity_policy=${2-}
    api_post git_runtime_settings_set workflow_policy "$workflow_policy" ambiguity_policy "$ambiguity_policy"
    ;;
  open-web)
    status_payload=$(remote_bridge_script enable)
    url=$(python3 -c 'import json,sys; p=json.load(sys.stdin); u=p.get("local_url") or "http://127.0.0.1:8765"; t=p.get("pairing_token") or ""; print((u + ("?token=" + t if t else "")))' <<PY
$status_payload
PY
)
    open_url "$url" || true
    printf '{"success":true,"url":%s}\n' "$(json_escape "$url")"
    ;;
  *)
    printf '%s\n' "artificer-native-backend: unsupported action: $action" >&2
    exit 2
    ;;
esac
