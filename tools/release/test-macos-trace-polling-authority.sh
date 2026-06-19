#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()

required = [
    "guard incoming.hasActiveQueueState else { return false }",
    "var hasActiveQueueState: Bool",
    "queue.hasActiveWork",
    "var hasActiveWork: Bool",
    'case "queued", "dispatching", "running", "finalizing", "awaiting_approval", "awaiting_decision":',
    'queue.lastStatus == "awaiting_approval"',
    'queue.lastStatus == "awaiting_decision"',
    "if selectedSession.hasActiveQueueState {",
    "guard selectedSession.queue.pending > 0 else { return false }",
    "let sessionHasActiveWork = session.hasActiveQueueState",
]
for fragment in required:
    if fragment not in text:
        raise SystemExit(f"macOS trace polling authority missing fragment: {fragment}")

poll_start = text.find("  private var selectedSessionNeedsPolling")
if poll_start < 0:
    raise SystemExit("selectedSessionNeedsPolling is missing")
poll_end = text.find("  var startupPresentationReady", poll_start)
poll_block = text[poll_start:poll_end]
if 'if selectedSession.queue.running > 0 || selectedSession.queue.lastStatus == "running"' in poll_block:
    raise SystemExit("polling should route through hasActiveQueueState instead of open-coding running state")
if poll_block.find("guard selectedSession.queue.pending > 0 else { return false }") > poll_block.find("trace.activeStreamSession"):
    raise SystemExit("trace-only polling must be gated by pending queue work")

preserve_start = text.find("  private func shouldPreserveLiveTrace")
preserve_end = text.find("  private func mergeTrace", preserve_start)
preserve_block = text[preserve_start:preserve_end]
if "guard incoming.hasLiveTraceState else { return false }" in preserve_block:
    raise SystemExit("trace preservation must not use incoming trace-only state as authority")

running_start = text.find("  private func isSessionRunning")
running_end = text.find("  private func canonicalOrganizeMode", running_start)
running_block = text[running_start:running_end]
if "trace.events.contains" in running_block:
    raise SystemExit("running filters must not treat stale trace events as running authority")

pending_start = text.find("  private func reconcilePendingPrompts")
pending_end = text.find("  private func clearPendingPromptState", pending_start)
pending_block = text[pending_start:pending_end]
if "trace.events.contains" in pending_block:
    raise SystemExit("pending prompt reconciliation must not keep Thinking alive from stale trace events")
if "session.queue.lastStatus == \"running\"" in pending_block or "session.queue.running > 0" in pending_block:
    raise SystemExit("pending prompt reconciliation must use canonical active queue state")

ongoing_start = text.find("  var activeSessionHasOngoingWork")
ongoing_end = text.find("  var selectedSessionStreamingPreview", ongoing_start)
ongoing_block = text[ongoing_start:ongoing_end]
if "trace.events.contains" in ongoing_block:
    raise SystemExit("active work state must not use stale trace events as lifecycle authority")
if "selectedSession.hasActiveQueueState" not in ongoing_block:
    raise SystemExit("active work state must use canonical active queue state")

preview_start = text.find("  var selectedSessionStreamingPreview")
preview_end = text.find("  private var selectedSessionNeedsPolling", preview_start)
preview_block = text[preview_start:preview_end]
if "selectedSession.hasActiveQueueState" not in preview_block:
    raise SystemExit("streaming preview must be gated by active queue state")

print("ok macOS trace polling: canonical queue state gates live trace preservation and polling")
PY
