#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
. "$root/scripts/artificer-paths.sh"
template="$root/templates/macos/App.swift.template"
generated="$(artificer_generated_root)/macos/Sources/App/App.swift"
backend="$root/scripts/artificer-native-backend.sh"

for file in "$template" "$generated"; do
  grep -q 'Generate compact thread titles' "$file" || {
    printf '%s\n' "Native Settings should restore smart thread title control: $file" >&2
    exit 1
  }
  grep -q 'Keep dictation warm' "$file" || {
    printf '%s\n' "Native Settings should restore dictation prewarm control: $file" >&2
    exit 1
  }
  grep -q 'Hold-to-talk' "$file" || {
    printf '%s\n' "Native Settings should restore dictation shortcut controls: $file" >&2
    exit 1
  }
  grep -q 'GitPreferencesTab(model: model)' "$file" || {
    printf '%s\n' "Native Settings should restore Git policy controls: $file" >&2
    exit 1
  }
  grep -q 'ExperimentalPreferencesTab(model: model)' "$file" || {
    printf '%s\n' "Native Settings should expose experimental feature switches: $file" >&2
    exit 1
  }
  grep -q 'Knowledge graph ingest' "$file" || {
    printf '%s\n' "Native Self-improve settings should expose Knowledge Graph Ingest as an evidence source: $file" >&2
    exit 1
  }
  grep -q 'desktop-pilot-state' "$file" || {
    printf '%s\n' "Native Experimental settings should expose Desktop Pilot status through the backend: $file" >&2
    exit 1
  }
  grep -q 'Reasoning Policy' "$file" || {
    printf '%s\n' "Native Runtime settings should expose reasoning policy controls: $file" >&2
    exit 1
  }
  if grep -q 'VoiceControlPreferencesTab(model: model)\|PreferencesTabDescriptor(id: "voice-control"' "$file"; then
    printf '%s\n' "Native Settings should not expose the removed voice-command preferences tab: $file" >&2
    exit 1
  fi
  if grep -q 'VoiceCommandToastController.shared.show\|applyHandledVoiceAutomationStatus' "$file"; then
    printf '%s\n' "Native app should not retain removed voice-command handling paths: $file" >&2
    exit 1
  fi
  grep -Fq 'Dictate prompt' "$file" || {
    printf '%s\n' "Native compose surface should keep local dictation entry: $file" >&2
    exit 1
  }
  grep -Fq 'appendDictationLog' "$file" || {
    printf '%s\n' "Native dictation should keep its own logging path: $file" >&2
    exit 1
  }
  grep -Fq 'runBackend("dictation-start"' "$file" || {
    printf '%s\n' "Native dictation should start through the shared backend capture path: $file" >&2
    exit 1
  }
  grep -Fq 'runBackend("dictation-stop"' "$file" || {
    printf '%s\n' "Native dictation should stop through the shared backend capture path: $file" >&2
    exit 1
  }
  grep -Fq 'runBackend("dictation-levels"' "$file" || {
    printf '%s\n' "Native dictation should poll levels through the shared backend capture path: $file" >&2
    exit 1
  }
  if grep -q 'requestMicrophoneAccess()\|ManualDictationCaptureSession\|AVAudioEngine' "$file"; then
    printf '%s\n' "Native dictation should not keep the old in-process microphone capture path: $file" >&2
    exit 1
  fi
  grep -q 'ApprovalRulesPreferencesTab(model: model)' "$file" || {
    printf '%s\n' "Native Settings should expose command approval rules in their own tab: $file" >&2
    exit 1
  }
  grep -q 'CommandRulesGroup(title: "Global defaults"' "$file" || {
    printf '%s\n' "Native Settings should show global command approval defaults: $file" >&2
    exit 1
  }
  grep -q 'CommandRulesGroup(title: "Remembered project rules"' "$file" || {
    printf '%s\n' "Native Settings should show remembered project command rules: $file" >&2
    exit 1
  }
  grep -q 'Clear Remembered' "$file" || {
    printf '%s\n' "Native Settings should clear remembered command approval rules: $file" >&2
    exit 1
  }
  grep -q 'command-rules-list' "$file" || {
    printf '%s\n' "Native Settings should load command approval rules through the backend: $file" >&2
    exit 1
  }
  if grep -q 'Enable Artificer Mac control commands' "$file"; then
    printf '%s\n' "Native Settings should not expose removed spoken Mac control commands: $file" >&2
    exit 1
  fi
  if grep -q "Artificer's local voice recognizer maps spoken commands to Mac actions" "$file"; then
    printf '%s\n' "Native Settings should not describe removed spoken Mac control commands: $file" >&2
    exit 1
  fi
  if grep -q 'VoiceCommandListboxTable(model: model)\|VoiceCommandTableHeader\|VoiceCommandTableRowData' "$file"; then
    printf '%s\n' "Native Settings should not keep removed voice-command tables: $file" >&2
    exit 1
  fi
  if grep -q 'id: "custom-1"\|id: "custom-2"' "$file"; then
    printf '%s\n' "Native Settings should not keep removed custom spoken action rows: $file" >&2
    exit 1
  fi
  if sed -n '/private struct AutomationsPreferencesTab: View/,/private struct GitPreferencesTab: View/p' "$file" | grep -q 'Voice automations\|Save Local Actions'; then
    printf '%s\n' "Native Settings should not bury voice command editing in Automations: $file" >&2
    exit 1
  fi
  if grep -q 'Save Local Actions\|private struct VoiceLocalActionEditor\|VoiceCustomActionEditSheet' "$file"; then
    printf '%s\n' "Native Settings should not duplicate custom voice action editing below the table: $file" >&2
    exit 1
  fi
  grep -q 'Allow self-reschedule' "$file" || {
    printf '%s\n' "Native automation creation should restore self-reschedule control: $file" >&2
    exit 1
  }
  grep -q 'automationDraftRunMode' "$file" || {
    printf '%s\n' "Native automation creation should restore run policy controls: $file" >&2
    exit 1
  }
