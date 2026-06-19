#!/bin/sh

set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
. "$repo_root/scripts/artificer-paths.sh"
template="$repo_root/templates/macos/App.swift.template"
generated="$(artificer_generated_root)/macos/Sources/App/App.swift"
backend="$repo_root/scripts/artificer-native-backend.sh"

require_text() {
  file=$1
  pattern=$2
  label=$3
  if ! grep -F "$pattern" "$file" >/dev/null 2>&1; then
    printf '%s\n' "missing $label: $pattern" >&2
    exit 1
  fi
}

require_text "$template" "OpenProjectToolbarMenu" "native open target toolbar menu"
require_text "$template" "GitBranchToolbarMenu" "native branch toolbar menu"
require_text "$template" "GitChangesToolbarButton" "native changes toolbar button"
require_text "$template" "CommitToolbarMenu" "native commit toolbar menu"
require_text "$template" "Run next queued item in current thread" "native clear run-next tooltip"
require_text "$template" "Open selected project in Finder, Terminal, or TextMate" "native clear open-project tooltip"
require_text "$template" "Commit, push, or commit and push the selected project" "native clear commit tooltip"
require_text "$template" "Open terminal panel for selected project" "native clear terminal tooltip"
require_text "$template" "gitBranchTooltip" "native contextual branch tooltip"
require_text "$template" "gitChangesTooltip" "native contextual diff tooltip"
require_text "$template" "TerminalPanelSheet" "native terminal panel"
require_text "$template" "ThemeToolbarMenu" "native theme toolbar menu"
require_text "$template" "ModelQuickPanel" "native model shelf"
require_text "$template" "SessionAttentionStrip" "native approval and decision strip"
require_text "$template" "RunTraceSummaryView" "native run trace summary"
require_text "$template" "QueueTraySheet" "native queue tray"
require_text "$template" "PreferencesTabStrip" "macOS-style preferences tab strip"
require_text "$template" "SessionStatusPill" "native explicit sidebar status pills"
require_text "$template" "SidebarOrganizeMenu(model: model)" "native sidebar organize menu"
require_text "$template" "Filter threads" "native sidebar thread filter"
require_text "$template" "ChronoSessionTreeRow" "native chronological sidebar rows"
require_text "$template" "visibleProjectsForSidebar" "native sidebar organize filtering"
require_text "$template" "sidebarSearchText" "native sidebar search state"
require_text "$template" "SidebarModelButton(model: model)" "native sidebar footer model control"
require_text "$template" "OpenPreferencesButton()" "native sidebar footer preferences control"
require_text "$template" "Open preferences" "native preferences tooltip"
require_text "$template" "Select theme" "native theme tooltip"
require_text "$template" "modelFooterTooltip" "native model shelf tooltip"
require_text "$template" "SidebarRuntimeStatusLine(model: model)" "native single-line sidebar runtime status"
require_text "$template" "health.installedModelCount) installed" "native compact installed model count"
require_text "$template" "StartupSplashView(model: model)" "native startup splash gate"
require_text "$template" "startupSidebarReady" "native startup sidebar hydration gate"
require_text "$template" "hydrateStartupSidebar" "native startup sidebar hydration"
require_text "$template" "desktopPrefsFileURL()" "native launch prefs path helper"
require_text "$template" "startupStateRootLooksUsable" "native startup state-root validation"
require_text "$template" "persistStartupStateRootPreference" "native startup state-root persistence"
require_text "$template" "await loadProjects()" "native startup loads projects before reveal"
require_text "$template" "NSApplication.shared.applicationIconImage" "native runtime app icon"
require_text "$template" ".frame(width: 112, height: 112)" "native splash app icon size"
require_text "$template" "private let sidebarColumnWidth: CGFloat = 280" "native sidebar explicit desktop width"
require_text "$template" "HStack(spacing: 0)" "native root split-pane stack"
require_text "$template" ".fixedSize(horizontal: true, vertical: false)" "native sidebar resists horizontal compression"
require_text "$template" ".frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)" "native detail pane is horizontally compressible"
require_text "$template" ".frame(width: columnWidth, alignment: .leading)" "native sidebar bounded internal width"
if grep -q 'NavigationSplitView' "$template"; then
  printf '%s\n' "Native root should not use NavigationSplitView for the main sidebar because it can restore a too-narrow split width" >&2
  exit 1
