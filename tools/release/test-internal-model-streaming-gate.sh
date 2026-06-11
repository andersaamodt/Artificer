#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
model_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e1-model-routing-events.sh"

if ! grep -q 'ARTIFICER_USER_VISIBLE_MODEL_STREAM' "$model_file"; then
  printf '%s\n' "run_model must gate token streaming behind ARTIFICER_USER_VISIBLE_MODEL_STREAM" >&2
  exit 1
fi

if ! grep -q 'stream_output_file=""' "$model_file"; then
  printf '%s\n' "run_model should default to no token stream for internal model calls" >&2
  exit 1
fi

if ! grep -q 'if \[ "${ARTIFICER_USER_VISIBLE_MODEL_STREAM:-0}" = "1" \]; then' "$model_file"; then
  printf '%s\n' "run_model should only read ARTIFICER_STREAM_FILE inside the user-visible stream gate" >&2
  exit 1
fi

printf '%s\n' "ok internal model streaming is explicitly gated"
