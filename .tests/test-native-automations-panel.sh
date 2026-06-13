#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
. "$root/scripts/artificer-paths.sh"
template="$root/templates/macos/App.swift.template"
generated="$(artificer_generated_root)/macos/Sources/App/App.swift"
backend="$root/scripts/artificer-native-backend.sh"
blueprint="$root/app-blueprint/app.ir.yaml"

for file in "$template" "$generated"; do
  grep -q 'AutomationsDetailView(model: model)' "$file" || {
    printf '%s\n' "Automations should render in the main detail panel: $file" >&2
    exit 1
  }
  grep -q 'Task { await model.selectAutomationsPanel() }' "$file" || {
    printf '%s\n' "Sidebar Automations row should select the panel: $file" >&2
    exit 1
  }
  grep -q 'private struct AutomationCreatePane: View' "$file" || {
    printf '%s\n' "Automations panel should include an add form: $file" >&2
    exit 1
  }
  grep -q 'private struct AutomationListPane: View' "$file" || {
    printf '%s\n' "Automations panel should include the automation list: $file" >&2
    exit 1
  }
  grep -q 'func createAutomationFromDraft() async' "$file" || {
    printf '%s\n' "Automations panel should create automations through the model: $file" >&2
    exit 1
  }
  grep -q 'func beginEditingAutomation(_ automation: AutomationItem)' "$file" || {
    printf '%s\n' "Automations panel should let existing automations populate the edit form: $file" >&2
    exit 1
  }
  grep -q 'func deleteAutomationConfirmed() async' "$file" || {
    printf '%s\n' "Automations panel should delete automations through the model: $file" >&2
    exit 1
  }
  if grep -q 'PreferencesTabDescriptor(id: "voice-control"' "$file"; then
    printf '%s\n' "Artificer Preferences should no longer expose a voice-control tab: $file" >&2
    exit 1
  fi
  if grep -q 'VoiceControlPreferencesTab(model: model)' "$file"; then
    printf '%s\n' "Artificer should not route Preferences through the removed voice-control pane: $file" >&2
    exit 1
  fi
done

for file in "$template" "$generated" "$blueprint"; do
  if grep -q 'Run Tick Now' "$file"; then
    printf '%s\n' "User-facing automation controls should not say Run Tick Now: $file" >&2
    exit 1
  fi
done

grep -q 'Run Due Automations' "$template" || {
  printf '%s\n' "Template should use a clear run-due-automations label" >&2
  exit 1
}

grep -q 'Run Due Automations' "$blueprint" || {
  printf '%s\n' "Blueprint should use a clear run-due-automations label" >&2
  exit 1
}

grep -q 'automation-upsert WORKSPACE_ID CONVERSATION_ID NAME PROMPT SCHEDULE_KIND SCHEDULE_VALUE ENABLED ALLOW_SELF_RESCHEDULE RUN_MODE COMPUTE_BUDGET COMMAND_EXEC_MODE PERMISSION_MODE PROGRAMMER_REVIEW PROGRAMMER_REVIEW_ROUNDS NEXT_RUN' "$backend" || {
  printf '%s\n' "Native backend should expose automation-upsert" >&2
  exit 1
}

grep -q 'runtime_client automation upsert' "$backend" || {
  printf '%s\n' "Native backend should call runtime automation upsert" >&2
  exit 1
}

grep -q -- '--automation-id "$automation_id"' "$backend" || {
  printf '%s\n' "Native backend should pass automation ids for edit/delete actions" >&2
  exit 1
}

grep -q 'automation-delete AUTOMATION_ID' "$backend" || {
  printf '%s\n' "Native backend should expose automation-delete" >&2
  exit 1
}

grep -q 'runtime_client automation delete' "$backend" || {
  printf '%s\n' "Native backend should call runtime automation delete" >&2
  exit 1
}

grep -q 'desktop-value-set KEY VALUE' "$backend" || {
  printf '%s\n' "Native backend should expose text desktop preference updates" >&2
  exit 1
}

if grep -q 'voice-automations-status\|voice-audio-isolation-status\|voice-audio-outputs\|voice-automations-handle-text' "$backend"; then
  printf '%s\n' "Artificer native backend should not expose removed voice-command actions" >&2
  exit 1
fi

printf '%s\n' "ok native automations panel"