fi
if grep -q 'private struct StatusBar: View\|StatusBar(model: model)' "$template"; then
  printf '%s\n' "Native main window should not have a bottom status bar" >&2
  exit 1
fi
if grep -q 'Text("Installed models:' "$template"; then
  printf '%s\n' "Native sidebar footer should not stack installed model status text" >&2
  exit 1
fi
if sed -n '/private struct StartupSplashView: View/,/private struct ProjectPathToolbarItem: View/p' "$template" | grep -q 'ProgressView'; then
  printf '%s\n' "Native startup splash should be icon-only without a spinner" >&2
  exit 1
fi
if grep -q 'FloatingIconButton(title: "Refresh", systemImage: "arrow.clockwise".*ToolbarItemGroup' "$template"; then
  printf '%s\n' "Native primary toolbar should not add a generic refresh icon; refresh belongs in sidebar/menu surfaces" >&2
  exit 1
fi
if grep -q 'FloatingIconButton(title: "New thread".*ToolbarItemGroup\|FloatingIconButton(title: "Add project".*ToolbarItemGroup\|FloatingIconButton(title: "Open hosted Artificer".*ToolbarItemGroup' "$template"; then
  printf '%s\n' "Native primary toolbar should stay hosted-style and not duplicate sidebar/app-menu actions" >&2
  exit 1
fi
python3 - "$template" <<'PY'
import re
import sys

source = open(sys.argv[1], encoding="utf-8").read()
hydrate = re.search(r"func hydrateStartupSidebar\(\) async \{(?P<body>.*?)\n  \}", source, re.S)
if not hydrate:
    raise SystemExit("Native hydrateStartupSidebar body is missing")
hydrate_body = hydrate.group("body")
filesystem_index = hydrate_body.find("if loadStartupSidebarSnapshotFromFilesystem()")
cache_index = hydrate_body.find("if loadStartupSidebarCacheFromDisk()")
if filesystem_index == -1 or cache_index == -1:
    raise SystemExit("Native startup hydration is missing filesystem or cache fast-path checks")
if filesystem_index > cache_index:
    raise SystemExit("Native startup hydration must prefer the filesystem snapshot before the stale cache")
startup_root = re.search(r"private func startupStateRootURL\(\) -> URL \{(?P<body>.*?)\n  \}", source, re.S)
if not startup_root:
    raise SystemExit("Native startupStateRootURL body is missing")
startup_body = startup_root.group("body")
script_index = startup_body.find('if let script = Backend.scriptURL()')
xdg_index = startup_body.find('if let xdgStateHome = environment["XDG_STATE_HOME"]')
if script_index == -1 or xdg_index == -1:
    raise SystemExit("Native startupStateRootURL is missing backend-script or XDG probing")
if script_index > xdg_index:
    raise SystemExit("Native startupStateRootURL must prefer backend-resolved state roots before plain XDG probing")
match = re.search(r"ToolbarItemGroup\(placement: \.primaryAction\) \{(?P<body>.*?)\n      \}", source, re.S)
if not match:
    raise SystemExit("Native primary toolbar group is missing")
body = match.group("body")
for forbidden in [
    'FloatingIconButton(title: "Refresh"',
    'FloatingIconButton(title: "New thread"',
    'FloatingIconButton(title: "Add project"',
    'FloatingIconButton(title: "Open hosted Artificer"',
]:
    if forbidden in body:
        raise SystemExit("Native primary toolbar duplicates sidebar/app-menu action: " + forbidden)
for required in [
    "Run next queued item in current thread",
    "OpenProjectToolbarMenu(model: model)",
    "GitBranchToolbarMenu(model: model)",
    "CommitToolbarMenu(model: model)",
    "Open terminal panel for selected project",
    "GitChangesToolbarButton(model: model)",
]:
    if required not in body:
        raise SystemExit("Native primary toolbar is missing hosted-style action: " + required)
trace_fn = re.search(r"private func textLooksLikeOperationalTrace\(_ text: String\) -> Bool \{(?P<body>.*?)\n\}", source, re.S)
if not trace_fn:
    raise SystemExit("Native operational trace classifier is missing")
trace_body = trace_fn.group("body")
if "^Outcome:" in trace_body or "^Verification Evidence:" in trace_body or "^Risks:" in trace_body or "^Next Improvement:" in trace_body:
    raise SystemExit("Native operational trace classifier should not hide ordinary assistant finals behind Thinking")
