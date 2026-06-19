#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()
start = text.find("  private func createSessionForDraft")
if start < 0:
    raise SystemExit("draft session creation function is missing")
end = text.find("  private func draftTitle", start)
if end < 0:
    raise SystemExit("draft session creation function boundary is missing")
block = text[start:end]

needles = {
    "cache": "cacheSessionDetail(response.session)",
    "move": "movePendingPromptState(projectID: projectID, from: temporarySession.id, to: response.session.id, status: \"Sending message...\")",
    "select_id": "selectedSessionID = response.session.id",
    "select_detail": "selectedSession = response.session",
}
positions = {}
for key, needle in needles.items():
    pos = block.find(needle)
    if pos < 0:
        raise SystemExit(f"draft send path missing {needle}")
    positions[key] = pos

if not (positions["cache"] < positions["move"] < positions["select_id"] < positions["select_detail"]):
    raise SystemExit(
        "draft send must move optimistic pending prompt onto the created session before "
        "selecting/rendering that created session"
    )

print("ok macOS draft send optimistic order: pending prompt moves before created empty session renders")
PY
