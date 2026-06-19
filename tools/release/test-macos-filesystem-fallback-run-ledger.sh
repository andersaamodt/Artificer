#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()

queue_start = text.find("  private func queueStateFromFilesystem")
if queue_start < 0:
    raise SystemExit("macOS template missing queueStateFromFilesystem")
queue_end = text.find("  private func goalStateFromFilesystem", queue_start)
if queue_end < 0:
    raise SystemExit("macOS queue filesystem function boundary missing")
block = text[queue_start:queue_end]

required = [
    "if let ledgerQueue = runLedgerQueueStateFromFilesystem(conversationURL)",
    "run-ledger",
    "current.json",
    "legacyQueueStatus(fromRunStatus: status)",
    "semanticQueueProgressLabel(status: status, workOwner: workOwner)",
    'case "succeeded": return "done"',
    'case "running", "finalizing":',
]

for fragment in required:
    if fragment not in block:
        raise SystemExit(f"macOS filesystem queue fallback missing run-ledger fragment: {fragment}")

ledger_pos = block.find("runLedgerQueueStateFromFilesystem(conversationURL)")
legacy_pos = block.find('appendingPathComponent("queue", isDirectory: true)')
if ledger_pos < 0 or legacy_pos < 0 or ledger_pos > legacy_pos:
    raise SystemExit("macOS filesystem fallback must consult run-ledger before legacy queue files")

print("ok macOS filesystem fallback queue state prefers run-ledger over loose queue files")
PY