split_fn = re.search(r"private func splitAssistantTraceMessage\(_ text: String\) -> \(trace: String, answer: String\)\? \{(?P<body>.*?)\n  \}", source, re.S)
if not split_fn:
    raise SystemExit("Native assistant trace splitter is missing")
split_body = split_fn.group("body")
if "guard !answer.isEmpty else { return nil }" not in split_body:
    raise SystemExit("Native assistant trace splitter should only collapse messages when a visible answer remains")
preview_fn = re.search(r"var selectedSessionStreamingPreview: String\? \{(?P<body>.*?)\n  \}", source, re.S)
if not preview_fn:
    raise SystemExit("Native selectedSessionStreamingPreview is missing")
preview_body = preview_fn.group("body")
if 'if preview == "Thinking..."' not in preview_body:
    raise SystemExit("Native streaming preview should suppress generic Thinking placeholders")
for fn_name in ["shouldShowTranscriptFooter", "shouldShowFooterStatusLine", "shouldShowFooterStreamPreview"]:
    match = re.search(rf"var {fn_name}: Bool \{{(?P<body>.*?)\n  \}}", source, re.S)
    if not match:
        raise SystemExit(f"Native {fn_name} is missing")
    if 'case "running"' in match.group("body"):
        raise SystemExit(f"Native {fn_name} should not duplicate running-state copy inside the transcript")
PY
require_text "$template" "WorkspaceProjectMenu(model: model, project: project)" "native project row action menu"
require_text "$template" "ProjectRenameSheet" "native project rename dialog"
require_text "$template" "ProjectRemoveSheet" "native project remove dialog"
require_text "$template" "DiffTextView" "native colorized diff view"
require_text "$template" "promptDraftsBySessionKey" "native per-thread composer draft retention"
require_text "$template" "WorkspaceDraftRow" "native workspace unsent draft row"
require_text "$template" "Draft (unsent)" "native workspace draft label"
require_text "$template" "draft-get" "native workspace draft loading"
require_text "$template" "loadWorkspaceDraftSummaries" "native workspace draft sidebar hydration"
require_text "$template" "conversation-draft-save" "native conversation draft autosave"
require_text "$template" "draft: detail.draft" "native draft retention across model changes"
require_text "$template" "moveQueueItem" "native queue reorder controls"
require_text "$template" "sidebarDragProvider" "native sidebar drag source"
require_text "$template" "handleSidebarDrop" "native sidebar drop target"
require_text "$template" "workspaceOrderIDs" "native persisted workspace order"
require_text "$template" "conversationOrderIDsByWorkspace" "native persisted conversation order"
require_text "$template" "sendTerminalInput" "native terminal input controls"
require_text "$template" "handleDroppedAttachments" "native composer file drop handling"
require_text "$template" "handleDroppedWorkspaceFolders" "native sidebar workspace drop handling"
require_text "$template" "isWorkspaceDropTargeted" "native sidebar workspace drop highlight"
require_text "$template" "copyToPasteboard(message.content)" "native message copy affordance"
require_text "$template" "Jump to latest message" "native transcript jump-to-latest affordance"
require_text "$template" "ScrollViewReader { proxy in" "native transcript scroll reader"
require_text "$template" ".id(\"transcript-bottom\")" "native transcript bottom anchor"
require_text "$template" "CommandApprovalCard" "native hosted-style command approval card"
require_text "$template" "Deny + remember" "native remembered command deny control"
require_text "$template" "Regex pattern" "native approval regex pattern control"
require_text "$template" "DecisionRequestCard" "native hosted-style decision card"
require_text "$template" "TextField(\"Other\", text: \$otherAnswer)" "native decision other input"
require_text "$template" "PendingTasksPanel" "native run task progress monitor"
require_text "$template" "taskStatus = try? container.decodeIfPresent(RunTaskStatus.self" "native run task status decoding"
require_text "$template" "preserveLiveTraceIfNeeded" "native live trace preservation during polling"
require_text "$template" "trace.hasVisibleLiveState" "native running trace visibility preservation"
require_text "$template" "Close queue" "native queue sheet close affordance"
require_text "$template" "Close terminal" "native terminal sheet close affordance"
require_text "$template" "Close diff" "native diff sheet close affordance"
require_text "$template" "Close models" "native models sheet close affordance"
require_text "$template" "ComposerPermissionsPicker(model: model)" "native unified permissions picker"
require_text "$template" "PermissionsToggleRow(title: \"Network access\"" "native network option in permissions menu"
require_text "$template" "PermissionsToggleRow(title: \"Web access\"" "native web option in permissions menu"
require_text "$template" "PermissionsToggleRow(title: \"Reflexive knowledge\"" "native self-knowledge option in permissions menu"
require_text "$template" "PermissionsToggleRow(title: \"Self-actuation\"" "native self-actuation option in permissions menu"
require_text "$template" "PermissionsPickerSection(title: \"Command execution\"" "native command execution in permissions menu"
require_text "$template" ".labelsHidden()" "native permission toggles align switches at trailing edge"
require_text "$template" "permissionControlLabel" "native concise security control label"
require_text "$template" "\"workspace-write\", \"read-only\"" "native security picker concrete write/read-only choices"
require_text "$template" "ComposerModelPopover" "native described model popover"
require_text "$template" "activeComposerModelDescription" "native model picker help description"
require_text "$template" "modelDisplayNameSegments" "native model picker title-cases model ids"
require_text "$template" "modelDisplayVersion" "native model picker preserves model version tags"
require_text "$template" "if model.installedModels.isEmpty || model.modelCatalog.isEmpty" "native model picker hydrates both installed models and catalog data"
require_text "$template" "Task { await model.loadModelData() }" "native model picker refreshes full model data when needed"
require_text "$template" "expandedPopoverMinHeight" "native model picker defines explicit expanded popover sizing"
require_text "$template" ".frame(minHeight: expandedPopoverMinHeight, alignment: .top)" "native model picker grows vertically when expanded"
require_text "$template" ".fixedSize(horizontal: false, vertical: true)" "native model picker reports full vertical ideal size"
require_text "$template" "composerComputeBudgetDisplayName" "native distinct compute budget labels"
require_text "$template" "case \"quick\": return \"Quick\"" "native compute quick label distinct from instant run mode"
require_text "$template" "ComposerModelPopover" "native model picker with effort controls"
require_text "$template" "title: \"Effort\"" "native simplified effort section"
require_text "$template" "GoalInlineBar" "native active goal tray"
require_text "$template" "startGoalFromPrompt" "native pursue-goal composer action"
require_text "$template" "runBackend(\"session-goal\"" "native session goal bridge usage"
if grep -q 'Toggle("Until complete"' "$template"; then
  printf '%s\n' "Native composer should use persistent goals instead of the legacy Until complete checkbox" >&2
  exit 1
