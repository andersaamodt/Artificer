#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
patch_file="$repo_root/hosted-web/cgi/lib/runtime/intelligence_core/40e2-workspace-history-patch.sh"

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

canonicalize_controller_output() {
  printf '%s\n' "$1" | perl -CS -pe 's/\r//g'
}

extract_section() {
  section_name=$1
  text=$2
  printf '%s\n' "$text" | awk -v wanted="$section_name" '
    BEGIN { capture = 0 }
    $0 == wanted ":" { capture = 1; next }
    capture && $0 ~ /^[A-Z][A-Z_ ]*:[[:space:]]*$/ { exit }
    capture { print }
  '
}

extract_command_lines() {
  :
}

fallback_readonly_commands_for_mode() {
  :
}

. "$patch_file"

recovered=$(recover_controller_output 'timed out while waiting for ollama /api/generate' IMPLEMENT 'Implement the next slice.' '0.62' 'Goal:
- Implement the next slice.')

patch_section=$(extract_patch_section "$recovered")
patch_section=$(trim "$patch_section")

if [ -n "$patch_section" ] && [ "$patch_section" != "NONE" ]; then
  printf '%s\n' "malformed controller recovery should not synthesize a patch from transport-error text" >&2
  printf '%s\n' "$recovered" >&2
  exit 1
fi

printf '%s\n' "ok malformed controller recovery does not invent phantom patches"
