#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()

required = [
    "private func apiError(from result: CommandResult) -> APIErrorResponse?",
    'if apiError(from: result)?.error == "session not found"',
    "handleMissingSelectedSession(projectID: projectID, sessionID: sessionID)",
    "private func handleMissingSelectedSession(projectID: String, sessionID: String)",
    "sessionDetailsByKey.removeValue(forKey: key)",
    "pendingPromptMessagesBySessionKey.removeValue(forKey: key)",
    "pendingPromptStatusBySessionKey.removeValue(forKey: key)",
    "loadedSessions.removeAll { $0.id == sessionID }",
    "sessions.removeAll { $0.id == sessionID }",
    "selectedSessionID = nil",
    "selectedSession = nil",
    "cancelSelectedSessionPolling()",
    "seedSelectedSessionFromLoadedSummaries()",
    'statusMessage = "Thread no longer exists."',
]
for fragment in required:
    if fragment not in text:
        raise SystemExit(f"missing session recovery fragment missing: {fragment}")

load_start = text.find("  func loadSelectedSession(")
load_end = text.find("  func startWorkspaceDraft", load_start)
load_block = text[load_start:load_end]
decode_pos = load_block.find("guard let response = decode(SessionResponse.self, from: result) else")
recovery_pos = load_block.find('if apiError(from: result)?.error == "session not found"')
return_pos = load_block.find("      return", recovery_pos)
if decode_pos < 0 or recovery_pos < decode_pos or return_pos < recovery_pos:
    raise SystemExit("loadSelectedSession must recover missing session before returning from decode failure")

handler_start = text.find("  private func handleMissingSelectedSession")
handler_end = text.find("  func startWorkspaceDraft", handler_start)
handler_block = text[handler_start:handler_end]
if "statusMessage = \"Session loaded.\"" in handler_block:
    raise SystemExit("missing session recovery must not report a successful session load")

print("ok macOS missing session recovery: stale selected sessions clear locally and reseed from summaries")
PY