fi
require_text "$template" "ComposerContextRing" "native context window ring"
require_text "$template" "ComposerContextRing(model: model)" "native model picker context ring icon"
require_text "$template" "activeContextWindowProgress" "native context ring progress"
require_text "$template" "activeContextWindowEstimatedTokens" "native context ring fill estimate"
require_text "$template" ".trim(from: 0, to: model.activeContextWindowProgress)" "native context ring fill stroke"
require_text "$template" ".frame(width: 14, height: 14)" "native smaller context ring"
if grep -q 'Default permissions' "$template"; then
  printf '%s\n' "Native security picker should not expose the vague Default permissions label" >&2
  exit 1
fi
if grep -q 'let permissionModes = \["default"' "$template"; then
  printf '%s\n' "Native security picker should not expose Runtime default as a selectable permission mode" >&2
  exit 1
fi
if grep -q 'Adaptive budget' "$template"; then
  printf '%s\n' "Native compute auto label should be Adaptive, not Adaptive budget" >&2
  exit 1
fi
if sed -n '/private func composerComputeBudgetDisplayName/,/private func composerEffortDisplayName/p' "$template" | grep -q 'return "Instant"'; then
  printf '%s\n' "Native compute budget labels should not use Instant from the run-mode menu" >&2
  exit 1
fi
if sed -n '/private struct ComposerModelPopover: View/,/private struct ComposerChoiceSection: View/p' "$template" | grep -q 'Effort and budget'; then
  printf '%s\n' "Native model picker should not repeat an Effort and budget heading" >&2
  exit 1
fi
if sed -n '/private struct ComposerContextRing: View/,/private struct ComposerModelMenu: View/p' "$template" | grep -q 'Text(model.activeContextWindowLabel)'; then
  printf '%s\n' "Native context window indicator should render as a compact ring, not a text badge" >&2
  exit 1