done

for action in \
  models \
  model-catalog \
  model-install-start \
  model-install-status \
  model-uninstall \
  llm-runtime-settings-get \
  llm-runtime-settings-set \
  dictation-language-get \
  dictation-prewarm-set \
  dictation-shortcuts-set \
  self-improve-run-options-set \
  self-improve-run \
  git-runtime-settings-get \
  git-runtime-settings-set \
  command-rules-list \
  command-rules-clear \
  command-rule-delete \
  experimental-state \
  experimental-set \
  desktop-pilot-state \
  desktop-pilot-observe \
  desktop-pilot-plan \
  desktop-pilot-act \
  desktop-pilot-verify \
  desktop-pilot-audit \
  verification-state \
  verification-predict \
  verification-record \
  verification-audit \
  cognitive-workspace-state \
  cognitive-workspace-publish \
  cognitive-workspace-list \
  cognitive-workspace-audit \
  reasoning-policy-state \
  reasoning-policy-resolve \
  reasoning-policy-set-default \
  memory-evolution-state \
  memory-evolution-propose \
  memory-evolution-list \
  memory-evolution-audit \
  knowledge-ingest-state \
  knowledge-ingest \
  knowledge-ingest-list \
  knowledge-ingest-audit \
  formal-check-state \
  formal-check \
  formal-check-list \
  formal-check-audit \
  run-interpretability-state \
  run-interpretability-report \
  run-interpretability-list \
  run-interpretability-audit \
  harness-evolution-state \
  harness-evolution-propose \
  harness-evolution-promote \
  harness-evolution-list \
  harness-evolution-audit \
  model-faculty-state \
  model-faculty-register \
  model-faculty-list \
  model-faculty-audit \
  artifact-regenerator-state \
  artifact-regenerator-propose \
  artifact-regenerator-list \
  artifact-regenerator-audit
do
  grep -q "$action" "$backend" || {
    printf '%s\n' "Native backend should expose $action" >&2
    exit 1
  }
done

for file in "$template" "$generated"; do
  grep -q 'ModelCatalogRow' "$file" || {
    printf '%s\n' "Native Settings should expose curated model install rows: $file" >&2
    exit 1
  }
  grep -q 'Confirm Uninstall' "$file" || {
    printf '%s\n' "Native Settings should expose model uninstall confirmation: $file" >&2
    exit 1
  }
  grep -q 'model-install-start' "$file" || {
    printf '%s\n' "Native Settings should start model installs through the backend: $file" >&2
    exit 1
  }
  grep -q 'Run Match' "$file" || {
    printf '%s\n' "Native Self-improve settings should expose match runner controls: $file" >&2
    exit 1
  }
  grep -q 'self-improve-run-options-set' "$file" || {
    printf '%s\n' "Native Self-improve settings should persist run options through the backend: $file" >&2
    exit 1
  }
  grep -q 'sourcePlatform' "$file" || {
    printf '%s\n' "Native Self-improve settings should expose evidence source toggles: $file" >&2
    exit 1
  }
done

model_catalog_json=$(sh "$backend" model-catalog)
printf '%s' "$model_catalog_json" | python3 -c 'import json,sys; payload=json.load(sys.stdin); assert payload["success"] is True; assert isinstance(payload.get("available"), list)' || {
  printf '%s\n' "Native backend should expose the hosted model catalog" >&2
  exit 1
}

