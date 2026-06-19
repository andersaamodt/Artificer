#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
. "$root/scripts/artificer-paths.sh"
template="$root/templates/macos/App.swift.template"
generated="$(artificer_generated_root)/macos/Sources/App/App.swift"
backend="$root/scripts/artificer-native-backend.sh"
runtime_client="$root/hosted-web/scripts/artificer-runtime-client"
control_sessions="$root/hosted-web/cgi/actions/control_plane_sessions.sh"
queue_enqueue="$root/hosted-web/cgi/actions/queue_enqueue.sh"
queue_take="$root/hosted-web/cgi/actions/queue_take.sh"
queue_lib="$root/hosted-web/cgi/lib/runtime/40a-core-queue.sh"
run_part="$root/hosted-web/cgi/actions/run_parts/run-part-001.sh"

for file in "$template" "$generated"; do
  grep -q 'private struct ProjectPathToolbarItem: View' "$file" || {
    printf '%s\n' "Native toolbar should expose the selected project path widget: $file" >&2
    exit 1
  }
  grep -q 'copySelectedProjectPath' "$file" || {
    printf '%s\n' "Native project path widget should copy the selected path: $file" >&2
    exit 1
  }
  grep -q 'openSelectedProjectFolder' "$file" || {
    printf '%s\n' "Native project path widget should open the selected folder: $file" >&2
    exit 1
  }
  grep -q 'private struct FloatingIconButton: View' "$file" || {
    printf '%s\n' "Native composer should use unlabeled floating icon buttons: $file" >&2
    exit 1
  }
  grep -q 'prominence: .accent' "$file" || {
    printf '%s\n' "Native send button should be accent-colored and icon-only: $file" >&2
    exit 1
  }
  grep -q 'accentContrastColor' "$file" || {
    printf '%s\n' "Native send button should choose a contrasting icon color: $file" >&2
    exit 1
  }
  grep -q 'private struct ComposerControlRow: View' "$file" || {
    printf '%s\n' "Native composer controls should live in their own row inside the prompt box: $file" >&2
    exit 1
  }
  grep -q 'ComposerControlRow(model: model)' "$file" || {
    printf '%s\n' "Native composer should render the control row inside the composer surface: $file" >&2
    exit 1
  }
  if sed -n '/private struct ComposerControlRow: View/,/private struct PromptTextEditor: NSViewRepresentable/p' "$file" | grep -q 'ComposerContextBadge(model: model)'; then
    printf '%s\n' "Native context-window indicator should be merged into the model picker to save space: $file" >&2
    exit 1
  fi
  if ! sed -n '/private struct ComposerControlRow: View/,/private struct PromptTextEditor: NSViewRepresentable/p' "$file" | grep -q 'ComposerModelMenu(model: model)'; then
    printf '%s\n' "Native model picker should sit on the main composer control row: $file" >&2
    exit 1
  fi
  if ! sed -n '/private struct ComposerControlRow: View/,/private struct PromptTextEditor: NSViewRepresentable/p' "$file" | grep -q 'ComposerRunModePicker(model: model)'; then
    printf '%s\n' "Native run-mode picker should sit on the right side of the composer row before the model picker: $file" >&2
    exit 1
  fi
  if ! sed -n '/private struct ComposerControlRow: View/,/private struct PromptTextEditor: NSViewRepresentable/p' "$file" | grep -q 'ComposerPermissionsPicker(model: model)'; then
    printf '%s\n' "Native permissions picker should sit on the main composer control row: $file" >&2
    exit 1
  fi
  if grep -q 'private struct ComposerOptionsBar: View\|ComposerOptionsBar(model: model)' "$file"; then
    printf '%s\n' "Native model controls should not live in a second options row: $file" >&2
    exit 1
  fi
  if grep -q 'Queue prompt\|tray.and.arrow.down' "$file"; then
    printf '%s\n' "Native composer should not expose a separate Queue Prompt button: $file" >&2
    exit 1
  fi
  composer_row_block="$(sed -n '/private struct ComposerControlRow: View/,/private struct PromptTextEditor: NSViewRepresentable/p' "$file")"
  if printf '%s\n' "$composer_row_block" | grep -q 'Programmer review\|checkmark.seal\|programmerReview'; then
    printf '%s\n' "Native composer should leave programmer review control in Preferences, not under the compose box: $file" >&2
    exit 1
  fi
  grep -q 'Toggle("Programmer does code reviews", isOn: $model.programmerReview)' "$file" || {
    printf '%s\n' "Native Preferences should retain the programmer review setting: $file" >&2
    exit 1
  }
  python3 - "$file" <<'PY'