fi

require_text "$generated" "OpenProjectToolbarMenu" "rendered open target toolbar menu"
require_text "$generated" "Run next queued item in current thread" "rendered clear run-next tooltip"
require_text "$generated" "Open selected project in Finder, Terminal, or TextMate" "rendered clear open-project tooltip"
require_text "$generated" "Commit, push, or commit and push the selected project" "rendered clear commit tooltip"
require_text "$generated" "Open terminal panel for selected project" "rendered clear terminal tooltip"
require_text "$generated" "gitBranchTooltip" "rendered contextual branch tooltip"
require_text "$generated" "gitChangesTooltip" "rendered contextual diff tooltip"
require_text "$generated" "SessionAttentionStrip" "rendered approval and decision strip"
require_text "$generated" "RunTraceSummaryView" "rendered run trace summary"
require_text "$generated" "QueueTraySheet" "rendered queue tray"
require_text "$generated" "ModelQuickPanel" "rendered model shelf"
require_text "$generated" "PreferencesTabStrip" "rendered macOS-style preferences tab strip"
require_text "$generated" "SessionStatusPill" "rendered explicit sidebar status pills"
require_text "$generated" "SidebarOrganizeMenu(model: model)" "rendered sidebar organize menu"
require_text "$generated" "Filter threads" "rendered sidebar thread filter"
require_text "$generated" "ChronoSessionTreeRow" "rendered chronological sidebar rows"
require_text "$generated" "visibleProjectsForSidebar" "rendered sidebar organize filtering"
require_text "$generated" "sidebarSearchText" "rendered sidebar search state"
require_text "$generated" "SidebarModelButton(model: model)" "rendered sidebar footer model control"
require_text "$generated" "Open preferences" "rendered preferences tooltip"
require_text "$generated" "Select theme" "rendered theme tooltip"
require_text "$generated" "modelFooterTooltip" "rendered model shelf tooltip"
require_text "$generated" "SidebarRuntimeStatusLine(model: model)" "rendered single-line sidebar runtime status"
require_text "$generated" "StartupSplashView(model: model)" "rendered startup splash gate"
require_text "$generated" "startupSidebarReady" "rendered startup sidebar hydration gate"
require_text "$generated" "hydrateStartupSidebar" "rendered startup sidebar hydration"
require_text "$generated" "desktopPrefsFileURL()" "rendered launch prefs path helper"
require_text "$generated" "startupStateRootLooksUsable" "rendered startup state-root validation"
require_text "$generated" "persistStartupStateRootPreference" "rendered startup state-root persistence"
require_text "$generated" "NSApplication.shared.applicationIconImage" "rendered runtime app icon"
require_text "$generated" ".frame(width: 112, height: 112)" "rendered splash app icon size"
require_text "$generated" "private let sidebarColumnWidth: CGFloat = 280" "rendered sidebar explicit desktop width"
require_text "$generated" "HStack(spacing: 0)" "rendered root split-pane stack"
require_text "$generated" ".fixedSize(horizontal: true, vertical: false)" "rendered sidebar resists horizontal compression"
require_text "$generated" ".frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)" "rendered detail pane is horizontally compressible"
require_text "$generated" ".frame(width: columnWidth, alignment: .leading)" "rendered sidebar bounded internal width"
if grep -q 'NavigationSplitView' "$generated"; then
  printf '%s\n' "Rendered native root should not use NavigationSplitView for the main sidebar because it can restore a too-narrow split width" >&2
  exit 1
fi
if grep -q 'private struct StatusBar: View\|StatusBar(model: model)' "$generated"; then
  printf '%s\n' "Rendered native main window should not have a bottom status bar" >&2
  exit 1
fi
if grep -q 'Text("Installed models:' "$generated"; then
  printf '%s\n' "Rendered native sidebar footer should not stack installed model status text" >&2
  exit 1
fi
if sed -n '/private struct StartupSplashView: View/,/private struct ProjectPathToolbarItem: View/p' "$generated" | grep -q 'ProgressView'; then
  printf '%s\n' "Rendered startup splash should be icon-only without a spinner" >&2
  exit 1
