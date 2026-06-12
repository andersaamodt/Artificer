#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
app_js="$repo_root/hosted-web/static/artificer-app.js"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

python3 - "$app_js" <<'PY'
import re
import sys

path = sys.argv[1]
text = open(path, "r", encoding="utf-8").read()

submit_match = re.search(r"function submitDecisionRequest\(\)\s*\{", text)
if not submit_match:
    print("submitDecisionRequest function not found", file=sys.stderr)
    raise SystemExit(1)

start = submit_match.end()
depth = 1
i = start
while i < len(text) and depth > 0:
    ch = text[i]
    if ch == "{":
        depth += 1
    elif ch == "}":
        depth -= 1
    i += 1
body = text[start:i - 1]

required = [
    "startQueueResumeWatch(",
    "resumeConversationQueueNow(",
    "queueWorkerActive = false",
    "Decision was accepted, but no continuation run was queued."
]
for needle in required:
    if needle not in body:
        print(f"submitDecisionRequest missing required continuation guard: {needle}", file=sys.stderr)
        raise SystemExit(1)

if "kickQueueWorker();" not in body:
    print("submitDecisionRequest missing queue-worker fallback", file=sys.stderr)
    raise SystemExit(1)
PY

printf '%s\n' "ok decision-answer queue resume contract: decision answers guard queued continuation and invoke shared resume flow"