import re
import sys
source = open(sys.argv[1], encoding="utf-8").read()
match = re.search(r"private struct ComposerControlRow: View \{(?P<body>.*?)\nprivate struct PromptTextEditor", source, re.S)
if not match:
    raise SystemExit("ComposerControlRow block missing")
body = match.group("body")
ordered = [
    "FloatingIconButton(title: attachTooltip",
    "ComposerPermissionsPicker(model: model)",
    "FloatingIconButton(\n        title: goalTooltip,",
    "ComposerRunModePicker(model: model)",
    "ComposerModelMenu(model: model)",
    "title: dictateTooltip,",
    "title: sendTooltip,",
]
positions = []
for token in ordered:
    pos = body.find(token)
    if pos < 0:
        raise SystemExit("Missing composer row item: " + token)
    positions.append(pos)
if positions != sorted(positions):
    raise SystemExit("Composer row order should be attach, security, goal, run mode, model/effort/context, mic, send")
PY
  grep -q 'private var attachTooltip: String' "$file" || {
    printf '%s\n' "Native composer should centralize a quality tooltip for attachments: $file" >&2
    exit 1
  }
  grep -q 'private var goalTooltip: String' "$file" || {
    printf '%s\n' "Native composer should centralize a quality tooltip for goal pursuit: $file" >&2
    exit 1
  }
  grep -q 'private var sendTooltip: String' "$file" || {
    printf '%s\n' "Native composer should centralize a quality tooltip for send behavior: $file" >&2
    exit 1
  }
  if ! sed -n '/private struct ComposerContextRing: View/,/private struct ComposerModelMenu: View/p' "$file" | grep -q '.frame(width: 14, height: 14)'; then
    printf '%s\n' "Native context-window indicator should be a smaller compact ring: $file" >&2
    exit 1
  fi
  if ! sed -n '/private struct ComposerModelLabel: View/,/private struct ComposerModelPopover: View/p' "$file" | grep -q 'ComposerContextRing(model: model)'; then
    printf '%s\n' "Native model picker should use the context-window ring as its leading icon: $file" >&2
    exit 1
  fi
  if ! sed -n '/private struct ComposerModelLabel: View/,/private struct ComposerModelPopover: View/p' "$file" | grep -q 'Text(effortText)'; then
    printf '%s\n' "Native model picker should render effort as a separate text run: $file" >&2
    exit 1
  fi
  if ! sed -n '/private struct ComposerModelLabel: View/,/private struct ComposerModelPopover: View/p' "$file" | grep -q 'foregroundStyle(.secondary)'; then
    printf '%s\n' "Native model picker should grey the effort label instead of using a slash separator: $file" >&2
    exit 1
  fi
  if grep -q 'modelDisplayName(selectedModel)) /' "$file"; then
    printf '%s\n' "Native model picker label should not use slash-separated model and effort text: $file" >&2
    exit 1
  fi
  grep -q 'activeContextWindowProgress' "$file" || {
    printf '%s\n' "Native context-window indicator should expose fill progress: $file" >&2
    exit 1
  }
  grep -q 'activeContextWindowEstimatedTokens' "$file" || {
    printf '%s\n' "Native context-window indicator should estimate transcript fill: $file" >&2
    exit 1
  }
  if ! sed -n '/private struct ComposerContextRing: View/,/private struct ComposerModelMenu: View/p' "$file" | grep -q 'Circle()'; then
    printf '%s\n' "Native context-window indicator should render as a ring: $file" >&2
    exit 1
  fi
  if sed -n '/private struct ComposerContextRing: View/,/private struct ComposerModelMenu: View/p' "$file" | grep -q 'Text(model.activeContextWindowLabel)'; then
    printf '%s\n' "Native context-window indicator should be the compact ring, not a text badge: $file" >&2
    exit 1
  fi
  if grep -q 'Default permissions' "$file"; then
    printf '%s\n' "Native security picker should not expose the vague Default permissions label: $file" >&2
    exit 1
  fi
  grep -q 'permissionControlLabel' "$file" || {
    printf '%s\n' "Native security picker should use a concise default control label: $file" >&2
    exit 1
  }
  if ! sed -n '/private struct ComposerPermissionsPicker: View/,/private struct ComposerPermissionsPopover: View/p' "$file" | grep -q 'permissionControlLabel(model.commandExecMode)'; then
    printf '%s\n' "Native closed security picker should summarize command access, not project write access: $file" >&2
    exit 1
  fi
  if sed -n '/private struct ComposerPermissionsPicker: View/,/private struct ComposerPermissionsPopover: View/p' "$file" | grep -q 'permissionControlLabel(model.permissionMode)'; then
    printf '%s\n' "Native closed security picker should not label itself with project write access: $file" >&2
    exit 1
  fi
  grep -q '"workspace-write", "read-only"' "$file" || {
    printf '%s\n' "Native security picker should expose concrete write/read-only choices: $file" >&2
    exit 1
  }
  if grep -q 'let permissionModes = \["default"' "$file"; then
    printf '%s\n' "Native security picker should not expose Runtime default as a selectable permission mode: $file" >&2
    exit 1
  fi
  grep -q 'private var editorHeight: CGFloat' "$file" || {
    printf '%s\n' "Native composer text area should grow instead of relying on a fixed scroller: $file" >&2
    exit 1
  }
  grep -q '.animation(.easeInOut(duration: 0.18), value: editorHeight)' "$file" || {
    printf '%s\n' "Native composer text area height changes should animate smoothly: $file" >&2
    exit 1
  }
  grep -q 'private struct PromptTextEditor: NSViewRepresentable' "$file" || {
    printf '%s\n' "Native composer should use the AppKit prompt editor so Return can send while Shift-Return inserts a newline: $file" >&2
    exit 1
  }
  grep -q 'event.keyCode == 36 || event.keyCode == 76' "$file" || {
    printf '%s\n' "Native composer should handle Return and keypad Enter in the prompt editor: $file" >&2
    exit 1
  }
  grep -q 'onImmediateSend' "$file" || {
    printf '%s\n' "Native composer should support Command/Control-Enter immediate steer: $file" >&2
    exit 1
  }
  grep -q 'relevantModifiers == .command || relevantModifiers == .control' "$file" || {
    printf '%s\n' "Native composer should route Command/Control-Enter to immediate steer: $file" >&2
    exit 1
  }
  if printf '%s\n' "$composer_row_block" | grep -Fq '.keyboardShortcut(.return, modifiers: [.command])' || printf '%s\n' "$composer_row_block" | grep -Fq '.keyboardShortcut(.return, modifiers: [.control])'; then
    printf '%s\n' "Native composer should not bind Command/Control-Enter to the normal send button: $file" >&2
    exit 1
  fi
  grep -q 'func submitPrompt() async' "$file" || {
    printf '%s\n' "Native composer should have a normal submit path: $file" >&2
    exit 1
  }
  grep -q 'func injectPromptImmediately() async' "$file" || {
    printf '%s\n' "Native composer should have an immediate inject/steer path: $file" >&2
    exit 1
  }
  grep -q 'activeSessionHasOngoingWork' "$file" || {
    printf '%s\n' "Native normal submit should account for ongoing queue work: $file" >&2
    exit 1
  }
  grep -q 'Capsule()' "$file" || {
    printf '%s\n' "Native composer controls should use pill-shaped hover affordances: $file" >&2
    exit 1
  }
  grep -q 'private struct ComposerModelMenu: View' "$file" || {
    printf '%s\n' "Native composer should expose model selection below the prompt: $file" >&2
    exit 1
  }
  grep -q 'private struct ComposerModelPopover: View' "$file" || {
    printf '%s\n' "Native model picker should use a descriptive popover: $file" >&2
    exit 1
  }
  grep -q 'activeComposerModelDescription' "$file" || {
    printf '%s\n' "Native model picker should expose the selected model description in help text: $file" >&2
    exit 1
  }
  grep -q 'modelDisplayNameSegments' "$file" || {
    printf '%s\n' "Native model picker should format lowercase model ids as display titles: $file" >&2
    exit 1
  }
  grep -q 'modelDisplayVersion' "$file" || {
    printf '%s\n' "Native model picker should preserve model version tags in display titles: $file" >&2
    exit 1
  }
  if grep -q 'let parts = trimmed.split(separator: ":", maxSplits: 1)' "$file"; then
    printf '%s\n' "Native model picker should not drop model version tags from display titles: $file" >&2
    exit 1
  fi
  grep -q 'private struct ComposerRunModePicker: View' "$file" || {
    printf '%s\n' "Native composer should expose the standalone Auto/Thinking run-mode dropdown: $file" >&2
    exit 1
  }
  grep -q 'private struct ComposerRunModePopover: View' "$file" || {
    printf '%s\n' "Native run-mode picker should use a descriptive popover: $file" >&2
    exit 1
  }
  grep -q 'private struct ComposerRunModeRow: View' "$file" || {
    printf '%s\n' "Native run-mode picker should render selectable rows: $file" >&2
    exit 1
  }
  grep -q 'runModeDescription' "$file" || {
    printf '%s\n' "Native run-mode picker should explain Auto/Thinking choices: $file" >&2
    exit 1
  }
  grep -q 'model.modeRuntime?.modes' "$file" || {
    printf '%s\n' "Native run-mode picker should include configured teams: $file" >&2
    exit 1
  }
  grep -q 'assistantModeID' "$file" || {
    printf '%s\n' "Native composer should still preserve the selected runtime team id: $file" >&2
    exit 1
  }
  grep -q 'session-set-model' "$file" || {
    printf '%s\n' "Native model picker should persist the selected thread model: $file" >&2
    exit 1
  }
  grep -q '"instant", "auto", "programming", "pentest", "security-audit", "chat", "teacher", "report", "text-perfecter", "gui-testing", "assistant"' "$file" || {
    printf '%s\n' "Native automation run-mode options should match Artificer modes: $file" >&2
    exit 1
  }
  grep -q '"auto", "quick", "standard", "long", "until-complete"' "$file" || {
    printf '%s\n' "Native compute menu should match hosted Artificer budgets: $file" >&2
    exit 1
  }
  grep -q 'composerComputeBudgetDisplayName' "$file" || {
    printf '%s\n' "Native compute menu should not reuse run-mode labels for budget choices: $file" >&2
    exit 1
  }
  grep -q 'case "auto": return "Adaptive"' "$file" || {
    printf '%s\n' "Native compute auto label should stay brief and differ from Auto/Thinking run mode: $file" >&2
    exit 1
  }
  grep -q 'case "quick": return "Quick"' "$file" || {
    printf '%s\n' "Native compute quick label should differ from Instant run mode: $file" >&2
    exit 1
  }
  if sed -n '/private func composerComputeBudgetDisplayName/,/private func composerEffortDisplayName/p' "$file" | grep -q 'return "Instant"'; then
    printf '%s\n' "Native compute budget labels should not use Instant from the run-mode menu: $file" >&2
    exit 1
  fi
  if grep -q 'Adaptive budget' "$file"; then
    printf '%s\n' "Native compute auto label should be Adaptive, not Adaptive budget: $file" >&2
    exit 1
  fi
  grep -q '"auto", "low", "medium", "high", "extra-high"' "$file" || {
    printf '%s\n' "Native reasoning menu should include Auto plus concrete reasoning depths: $file" >&2
    exit 1
  }
  if grep -q 'ComposerEffortBudgetPicker(model: model)' "$file"; then
    printf '%s\n' "Native reasoning should be merged into the model picker, not a separate effort picker: $file" >&2
    exit 1
  fi
  grep -q 'private struct ComposerModelPopover: View' "$file" || {
    printf '%s\n' "Native model picker should own effort and model selection: $file" >&2
    exit 1
  }
  if sed -n '/private struct ComposerModelPopover: View/,/private struct ComposerChoiceSection: View/p' "$file" | grep -q 'Effort and budget'; then
    printf '%s\n' "Native model picker should not repeat an Effort and budget heading: $file" >&2
    exit 1
  fi
  grep -q 'title: "Effort"' "$file" || {
    printf '%s\n' "Native model picker should expose the simplified effort section: $file" >&2
    exit 1
  }
  grep -q 'GoalInlineBar' "$file" || {
    printf '%s\n' "Native composer should expose persistent goals instead of Until complete: $file" >&2
    exit 1
  }
  grep -q 'startGoalFromPrompt' "$file" || {
    printf '%s\n' "Native composer should include a pursue-goal action: $file" >&2
    exit 1
  }
  if grep -q 'Toggle("Until complete"' "$file"; then
    printf '%s\n' "Native model picker should not expose the legacy Until complete checkbox: $file" >&2
    exit 1
  fi
  if grep -q 'ComposerOptionMenu(systemImage: "brain.head.profile", title: "Reasoning depth"' "$file"; then
    printf '%s\n' "Native reasoning effort should no longer be a separate dropdown: $file" >&2
    exit 1
  fi
  if grep -q 'ComposerOptionMenu(systemImage: "clock", title: "Compute budget"' "$file"; then
    printf '%s\n' "Native compute budget should no longer be a separate dropdown: $file" >&2
    exit 1
  fi
  grep -q 'ComposerPermissionsPicker(model: model)' "$file" || {
    printf '%s\n' "Native permissions menu should contain command and access controls: $file" >&2
    exit 1
  }
  grep -q 'PermissionsToggleRow(title: "Self-actuation"' "$file" || {
    printf '%s\n' "Native permissions menu should include self-actuation: $file" >&2
    exit 1
  }
  grep -q 'effortPresetDescription' "$file" || {
    printf '%s\n' "Native model picker should describe effort choices: $file" >&2
    exit 1
  }
  grep -q 'reasoningEffort' "$file" || {
    printf '%s\n' "Native composer should pass reasoning depth through message enqueue: $file" >&2
    exit 1
  }
  if sed -n '/private struct ComposerView: View/,/private struct AttachmentChip: View/p' "$file" | grep -q 'Label("Attach"\|Label("Queue"\|Label("Send"\|Label(model.isDictating ? "Stop" : "Dictate"'; then
    printf '%s\n' "Native composer buttons should not show icon labels: $file" >&2
    exit 1
  fi
  if sed -n '/\.toolbar {/,/\.safeAreaInset/p' "$file" | grep -q 'toggleDictation'; then
    printf '%s\n' "Native toolbar should not keep dictation in the top-right toolbar: $file" >&2
    exit 1
  fi
