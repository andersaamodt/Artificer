#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

. "$repo_root/hosted-web/cgi/lib/runtime/40k-governed-work.sh"

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-governed-verification-audit.XXXXXX")
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

record_dir="$tmp_root/record"
mkdir -p "$record_dir"
printf '%s\n' "programming" > "$record_dir/run-mode.txt"
cat > "$record_dir/request.txt" <<'EOF'
Pursue this active Artificer goal:
Get Artificer to make Good Citizen from the provided spec correctly.

Current verifier falsifier to address next: `sh scripts/verify-runtime-shell.sh` fails with `missing generated Android runtime store`. Repair the existing generated runtime shell/source pipeline, then run the verifier.
EOF

reason=$(governed_work_done_gate_reason "$record_dir" "DONE" "DONE")
if [ -n "$reason" ]; then
  printf '%s\n' "active-goal verifier repair should be accepted as a programming verification audit, got: $reason" >&2
  exit 1
fi

cat > "$record_dir/request.txt" <<'EOF'
Create the whole mobile app from scratch and verify it against the spec.
EOF

reason=$(governed_work_done_gate_reason "$record_dir" "DONE" "DONE")
if [ "$reason" != "design phase has not been recorded" ]; then
  printf '%s\n' "implementation requests should still require staged governed phases, got: $reason" >&2
  exit 1
fi

printf '%s\n' "ok governed verification-audit gate preserves programming verifier repairs without weakening implementation gates"
