#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
template="$root/templates/macos/App.swift.template"
generated="$root/generated/macos/Sources/App/App.swift"
backend="$root/scripts/artificer-native-backend.sh"
blueprint="$root/app-blueprint/app.ir.yaml"

personal_display_pattern='main'' screen\|main-''screen'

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
  if sed -n '/private struct AutomationsDetailView: View/,/private struct AutomationCreatePane: View/p' "$file" | grep -q 'Voice Commands\|Edit Voice Commands\|VoiceCommandsOverviewPane'; then
    printf '%s\n' "Automations panel should not expose voice command editing: $file" >&2
    exit 1
  fi
  grep -q 'VoiceControlPreferencesTab(model: model)' "$file" || {
    printf '%s\n' "Preferences should expose a dedicated Voice Control tab: $file" >&2
    exit 1
  }
  grep -q 'PreferencesTabDescriptor(id: "voice-control", title: "Voice Control", systemImage: "waveform.circle")' "$file" || {
    printf '%s\n' "Preferences should label the dedicated voice settings tab clearly: $file" >&2
    exit 1
  }
  if grep -q 'Save Local Actions\|private struct VoiceLocalActionEditor' "$file"; then
    printf '%s\n' "Preferences should not render a separate local voice action form: $file" >&2
    exit 1
  fi
  grep -q 'VoiceCustomActionEditSheet' "$file" || {
    printf '%s\n' "Preferences should edit custom voice actions from the command table: $file" >&2
    exit 1
  }
  grep -q 'Double-click to edit this custom action' "$file" || {
    printf '%s\n' "Custom voice command rows should expose double-click editing: $file" >&2
    exit 1
  }
  grep -q 'Play sound when command is recognized' "$file" || {
    printf '%s\n' "Preferences should expose recognized-command sound feedback: $file" >&2
    exit 1
  }
  grep -q 'voice_automation_sound' "$file" || {
    printf '%s\n' "Native UI should persist recognized-command sound feedback: $file" >&2
    exit 1
  }
  grep -q 'Enable Artificer Mac control commands' "$file" || {
    printf '%s\n' "Native UI should expose Artificer Mac control commands without implying Apple speech recognition: $file" >&2
    exit 1
  }
  grep -q "Artificer's local voice recognizer maps spoken commands to Mac actions" "$file" || {
    printf '%s\n' "Native UI should explain the local recognizer owns Mac control commands: $file" >&2
    exit 1
  }
  grep -q 'VoiceCommandListboxTable(model: model)' "$file" || {
    printf '%s\n' "Native UI should list built-in and custom voice commands in a unified table: $file" >&2
    exit 1
  }
  grep -q 'VoiceCommandTableHeader' "$file" || {
    printf '%s\n' "Native UI voice command list should include table headers: $file" >&2
    exit 1
  }
  grep -q 'VoiceCommandTableRowData' "$file" || {
    printf '%s\n' "Native UI voice command list should use structured rows: $file" >&2
    exit 1
  }
  grep -q 'id: "builtin-apps"' "$file" || {
    printf '%s\n' "Native UI voice command table should list built-in app commands: $file" >&2
    exit 1
  }
  grep -q 'id: "custom-1"' "$file" || {
    printf '%s\n' "Native UI voice command table should list custom actions: $file" >&2
    exit 1
  }
  grep -q 'Allow dictation into the frontmost app' "$file" || {
    printf '%s\n' "Native UI should expose voice dictation into apps: $file" >&2
    exit 1
  }
  grep -q 'voice_builtin_commands' "$file" || {
    printf '%s\n' "Native UI should persist built-in voice command preference: $file" >&2
    exit 1
  }
  grep -q 'voice_dictation_commands' "$file" || {
    printf '%s\n' "Native UI should persist voice dictation preference: $file" >&2
    exit 1
  }
  grep -q 'voice_local_action_1_phrases' "$file" || {
    printf '%s\n' "Native UI should load and save local action voice phrases: $file" >&2
    exit 1
  }
  grep -q 'voice_local_action_1_command' "$file" || {
    printf '%s\n' "Native UI should load and save local action commands: $file" >&2
    exit 1
  }
  grep -q 'voiceLocalAction2Phrases' "$file" || {
    printf '%s\n' "Native UI should expose a second local action slot: $file" >&2
    exit 1
  }
  if grep -qi "$personal_display_pattern" "$file"; then
    printf '%s\n' "Native voice automation UI must not hardcode personal display actions: $file" >&2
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