rules_tmp=$(mktemp -d "${TMPDIR:-/tmp}/artificer-native-rules-test.XXXXXX")
cleanup_rules_tmp() {
  rm -rf "$rules_tmp"
}
trap cleanup_rules_tmp EXIT INT TERM
mkdir -p "$rules_tmp/home" "$rules_tmp/state" "$rules_tmp/config" "$rules_tmp/project"

rules_backend() {
  HOME="$rules_tmp/home" \
    XDG_STATE_HOME="$rules_tmp/state" \
    XDG_CONFIG_HOME="$rules_tmp/config" \
    ARTIFICER_STATE_ROOT="$rules_tmp/state/artificer" \
    ARTIFICER_CORE_ROOT="$root" \
    sh "$backend" "$@"
}

rules_backend project-add "$rules_tmp/project" "Native Rules Contract" ask-all > "$rules_tmp/project.json"
rules_workspace_id=$(python3 - "$rules_tmp/project.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
workspace = payload.get("workspace") or {}
print(workspace.get("id") or payload.get("workspace_id") or payload.get("id") or "")
PY
)
[ -n "$rules_workspace_id" ] || {
  printf '%s\n' "Native backend command rules contract could not create an isolated workspace" >&2
  exit 1
}

rules_backend dictation-prewarm-get > "$rules_tmp/dictation-prewarm.json"
python3 - "$rules_tmp/dictation-prewarm.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("enabled") is False, payload
PY

rules_backend session-create "$rules_workspace_id" "Rules Contract" default > "$rules_tmp/session.json"
rules_conversation_id=$(python3 - "$rules_tmp/session.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
session = payload.get("session") or payload.get("conversation") or {}
print(session.get("id") or payload.get("conversation_id") or payload.get("id") or "")
PY
)
[ -n "$rules_conversation_id" ] || {
  printf '%s\n' "Native backend command rules contract could not create an isolated session" >&2
  exit 1
}

rules_backend approval-answer "$rules_workspace_id" "$rules_conversation_id" deny remember exact "printf contract-smoke" "printf contract-smoke" > "$rules_tmp/answer.json"
rules_backend command-rules-list "$rules_workspace_id" > "$rules_tmp/list.json"
python3 - "$rules_tmp/list.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert isinstance(payload.get("global_defaults"), list), payload
remembered = payload.get("remembered") or []
assert any(rule.get("decision") == "deny" and rule.get("pattern") == "printf contract-smoke" for rule in remembered), payload
PY

rules_backend command-rule-delete "$rules_workspace_id" remember 1 > "$rules_tmp/delete.json"
python3 - "$rules_tmp/delete.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True and payload.get("deleted") is True, payload
PY

rules_backend command-rules-list "$rules_workspace_id" > "$rules_tmp/list-after-delete.json"
python3 - "$rules_tmp/list-after-delete.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert not any(rule.get("pattern") == "printf contract-smoke" for rule in (payload.get("remembered") or [])), payload
PY

rules_backend draft-save "$rules_workspace_id" "native workspace draft contract" > "$rules_tmp/draft-save.json"
rules_backend draft-get "$rules_workspace_id" > "$rules_tmp/draft-get.json"
python3 - "$rules_tmp/draft-save.json" "$rules_tmp/draft-get.json" <<'PY'
import json
import sys
save_payload = json.load(open(sys.argv[1]))
get_payload = json.load(open(sys.argv[2]))
assert save_payload.get("success") is True, save_payload
assert get_payload.get("success") is True, get_payload
assert get_payload.get("draft") == "native workspace draft contract", get_payload
PY

rules_backend conversation-draft-save "$rules_workspace_id" "$rules_conversation_id" "native conversation draft contract" > "$rules_tmp/conversation-draft-save.json"
rules_backend session "$rules_workspace_id" "$rules_conversation_id" > "$rules_tmp/conversation-draft-get.json"
python3 - "$rules_tmp/conversation-draft-save.json" "$rules_tmp/conversation-draft-get.json" <<'PY'
import json
import sys
save_payload = json.load(open(sys.argv[1]))
session_payload = json.load(open(sys.argv[2]))
assert save_payload.get("success") is True, save_payload
session = session_payload.get("session") or {}
assert session.get("draft") == "native conversation draft contract", session_payload
PY

grep -q 'XDG_STATE_HOME:-"$home/.local/state"}/wizardry/voice-recognition' "$backend" || {
  printf '%s\n' "Native backend should reuse the Wizardry voice-recognition install root" >&2
  exit 1
}

grep -q 'VOICE_RECOGNITION_ROOT_DIR="$voice_root"' "$backend" || {
  printf '%s\n' "Native backend should pass the voice-recognition root into Artificer CGI actions" >&2
  exit 1
}

