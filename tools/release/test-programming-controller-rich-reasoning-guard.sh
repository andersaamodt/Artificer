#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
run_part="$repo_root/hosted-web/cgi/actions/run_parts/run-part-003.sh"

awk '
  /if \[ "\$rich_reasoning_prompt" = "1" \]; then/ {
    in_rich_block = 1
  }
  in_rich_block && /programmer_review_max_rounds=0/ {
    saw_rich_demote = 1
  }
  saw_rich_demote && /\[ "\$run_mode" = "programming" \]/ && /\[ "\$compute_budget" = "until-complete" \]/ && /prompt_requires_code_implementation/ {
    saw_programming_guard = 1
  }
  saw_programming_guard && /quick_mode=0/ {
    saw_quick_restore = 1
  }
  /Rich reasoning fail-safe active/ {
    if (!saw_quick_restore) {
      exit 2
    }
  }
  END {
    if (!saw_rich_demote || !saw_programming_guard || !saw_quick_restore) {
      exit 1
    }
  }
' "$run_part" || {
  printf '%s\n' "programming until-complete runs must override rich-reasoning quick-mode demotion before fail-safe emission" >&2
  exit 1
}

printf '%s\n' "ok programming controller rich-reasoning guard preserves until-complete agent execution"