if sed -n '/private struct AutomationSidebarRow: View/,/private struct OpenPreferencesButton: View/p' "$template" | grep -q 'openWindow(id: "preferences")'; then
  printf '%s\n' "Sidebar Automations row must not open Preferences" >&2
  exit 1
fi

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

grep -q 'voice_local_action_1_phrases' "$backend" || {
  printf '%s\n' "Native backend should persist local action phrases" >&2
  exit 1
}

grep -q 'voice_local_action_1_command' "$backend" || {
  printf '%s\n' "Native backend should persist local action commands" >&2
  exit 1
}

grep -q 'voice_automation_sound' "$backend" || {
  printf '%s\n' "Native backend should persist recognized-command sound feedback" >&2
  exit 1
}

grep -q 'voice_builtin_commands' "$backend" || {
  printf '%s\n' "Native backend should persist built-in voice command preference" >&2
  exit 1
}

grep -q 'voice_dictation_commands' "$backend" || {
  printf '%s\n' "Native backend should persist voice dictation preference" >&2
  exit 1
}

grep -q 'play_recognition_sound' "$root/scripts/artificer-voice-automations.sh" || {
  printf '%s\n' "Voice listener should play feedback when a command is recognized" >&2
  exit 1
}

grep -q 'run_builtin_action' "$root/scripts/artificer-voice-automations.sh" || {
  printf '%s\n' "Voice listener should dispatch built-in macOS-style commands" >&2
  exit 1
}

grep -q 'read_notification' "$root/scripts/artificer-voice-builtins.sh" || {
  printf '%s\n' "Voice built-ins should support reading the current notification" >&2
  exit 1
}

grep -q 'start_dictation' "$root/scripts/artificer-voice-builtins.sh" || {
  printf '%s\n' "Voice built-ins should support dictation mode" >&2
  exit 1
}

grep -q 'syncVoiceAutomationLoop' "$template" || {
  printf '%s\n' "Native app should host the voice automation loop for microphone permission" >&2
  exit 1
}

grep -q 'native loop waiting for explicit microphone authorization' "$template" || {
  printf '%s\n' "Native app should defer voice startup until microphone permission is explicit" >&2
  exit 1
}

grep -q 'startVoiceAutomationLoopAfterLaunchIfNeeded' "$template" || {
  printf '%s\n' "Native app should request microphone access after launch when saved voice automations need it" >&2
  exit 1
}

grep -q 'scheduleNewestVoiceAutomationCaptureIfNeeded()' "$template" || {
  printf '%s\n' "Native app should retry queued voice captures from the continuous listener" >&2
  exit 1
}

grep -q 'newestQueuedVoiceAutomationCaptureURL' "$template" || {
  printf '%s\n' "Native app should not retry the active recorder file as a queued capture" >&2
  exit 1
}

grep -q 'microphone-granted' "$template" || {
  printf '%s\n' "Native app should cache granted microphone access instead of re-requesting during refreshes" >&2
  exit 1
}

grep -q 'sharedVoiceAutomationLoopTask' "$template" || {
  printf '%s\n' "Native app should keep one process-level voice listener task across SwiftUI model refreshes" >&2
  exit 1
}

grep -q 'runVoiceAutomationContinuousLoopDetached' "$template" || {
  printf '%s\n' "Native app should use one long-lived capture session for app-hosted voice listening" >&2
  exit 1
}

grep -q 'runVoiceAutomationHeartbeatLoopDetached' "$template" || {
  printf '%s\n' "Native app should keep app-hosted voice status heartbeats independent from audio capture" >&2
  exit 1
}

grep -q 'bootstrapFromWindowAppear' "$template" || {
  printf '%s\n' "Native app should bootstrap voice startup when the window appears" >&2
  exit 1
}

python3 - "$template" <<'PY'
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1]).read_text()
match = re.search(r"func bootstrap\(\) async \{(?P<body>.*?)\n  \}", source, re.S)
if not match:
    raise SystemExit("Native app should define bootstrap")