fi
if grep -q 'FloatingIconButton(title: "Refresh", systemImage: "arrow.clockwise".*ToolbarItemGroup' "$generated"; then
  printf '%s\n' "Rendered native primary toolbar should not add a generic refresh icon; refresh belongs in sidebar/menu surfaces" >&2
  exit 1
fi
if grep -q 'FloatingIconButton(title: "New thread".*ToolbarItemGroup\|FloatingIconButton(title: "Add project".*ToolbarItemGroup\|FloatingIconButton(title: "Open hosted Artificer".*ToolbarItemGroup' "$generated"; then
  printf '%s\n' "Rendered native primary toolbar should stay hosted-style and not duplicate sidebar/app-menu actions" >&2
  exit 1
fi
python3 - "$generated" <<'PY'
import re
import sys

source = open(sys.argv[1], encoding="utf-8").read()
hydrate = re.search(r"func hydrateStartupSidebar\(\) async \{(?P<body>.*?)\n  \}", source, re.S)
if not hydrate:
    raise SystemExit("Rendered hydrateStartupSidebar body is missing")
hydrate_body = hydrate.group("body")
filesystem_index = hydrate_body.find("if loadStartupSidebarSnapshotFromFilesystem()")
cache_index = hydrate_body.find("if loadStartupSidebarCacheFromDisk()")
if filesystem_index == -1 or cache_index == -1:
    raise SystemExit("Rendered startup hydration is missing filesystem or cache fast-path checks")
if filesystem_index > cache_index:
    raise SystemExit("Rendered startup hydration must prefer the filesystem snapshot before the stale cache")
startup_root = re.search(r"private func startupStateRootURL\(\) -> URL \{(?P<body>.*?)\n  \}", source, re.S)
if not startup_root:
    raise SystemExit("Rendered startupStateRootURL body is missing")
startup_body = startup_root.group("body")
script_index = startup_body.find('if let script = Backend.scriptURL()')
xdg_index = startup_body.find('if let xdgStateHome = environment["XDG_STATE_HOME"]')
if script_index == -1 or xdg_index == -1:
    raise SystemExit("Rendered startupStateRootURL is missing backend-script or XDG probing")
if script_index > xdg_index:
    raise SystemExit("Rendered startupStateRootURL must prefer backend-resolved state roots before plain XDG probing")
preview_fn = re.search(r"var selectedSessionStreamingPreview: String\? \{(?P<body>.*?)\n  \}", source, re.S)
if not preview_fn:
    raise SystemExit("Rendered selectedSessionStreamingPreview is missing")
preview_body = preview_fn.group("body")
if 'if preview == "Thinking..."' not in preview_body:
    raise SystemExit("Rendered streaming preview should suppress generic Thinking placeholders")
for fn_name in ["shouldShowTranscriptFooter", "shouldShowFooterStatusLine", "shouldShowFooterStreamPreview"]:
    match = re.search(rf"var {fn_name}: Bool \{{(?P<body>.*?)\n  \}}", source, re.S)
    if not match:
        raise SystemExit(f"Rendered {fn_name} is missing")
    if 'case "running"' in match.group("body"):
        raise SystemExit(f"Rendered {fn_name} should not duplicate running-state copy inside the transcript")
PY
python3 - "$generated" <<'PY'
import re
import sys

source = open(sys.argv[1], encoding="utf-8").read()
match = re.search(r"ToolbarItemGroup\(placement: \.primaryAction\) \{(?P<body>.*?)\n      \}", source, re.S)
if not match:
    raise SystemExit("Rendered primary toolbar group is missing")
body = match.group("body")
for forbidden in [
    'FloatingIconButton(title: "Refresh"',
    'FloatingIconButton(title: "New thread"',
    'FloatingIconButton(title: "Add project"',
    'FloatingIconButton(title: "Open hosted Artificer"',
]:
    if forbidden in body:
        raise SystemExit("Rendered primary toolbar duplicates sidebar/app-menu action: " + forbidden)
for required in [
    "Run next queued item in current thread",
    "OpenProjectToolbarMenu(model: model)",
    "GitBranchToolbarMenu(model: model)",
    "CommitToolbarMenu(model: model)",
    "Open terminal panel for selected project",
    "GitChangesToolbarButton(model: model)",
]:
    if required not in body:
        raise SystemExit("Rendered primary toolbar is missing hosted-style action: " + required)