done

grep -q 'session-set-model WORKSPACE_ID CONVERSATION_ID MODEL' "$backend" || {
  printf '%s\n' "Native backend should document session-set-model" >&2
  exit 1
}

grep -q 'session-message WORKSPACE_ID CONVERSATION_ID PROMPT RUN_MODE COMPUTE_BUDGET COMMAND_EXEC_MODE PERMISSION_MODE PROGRAMMER_REVIEW PROGRAMMER_REVIEW_ROUNDS REFLEXIVE_KNOWLEDGE SELF_ACTUATION \[ATTACHMENT_IDS\] \[REASONING_EFFORT\] \[ASSISTANT_MODE_ID\]' "$backend" || {
  printf '%s\n' "Native backend should document session-message reasoning effort" >&2
  exit 1
}

grep -q -- '--assistant-mode-id "$assistant_mode_id"' "$backend" || {
  printf '%s\n' "Native backend should pass selected team mode to the runtime client" >&2
  exit 1
}

grep -q -- '--reasoning-effort "$reasoning_effort"' "$backend" || {
  printf '%s\n' "Native backend should pass reasoning effort to the runtime client" >&2
  exit 1
}

grep -q 'normalize_native_reasoning_effort' "$backend" || {
  printf '%s\n' "Native backend should normalize Auto reasoning effort before runtime enqueue" >&2
  exit 1
}

