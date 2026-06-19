#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()

required = [
    "private func applyQueueState(_ queueState: QueueState, projectID: String, sessionID: String)",
    "func withQueue(_ nextQueue: QueueState) -> SessionSummary",
    "func withQueue(_ nextQueue: QueueState) -> SessionDetail",
    "enum TopLevelCodingKeys: String, CodingKey",
    'case progressLabel = "queue_progress_label"',
    "init(topLevelQueueResponseFrom decoder: Decoder)",
    "queueState = QueueState(topLevelQueueResponseFrom: decoder)",
    "applyQueueState(response.queueState, projectID: projectID, sessionID: sessionID)",
]

for fragment in required:
    if fragment not in text:
        raise SystemExit(f"macOS queue response state apply missing fragment: {fragment}")

for name in ["QueueItemsResponse", "QueueMutationResponse", "QueueCancelResponse", "QueueStopResponse"]:
    start = text.find(f"private struct {name}")
    if start < 0:
        raise SystemExit(f"missing {name}")
    end = text.find("\nprivate struct ", start + 1)
    block = text[start:end if end > 0 else len(text)]
    if "let queueState: QueueState" not in block:
        raise SystemExit(f"{name} should expose decoded queueState")

print("ok macOS queue responses apply semantic queue state immediately")
PY
