#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

. "$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e2-workspace-history-patch.sh"

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-history-trace.XXXXXX")
cleanup() {
  rm -rf "$tmp_root"
}
trap cleanup EXIT INT HUP TERM

conv_dir="$tmp_root/conversation"
mkdir -p "$conv_dir/messages"

cat > "$conv_dir/messages/0001-user.txt" <<'EOF'
Reply with one friendly sentence explaining what you are.
EOF
cat > "$conv_dir/messages/0002-assistant.txt" <<'EOF'
Outcome: Delivered a cross-domain integrated reasoning decision synthesis for reply with one friendly sentence explaining what you are.
Decision: Selected a defensible primary route.
Fallback Path: Switch to the lower-risk path.
Verification Evidence: Internal runtime trace.
Assumptions and Alternatives: Internal assumptions.
Contradiction Check: Internal contradiction check.
Trap and Counterevidence Check: Internal trap check.
Cross-Domain Integration: Internal lens coverage.
Source Conflict Resolution: Internal source policy.
EOF
cat > "$conv_dir/messages/0003-user.txt" <<'EOF'
Reply with one friendly sentence explaining what you are.
EOF
cat > "$conv_dir/messages/0004-assistant.txt" <<'EOF'
I’m Artificer, a local AI workspace companion for conversation, coding, planning, creative work, and careful computer automation when you ask for it.
EOF
cat > "$conv_dir/messages/0005-user.txt" <<'EOF'
Tell me a five-part story.
EOF
cat > "$conv_dir/messages/0006-assistant.txt" <<'EOF'
timed out while waiting for ollama /api/generate
EOF

history=$(conversation_history "$conv_dir")

printf '%s\n' "$history" | grep -F "I’m Artificer" >/dev/null || {
  printf '%s\n' "conversation history should preserve normal assistant answers" >&2
  exit 1
}
if printf '%s\n' "$history" | grep -F "cross-domain integrated reasoning decision synthesis" >/dev/null; then
  printf '%s\n' "conversation history must not feed leaked operational trace text back into the model" >&2
  exit 1
fi
if printf '%s\n' "$history" | grep -F "Source Conflict Resolution:" >/dev/null; then
  printf '%s\n' "conversation history must suppress audit-heavy scaffold headings" >&2
  exit 1
fi
if printf '%s\n' "$history" | grep -F "/api/generate" >/dev/null; then
  printf '%s\n' "conversation history must suppress raw model transport errors" >&2
  exit 1
fi

user_count=$(printf '%s\n' "$history" | grep -c '^User:$' || true)
[ "$user_count" = "3" ] || {
  printf '%s\n' "conversation history should preserve user turns around suppressed trace messages" >&2
  exit 1
}

printf '%s\n' "ok conversation history: operational trace assistant turns are suppressed before model context"
