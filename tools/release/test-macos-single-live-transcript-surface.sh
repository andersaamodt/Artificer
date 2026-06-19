#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()
status_start = text.find("  var pendingPromptStatusForSelectedSession: String?")
preview_start = text.find("  var selectedSessionStreamingPreview: String?")
if status_start < 0:
    raise SystemExit("pendingPromptStatusForSelectedSession is missing")
if preview_start < 0:
    raise SystemExit("selectedSessionStreamingPreview is missing")

status_end = text.find("  private func messagesContainUserPrompt", status_start)
status_block = text[status_start:status_end]
if "if selectedSessionStreamingPreview != nil {" not in status_block:
    raise SystemExit("pending prompt status must be suppressed when a streaming preview is visible")
if "return nil" not in status_block.split("if selectedSessionStreamingPreview != nil {", 1)[1].split("}", 1)[0]:
    raise SystemExit("streaming-preview suppression must return nil")

detail_start = text.find("private struct SessionDetailView")
detail_end = text.find("private struct DetailHeader", detail_start)
detail_block = text[detail_start:detail_end]
if detail_block.find("pendingPromptStatusForSelectedSession") > detail_block.find("selectedSessionStreamingPreview"):
    raise SystemExit("pending prompt placeholder should remain before streaming preview in transcript order")

print("ok macOS live transcript surface: pending Thinking is suppressed once streaming preview appears")
PY
