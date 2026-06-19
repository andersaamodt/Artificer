#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
helper_file="$repo_root/hosted-web/cgi/lib/runtime/40a-core-queue.sh"

python3 - "$repo_root" "$helper_file" <<'PY'
import os
import sys

repo_root, helper_file = sys.argv[1], sys.argv[2]
helper = open(helper_file, encoding="utf-8").read()

required_helper = [
    "queue_response_fields_for_conversation()",
    "run_ledger_projection_kv_for_conversation",
    "run_ledger_status_is_terminal()",
    '"queue_work_owner":"%s"',
    '"queue_progress_label":"%s"',
    'queued|dispatching|running|finalizing)',
    'if run_ledger_status_is_terminal "$status_value"; then',
    'live_phase_label=""',
]
for fragment in required_helper:
    if fragment not in helper:
        raise SystemExit(f"queue response helper missing fragment: {fragment}")

actions = [
    "approval_answer.sh",
    "assay_clear_lifecycle_requests.sh",
    "assay_inject_approval_request.sh",
    "assay_inject_decision_request.sh",
    "decision_answer.sh",
    "queue_cancel.sh",
    "queue_enqueue.sh",
    "queue_finish.sh",
    "queue_list.sh",
    "queue_reorder.sh",
    "queue_steer.sh",
    "queue_stop.sh",
    "queue_take.sh",
    "queue_update.sh",
    "session_goal.sh",
]

for name in actions:
    path = os.path.join(repo_root, "hosted-web", "cgi", "actions", name)
    text = open(path, encoding="utf-8").read()
    if "queue_response_fields_for_conversation" not in text:
        raise SystemExit(f"{name} should use canonical semantic queue response fields")
    if '"queue_pending":%s,"queue_running":%s,"queue_done":%s,"queue_first_id"' in text:
        raise SystemExit(f"{name} still hand-rolls legacy-only queue response fields")

control_plane = open(os.path.join(repo_root, "hosted-web", "cgi", "actions", "control_plane_sessions.sh"), encoding="utf-8").read()
for fragment in ['data.get("queue_work_owner", "")', 'data.get("queue_progress_label", "")', '"queue_work_owner":"%s","queue_progress_label":"%s"']:
    if fragment not in control_plane:
        raise SystemExit(f"control_plane_sessions missing queue semantic passthrough: {fragment}")

print("ok queue responses use canonical semantic queue fields")
PY