grep -q 'WIZARDRY_VOICE_RECOGNITION_HF_HOME="$voice_hf_home"' "$backend" || {
  printf '%s\n' "Native backend should pass the voice-recognition model cache into Artificer CGI actions" >&2
  exit 1
}

grep -q '"$home/git/artificer-nonnative"' "$backend" || {
  printf '%s\n' "Native backend should prefer the current nonnative Artificer runtime checkout" >&2
  exit 1
}

prior_codex_work_check_mode=$(sh "$backend" codex-work-check-settings | python3 -c 'import json,sys; payload=json.load(sys.stdin); print(payload.get("mode") or "off")')
codex_toggle_json=$(sh "$backend" codex-work-check-mode-set manual)
printf '%s' "$codex_toggle_json" | python3 -c 'import json,sys; payload=json.load(sys.stdin); assert payload["mode"] == "manual"' || {
  printf '%s\n' "Codex work-check mode setter should return manual mode" >&2
  exit 1
}
codex_settings_json=$(sh "$backend" codex-work-check-settings)
printf '%s' "$codex_settings_json" | python3 -c 'import json,sys; payload=json.load(sys.stdin); assert payload["mode"] == "manual"; assert payload["manual"] is True' || {
  printf '%s\n' "Codex work-check mode should persist and return manual state" >&2
  exit 1
}
sh "$backend" codex-work-check-mode-set "$prior_codex_work_check_mode" >/dev/null

if sh "$backend" desktop-prefs-set 'bad
key' 1 >/tmp/artificer-native-settings-parity.out 2>/tmp/artificer-native-settings-parity.err; then
  printf '%s\n' "desktop preference keys with line breaks must be rejected" >&2
  exit 1
fi

rules_backend desktop-value-set organize_mode chrono > "$rules_tmp/organize-mode.json"
python3 - "$rules_tmp/organize-mode.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("organize_mode") == "chrono", payload
PY

rules_backend desktop-value-set organize_sort created > "$rules_tmp/organize-sort.json"
python3 - "$rules_tmp/organize-sort.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("organize_sort") == "created", payload
PY

rules_backend desktop-value-set organize_show running > "$rules_tmp/organize-show.json"
python3 - "$rules_tmp/organize-show.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("organize_show") == "running", payload
PY

rules_backend desktop-value-set workspace_order '["workspace-b","workspace-a"]' > "$rules_tmp/workspace-order.json"
python3 - "$rules_tmp/workspace-order.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("workspace_order") == '["workspace-b","workspace-a"]', payload
PY

rules_backend desktop-value-set conversation_order_by_workspace '{"workspace-a":["conversation-b","conversation-a"]}' > "$rules_tmp/conversation-order.json"
python3 - "$rules_tmp/conversation-order.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("conversation_order_by_workspace") == '{"workspace-a":["conversation-b","conversation-a"]}', payload
PY

rules_backend desktop-value-set organize_mode impossible > "$rules_tmp/organize-invalid-write.json"
rules_backend desktop-prefs-get > "$rules_tmp/organize-invalid-read.json"
python3 - "$rules_tmp/organize-invalid-read.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("organize_mode") == "project", payload
assert payload.get("organize_sort") == "created", payload
assert payload.get("organize_show") == "running", payload
PY

if rules_backend desktop-value-set 'organize_show
bad' running > "$rules_tmp/organize-bad-key.out" 2> "$rules_tmp/organize-bad-key.err"; then
  printf '%s\n' "desktop value keys with line breaks must be rejected" >&2
  exit 1
fi

rules_backend project-rename "$rules_workspace_id" "Native Rules Renamed" > "$rules_tmp/project-rename.json"
python3 - "$rules_tmp/project-rename.json" "$rules_workspace_id" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
workspace_id = sys.argv[2]
assert payload.get("success") is True, payload
workspace = payload.get("workspace") or {}
assert workspace.get("id") == workspace_id and workspace.get("name") == "Native Rules Renamed", payload
PY

rules_backend project-delete "$rules_workspace_id" > "$rules_tmp/project-delete.json"
python3 - "$rules_tmp/project-delete.json" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
PY

rules_backend projects > "$rules_tmp/projects-after-delete.json"
python3 - "$rules_tmp/projects-after-delete.json" "$rules_workspace_id" <<'PY'
import json
import sys
payload = json.load(open(sys.argv[1]))
workspace_id = sys.argv[2]
assert payload.get("success") is True, payload
assert not any(project.get("id") == workspace_id for project in (payload.get("projects") or [])), payload
PY

printf '%s\n' "ok native settings parity contract"