body = match.group("body")
prefs_index = body.find("await loadDesktopPrefs()")
voice_index = body.find("await startVoiceAutomationLoopAfterLaunchIfNeeded()")
sidebar_index = body.find("await hydrateStartupSidebar()")
refresh_index = body.find("await refreshAll()")
if prefs_index == -1 or voice_index == -1 or sidebar_index == -1 or refresh_index == -1 or not (prefs_index < voice_index < sidebar_index < refresh_index):
    raise SystemExit("Native app should start saved-on voice, hydrate the sidebar, then run broad startup refresh work")
PY

python3 - "$template" <<'PY'
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1]).read_text()
match = re.search(r"func hydrateStartupSidebar\(\) async \{(?P<body>.*?)\n  \}", source, re.S)
if not match:
    raise SystemExit("Native app should define hydrateStartupSidebar")
body = match.group("body")
load_index = body.find("await loadProjects()")
ready_index = body.find("startupSidebarReady = true")
if load_index == -1 or ready_index == -1 or not (load_index < ready_index):
    raise SystemExit("Native app should mark startup sidebar ready only after loading projects and sessions")
PY

grep -q 'AVAudioRecorder' "$template" || {
  printf '%s\n' "Native app should capture voice automation audio itself" >&2
  exit 1
}

grep -q 'dictation-transcribe-file' "$template" || {
  printf '%s\n' "Native app should send captured voice automation audio to local transcription" >&2
  exit 1
}

grep -q 'processVoiceAutomationAudioDetached' "$template" || {
  printf '%s\n' "Native voice loop should process transcription without blocking the next capture" >&2
  exit 1
}

grep -q 'scheduleNewestVoiceAutomationCaptureIfNeeded' "$template" || {
  printf '%s\n' "Native voice loop should drain queued captures after a slow transcription" >&2
  exit 1
}

python3 - "$template" <<'PY'
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1]).read_text()
match = re.search(r"nonisolated func startVoiceAutomationTranscriptionIfIdle\(preferredAudioURL: URL\) \{(?P<body>.*?)\n  \}", source, re.S)
if not match:
    raise SystemExit("Native voice loop should define transcription scheduler")
body = match.group("body")
lock_index = body.find("acquireVoiceAutomationProcessingLock()")
prune_index = body.find("pruneVoiceAutomationCaptureBacklog")
if lock_index == -1 or prune_index == -1 or prune_index < lock_index:
    raise SystemExit("Native voice loop should not prune captures while another transcription owns the lock")
prune_match = re.search(r"nonisolated func pruneVoiceAutomationCaptureBacklog\(keeping keptURL: URL\) \{(?P<body>.*?)\n  \}", source, re.S)
if not prune_match:
    raise SystemExit("Native voice loop should define capture backlog pruning")
if "timeIntervalSince" in prune_match.group("body"):
    raise SystemExit("Native voice loop should discard stale queued captures immediately after locking")
PY

grep -q 'native transcription failed:' "$template" || {
  printf '%s\n' "Native voice loop should log transcription failures" >&2
  exit 1
}

grep -q 'app-hosted' "$backend" || {
  printf '%s\n' "Native backend should avoid launchd-hosted voice capture" >&2
  exit 1
}

empty_audio=$(mktemp "${TMPDIR:-/tmp}/artificer-empty-audio.XXXXXX")
transcribe_empty_out=$("$backend" dictation-transcribe-file "$empty_audio" auto)
rm -f "$empty_audio"
printf '%s\n' "$transcribe_empty_out" | grep -q '"success":false' || {
  printf '%s\n' "dictation-transcribe-file should return JSON for empty audio" >&2
  exit 1
}
printf '%s\n' "$transcribe_empty_out" | grep -q 'No audio was captured' || {
  printf '%s\n' "dictation-transcribe-file should report empty audio precisely" >&2
  exit 1
}

if grep -qi "$personal_display_pattern" "$backend" "$root/scripts/artificer-voice-automations.sh"; then
  printf '%s\n' "Native backend/listener must not hardcode personal display actions" >&2
  exit 1
fi

printf '%s\n' "ok native automations panel contract"