grep -q 'auto_native_reasoning_effort_for_query' "$backend" || {
  printf '%s\n' "Native backend should select a concrete reasoning effort for Auto prompts" >&2
  exit 1
}

grep -q -- '--reasoning-effort <low|medium|high|extra-high>' "$runtime_client" || {
  printf '%s\n' "Runtime client should document reasoning effort" >&2
  exit 1
}

tmp_core=$(mktemp -d "${TMPDIR:-/tmp}/artificer-native-auto-reasoning.XXXXXX")
tmp_contract=""
cleanup_native_compose_tmp() {
  rm -rf "$tmp_core"
  [ -n "$tmp_contract" ] && rm -rf "$tmp_contract"
}
trap cleanup_native_compose_tmp EXIT INT TERM
mkdir -p "$tmp_core/hosted-web/scripts" "$tmp_core/hosted-web/cgi"
cat > "$tmp_core/hosted-web/scripts/artificer-runtime-client" <<'SH'
#!/bin/sh
while [ "$#" -gt 0 ]; do
  printf '%s\n' "$1"
  shift
done
SH
cat > "$tmp_core/hosted-web/cgi/artificer-api" <<'SH'
#!/bin/sh
printf 'Content-Type: application/json\r\n\r\n{"success":true}\n'
SH
chmod +x "$tmp_core/hosted-web/scripts/artificer-runtime-client" "$tmp_core/hosted-web/cgi/artificer-api"

