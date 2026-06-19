#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"
goal_action="$repo_root/hosted-web/cgi/actions/session_goal.sh"

python3 - "$template" "$goal_action" <<'PY'
import sys

template = open(sys.argv[1], encoding="utf-8").read()
goal_action = open(sys.argv[2], encoding="utf-8").read()

required_template_fragments = [
    'let progressLabel: String',
    'case progressLabel = "progress_label"',
    'progressLabel = (try? container.decode(String.self, forKey: .progressLabel)) ?? ""',
    'if !session.queue.progressLabel.isEmpty { return session.queue.progressLabel }',
    'if !session.queue.progressLabel.isEmpty {',
    'case queueProgressLabel = "queue_progress_label"',
    'progressLabel: response.queueProgressLabel',
    'case queueWorkOwner = "queue_work_owner"',
    'enum CanonicalTopLevelCodingKeys: String, CodingKey',
    'case workOwner = "work_owner"',
    'case progressLabel = "progress_label"',
    'canonicalContainer?.decode(String.self, forKey: .workOwner)',
    'canonicalContainer?.decode(String.self, forKey: .progressLabel)',
]

for fragment in required_template_fragments:
    if fragment not in template:
        raise SystemExit(f"macOS template missing semantic queue progress fragment: {fragment}")

if 'if session.queue.running > 0 { return "Running" }' in template:
    raise SystemExit("sidebar status pill should not regress to generic Running over semantic progress labels")

required_goal_fragments = [
    'queue_fields_json=$(queue_response_fields_for_conversation "$conv_dir")',
    'printf \'{"success":true,"goal":%s,%s}\\n\'',
]

for fragment in required_goal_fragments:
    if fragment not in goal_action:
        raise SystemExit(f"session_goal response missing semantic queue progress fragment: {fragment}")

print("ok macOS semantic queue progress: UI model preserves backend progress labels")
PY