PY
require_text "$generated" "WorkspaceProjectMenu(model: model, project: project)" "rendered project row action menu"
require_text "$generated" "ProjectRenameSheet" "rendered project rename dialog"
require_text "$generated" "ProjectRemoveSheet" "rendered project remove dialog"
require_text "$generated" "DiffTextView" "rendered colorized diff view"
require_text "$generated" "WorkspaceDraftRow" "rendered workspace unsent draft row"
require_text "$generated" "Draft (unsent)" "rendered workspace draft label"
require_text "$generated" "sidebarDragProvider" "rendered sidebar drag source"
require_text "$generated" "Jump to latest message" "rendered transcript jump-to-latest affordance"
require_text "$generated" ".id(\"transcript-bottom\")" "rendered transcript bottom anchor"
require_text "$generated" "CommandApprovalCard" "rendered hosted-style command approval card"
require_text "$generated" "Deny + remember" "rendered remembered command deny control"
require_text "$generated" "DecisionRequestCard" "rendered hosted-style decision card"
require_text "$generated" "PendingTasksPanel" "rendered run task progress monitor"
require_text "$generated" "preserveLiveTraceIfNeeded" "rendered live trace preservation during polling"
require_text "$generated" "trace.hasVisibleLiveState" "rendered running trace visibility preservation"
require_text "$generated" "onDrop(of: [UTType.fileURL]" "rendered composer file drop handling"
require_text "$generated" "handleDroppedWorkspaceFolders" "rendered sidebar workspace drop handling"
require_text "$generated" "isWorkspaceDropTargeted" "rendered sidebar workspace drop highlight"
require_text "$generated" "ComposerPermissionsPicker(model: model)" "rendered unified permissions picker"
require_text "$generated" "PermissionsToggleRow(title: \"Network access\"" "rendered network option in permissions menu"
require_text "$generated" "PermissionsToggleRow(title: \"Web access\"" "rendered web option in permissions menu"
require_text "$generated" "PermissionsToggleRow(title: \"Reflexive knowledge\"" "rendered self-knowledge option in permissions menu"
require_text "$generated" "PermissionsToggleRow(title: \"Self-actuation\"" "rendered self-actuation option in permissions menu"
require_text "$generated" ".labelsHidden()" "rendered permission toggles align switches at trailing edge"
require_text "$generated" "permissionControlLabel" "rendered concise security control label"
require_text "$generated" "\"workspace-write\", \"read-only\"" "rendered security picker concrete write/read-only choices"
require_text "$generated" "ComposerModelPopover" "rendered described model popover"
require_text "$generated" "activeComposerModelDescription" "rendered model picker help description"
require_text "$generated" "modelDisplayNameSegments" "rendered model picker title-cases model ids"
require_text "$generated" "modelDisplayVersion" "rendered model picker preserves model version tags"
require_text "$generated" "if model.installedModels.isEmpty || model.modelCatalog.isEmpty" "rendered model picker hydrates both installed models and catalog data"
require_text "$generated" "Task { await model.loadModelData() }" "rendered model picker refreshes full model data when needed"
require_text "$generated" "expandedPopoverMinHeight" "rendered model picker defines explicit expanded popover sizing"
require_text "$generated" ".frame(minHeight: expandedPopoverMinHeight, alignment: .top)" "rendered model picker grows vertically when expanded"
require_text "$generated" ".fixedSize(horizontal: false, vertical: true)" "rendered model picker reports full vertical ideal size"
require_text "$generated" "composerComputeBudgetDisplayName" "rendered distinct compute budget labels"
require_text "$generated" "case \"quick\": return \"Quick\"" "rendered compute quick label distinct from instant run mode"
require_text "$generated" "ComposerModelPopover" "rendered model picker with effort controls"
require_text "$generated" "title: \"Effort\"" "rendered simplified effort section"
require_text "$generated" "GoalInlineBar" "rendered active goal tray"
require_text "$generated" "startGoalFromPrompt" "rendered pursue-goal composer action"
if grep -q 'Toggle("Until complete"' "$generated"; then
  printf '%s\n' "Rendered native composer should use persistent goals instead of the legacy Until complete checkbox" >&2
  exit 1