native_backend_reasoning_for() {
  prompt=$1
  run_mode=$2
  compute_budget=$3
  attachments=$4
  effort=$5
  ARTIFICER_CORE_ROOT="$tmp_core" "$backend" session-message workspace conversation "$prompt" "$run_mode" "$compute_budget" ask-some default 1 2 0 0 "$attachments" "$effort" |
    awk 'previous == "--reasoning-effort" { print; exit } { previous = $0 }'
}

[ "$(native_backend_reasoning_for "thanks" chat auto "" auto)" = "low" ] || {
  printf '%s\n' "Native Auto reasoning should choose low for lightweight chat" >&2
  exit 1
}
[ "$(native_backend_reasoning_for "fix the failing CI and verify the regression" programming auto "" auto)" = "high" ] || {
  printf '%s\n' "Native Auto reasoning should choose high for programming/debugging work" >&2
  exit 1
}
[ "$(native_backend_reasoning_for "run a security audit for auth bypasses" auto auto "" auto)" = "extra-high" ] || {
  printf '%s\n' "Native Auto reasoning should choose extra-high for security audit work" >&2
  exit 1
}
[ "$(native_backend_reasoning_for "ordinary question" auto auto "" medium)" = "medium" ] || {
  printf '%s\n' "Native explicit reasoning effort should bypass Auto selection" >&2
  exit 1
}

