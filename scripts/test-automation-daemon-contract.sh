#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
APP_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd -P)
TARGET="$APP_ROOT/scripts/artificer-automations.sh"

require_contains() {
  pattern=$1
  if ! rg -q "$pattern" "$TARGET"; then
    printf '%s\n' "missing expected pattern: $pattern" >&2
    exit 1
  fi
}

require_absent() {
  pattern=$1
  if rg -q "$pattern" "$TARGET"; then
    printf '%s\n' "unexpected pattern present: $pattern" >&2
    exit 1
  fi
}

require_contains 'automation_queue_targets_from_pending\(\)'
require_contains 'targets=\$\(automation_queue_targets_from_pending\)'
require_absent 'queue_targets_from_state_json\('
require_absent 'state_json=\$\(api_post_json "\$\(form_body action state level light cached 0\)"\)'
require_absent 'resident_tick_info=\$\(resident_agents_tick_kv\)'

printf '%s\n' 'automation daemon contract ok'
