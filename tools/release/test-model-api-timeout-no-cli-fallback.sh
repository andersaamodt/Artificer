#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
model_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e1-model-routing-events.sh"

timeout_line=$(grep -n 'last_rc:-1.*124' "$model_file" | sed -n '1p' | cut -d: -f1)
fallback_line=$(grep -n 'ollama_bin=$(resolve_ollama_bin' "$model_file" | sed -n '1p' | cut -d: -f1)

case "$timeout_line" in
  ""|*[!0-9]*)
    printf '%s\n' "run_model should return immediately after an Ollama API timeout" >&2
    exit 1
    ;;
esac
case "$fallback_line" in
  ""|*[!0-9]*)
    printf '%s\n' "run_model CLI fallback location could not be found" >&2
    exit 1
    ;;
esac

if [ "$timeout_line" -ge "$fallback_line" ]; then
  printf '%s\n' "Ollama API timeout handling must occur before CLI fallback" >&2
  exit 1
fi

printf '%s\n' "ok model API timeout does not fall through to CLI fallback"