tmp_contract=$(mktemp -d "${TMPDIR:-/tmp}/artificer-native-session-message.XXXXXX")
mkdir -p "$tmp_contract/hosted-web/scripts" "$tmp_contract/hosted-web/cgi"
cat > "$tmp_contract/hosted-web/scripts/artificer-runtime-client" <<'SH'
#!/bin/sh
set -eu
command_name=${1-}
subcommand=${2-}
shift 2 || true
case "$command_name:$subcommand" in
  session:message)
    printf '%s\n' '{"success":true,"item_id":"item-123"}'
    ;;
  session:get)
    printf '%s\n' '{"success":true,"session":{"id":"conversation","workspace_id":"workspace","workspace_name":"Fixture","workspace_path":"/tmp/fixture","title":"Fixture thread","model":"qwen3.5:9b","created":"1","updated":"2","draft":"","queue":{"pending":1,"running":0,"done":0,"first_id":"item-123","last_status":"","goal":{"text":"","status":"none","rounds":0,"updated":0,"completed":0,"active":false}},"goal":{"text":"","status":"none","rounds":0,"updated":0,"completed":0,"active":false},"decision_request":null,"approval_request":null,"trace":{"active_stream_session":"","running_event_id":"","running_started_at":"","task_status":{"tasks":[],"completed":0,"total":0,"source":"backend"},"events":[],"tool_hooks":[]},"messages":[{"role":"user","content":"hello"}]}}'
    ;;
  *)
    exit 1
    ;;