fi
require_text "$generated" "activeContextWindowProgress" "rendered context ring progress"
require_text "$generated" "activeContextWindowEstimatedTokens" "rendered context ring fill estimate"
require_text "$generated" "ComposerContextRing(model: model)" "rendered model picker context ring icon"
require_text "$generated" ".trim(from: 0, to: model.activeContextWindowProgress)" "rendered context ring fill stroke"
require_text "$generated" ".frame(width: 14, height: 14)" "rendered smaller context ring"
if grep -q 'Adaptive budget' "$generated"; then
  printf '%s\n' "Rendered native compute auto label should be Adaptive, not Adaptive budget" >&2
  exit 1
fi
if grep -q 'Default permissions' "$generated"; then
  printf '%s\n' "Rendered native security picker should not expose the vague Default permissions label" >&2
  exit 1
fi
if grep -q 'let permissionModes = \["default"' "$generated"; then
  printf '%s\n' "Rendered native security picker should not expose Runtime default as a selectable permission mode" >&2
  exit 1
fi
if sed -n '/private func composerComputeBudgetDisplayName/,/private func composerEffortDisplayName/p' "$generated" | grep -q 'return "Instant"'; then
  printf '%s\n' "Rendered native compute budget labels should not use Instant from the run-mode menu" >&2
  exit 1
fi
if sed -n '/private struct ComposerModelPopover: View/,/private struct ComposerChoiceSection: View/p' "$generated" | grep -q 'Effort and budget'; then
  printf '%s\n' "Rendered native model picker should not repeat an Effort and budget heading" >&2
  exit 1
fi
if sed -n '/private struct ComposerContextRing: View/,/private struct ComposerModelMenu: View/p' "$generated" | grep -q 'Text(model.activeContextWindowLabel)'; then
  printf '%s\n' "Rendered native context window indicator should render as a compact ring, not a text badge" >&2
  exit 1
fi

require_text "$backend" "git-status WORKSPACE_ID" "native git status bridge usage"
require_text "$backend" "queue-list WORKSPACE_ID CONVERSATION_ID" "native queue bridge usage"
require_text "$backend" "session-goal WORKSPACE_ID CONVERSATION_ID OP" "native session goal bridge usage"
require_text "$backend" "queue-reorder WORKSPACE_ID CONVERSATION_ID ITEM_IDS" "native queue reorder bridge usage"
require_text "$backend" "approval-answer WORKSPACE_ID CONVERSATION_ID DECISION SCOPE MATCH_MODE" "native approval match-mode bridge usage"
require_text "$backend" "command-rules-list WORKSPACE_ID" "native command approval rules bridge usage"
require_text "$backend" "command-rule-delete WORKSPACE_ID SCOPE INDEX" "native command approval rule deletion bridge usage"
require_text "$backend" "decision-answer WORKSPACE_ID CONVERSATION_ID" "native decision bridge usage"
require_text "$backend" "terminal-session-start WORKSPACE_ID" "native terminal bridge usage"
require_text "$backend" "terminal-session-input WORKSPACE_ID SESSION_ID INPUT" "native terminal input bridge usage"
require_text "$backend" "terminal-session-stop WORKSPACE_ID SESSION_ID" "native terminal stop bridge usage"
require_text "$backend" "open-project-target WORKSPACE_ID TARGET" "native open target bridge usage"
require_text "$backend" "organize_mode" "native persisted sidebar organize mode"
require_text "$backend" "organize_sort" "native persisted sidebar organize sort"
require_text "$backend" "organize_show" "native persisted sidebar organize show"
require_text "$backend" "workspace_order" "native persisted manual workspace order"
require_text "$backend" "conversation_order_by_workspace" "native persisted manual conversation order"
require_text "$backend" "draft-get WORKSPACE_ID" "native draft get bridge usage"
require_text "$backend" "draft-save WORKSPACE_ID DRAFT" "native draft save bridge usage"
require_text "$backend" "conversation-draft-save WORKSPACE_ID CONVERSATION_ID DRAFT" "native conversation draft save bridge usage"
require_text "$backend" "project-rename WORKSPACE_ID NAME" "native project rename bridge usage"
require_text "$backend" "project-delete WORKSPACE_ID" "native project delete bridge usage"

require_text "$repo_root/tools/release/common.sh" "CFBundleIconFile" "release bundle app icon metadata"
require_text "$repo_root/tools/release/common.sh" "assets/icons/macos/forge.icns" "release bundle app icon source"
require_text "$repo_root/tools/release/common.sh" "ArtificerIcon.icns" "release bundle app icon resource"

printf '%s\n' "native UI parity contract ok"