esac
SH
cat > "$tmp_contract/hosted-web/cgi/artificer-api" <<'SH'
#!/bin/sh
printf 'Content-Type: application/json\r\n\r\n{"success":true}\n'
SH
chmod +x "$tmp_contract/hosted-web/scripts/artificer-runtime-client" "$tmp_contract/hosted-web/cgi/artificer-api"

normalized_message_json=$(ARTIFICER_CORE_ROOT="$tmp_contract" "$backend" session-message workspace conversation "hello" auto auto ask-some default 1 2 0 0 "" auto)
printf '%s\n' "$normalized_message_json" | jq -e '.success == true and .item_id == "item-123" and .session.id == "conversation" and .session.queue.pending == 1' >/dev/null || {
  printf '%s\n' "Native backend should normalize session-message responses into a full session payload" >&2
  exit 1
}

grep -q '"reasoning_effort" "$reasoning_effort"' "$control_sessions" || {
  printf '%s\n' "Control-plane sessions should forward reasoning effort to queue enqueue" >&2
  exit 1
}

grep -q 'reasoning_effort_raw=$(trim "$(param "reasoning_effort")")' "$queue_enqueue" || {
  printf '%s\n' "Queue enqueue should read reasoning effort" >&2
  exit 1
}

grep -q 'queue_meta_reasoning_effort_from_file' "$queue_lib" || {
  printf '%s\n' "Queue metadata should persist reasoning effort" >&2
  exit 1
}

grep -q '"reasoning_effort":"%s"' "$queue_take" || {
  printf '%s\n' "Queue take should expose reasoning effort" >&2
  exit 1
}

grep -q 'queue_reasoning_effort_override=$(queue_meta_reasoning_effort_from_file' "$run_part" || {
  printf '%s\n' "Run should restore reasoning effort from queue metadata" >&2
  exit 1
}

grep -q 'api_post set_model workspace_id "$workspace_id" conversation_id "$conversation_id" model "$model_name"' "$backend" || {
  printf '%s\n' "Native backend should persist selected thread model through hosted runtime API" >&2
  exit 1
}

if "$backend" session-set-model workspace conv 'bad
model' >/tmp/artificer-native-compose-parity.out 2>/tmp/artificer-native-compose-parity.err; then
  printf '%s\n' "session-set-model should reject line-break model values" >&2
  exit 1
fi

printf '%s\n' "ok native compose parity contract"
