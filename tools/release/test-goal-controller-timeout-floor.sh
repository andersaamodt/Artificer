#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd -P)
loop_file="$repo_root/hosted-web/cgi/actions/run_parts/run-part-004-modules/10-runtime-and-finalization.sh"
programming_summary_file="$repo_root/hosted-web/cgi/lib/reasoning/30b-programming-branching.sh"
queue_file="$repo_root/hosted-web/cgi/lib/runtime/40a-core-queue.sh"

awk '
  /if printf '\''%s'\'' "\$augmented_user_prompt" \| grep -q '\''\^Pursue this active Artificer goal:'\''; then/ {
    in_goal_timeout_block = 1
  }
  in_goal_timeout_block && /controller_timeout_fallback=180/ {
    saw_fallback = 1
  }
  in_goal_timeout_block && /controller_timeout_reserve=30/ {
    saw_reserve = 1
  }
  in_goal_timeout_block && /controller_timeout_min=45/ {
    saw_min = 1
  }
  in_goal_timeout_block && /fi/ && saw_fallback && saw_reserve && saw_min {
    saw_goal_timeout_block = 1
  }
  saw_goal_timeout_block && /programming_quick_bounded_run/ {
    saw_quick_after_goal_timeout = 1
    exit
  }
  END {
    if (!saw_goal_timeout_block || !saw_quick_after_goal_timeout) {
      exit 1
    }
  }
' "$loop_file" || {
  printf '%s\n' "active goal continuations must get a long controller timeout floor before quick-slice reductions are applied" >&2
  exit 1
}

awk '
  /Active goal round remained incomplete but produced command-backed evidence/ {
    saw_stream = 1
  }
  /run_command_success_total/ && /\-gt 0/ {
    saw_command_gate = 1
  }
  /queue_status_from_run="done"/ && saw_command_gate {
    saw_done = 1
  }
  END {
    if (!saw_stream || !saw_command_gate || !saw_done) {
      exit 1
    }
  }
' "$loop_file" || {
  printf '%s\n' "incomplete active goal rounds with command-backed evidence must finish as done so the goal can continue" >&2
  exit 1
}

printf '%s\n' "ok active goal controller timeout floor is enforced"

grep -q 'broader goal remains active and needs the next concrete implementation or evidence step' "$programming_summary_file" || {
  printf '%s\n' "active goal verification summaries must not say the final check path failed when current-frontier verification passed" >&2
  exit 1
}

grep -q 'external evidence frontier' "$programming_summary_file" || {
  printf '%s\n' "active goal terminal blocker finals must avoid truncated internal prompt text" >&2
  exit 1
}

grep -q 'repeating verification-only checks' "$programming_summary_file" || {
  printf '%s\n' "active goal next-action fallback must push concrete progress instead of another verification-only round" >&2
  exit 1
}

grep -q 'completion criteria' "$programming_summary_file" || {
  printf '%s\n' "next-action sanitizer must reject orphaned plan headings" >&2
  exit 1
}

grep -q 'Do not run another verification-only round' "$queue_file" || {
  printf '%s\n' "active goal continuation prompts must forbid repeated no-op verification rounds" >&2
  exit 1
}

grep -q 'Active native-mobile verifier repair fast path active: starting from runtime-shell regeneration' "$loop_file" || {
  printf '%s\n' "active native-mobile continuations with missing runtime-shell evidence must start at the renderer repair frontier" >&2
  exit 1
}

grep -q 'native_mobile_full_app_route=1' "$loop_file" || {
  printf '%s\n' "active native-mobile continuations must infer full-app routing from workspace source state when prompt wording is stale" >&2
  exit 1
}

grep -q 'commit a precise blocker report' "$queue_file" || {
  printf '%s\n' "active goal continuation prompts must allow committed blocker reports when no implementation step remains" >&2
  exit 1
}

grep -q 'active goal continuation' "$loop_file" || {
  printf '%s\n' "required-input decision gate must recognize active goal continuations" >&2
  exit 1
}

grep -q 'collecting and verifying current native-mobile external evidence blocker' "$loop_file" || {
  printf '%s\n' "terminal native-mobile active goals must collect and verify blocker evidence instead of using a stale verifier-only seed" >&2
  exit 1
}

grep -q 'terminal native-mobile goal frontier detected; routing directly to fresh blocker evidence collection and verification' "$loop_file" || {
  printf '%s\n' "terminal native-mobile active goals must route to fresh blocker evidence collection before assembling a slow controller call" >&2
  exit 1
}

grep -q 'Terminal native-mobile active goal fast path active: starting from fresh blocker evidence collection and verification' "$loop_file" || {
  printf '%s\n' "terminal native-mobile active goals must start at fresh blocker evidence collection before the first controller iteration" >&2
  exit 1
}

grep -q 'Collect and verify native-mobile external evidence blocker' "$loop_file" || {
  printf '%s\n' "terminal native-mobile active goal seed must name the external evidence blocker frontier" >&2
  exit 1
}

grep -q 'sh scripts/collect-device-smoke.sh' "$loop_file" || {
  printf '%s\n' "terminal native-mobile active goal seed must collect fresh device-smoke evidence before verification" >&2
  exit 1
}

grep -q 'sh scripts/collect-release-readiness.sh' "$loop_file" || {
  printf '%s\n' "terminal native-mobile active goal seed must collect fresh release-readiness evidence before verification" >&2
  exit 1
}

grep -q 'terminal-native-mobile-blocker-verification' "$loop_file" || {
  printf '%s\n' "terminal native-mobile active goal verification must mark governed phases before DONE" >&2
  exit 1
}

awk '
  /Collect and verify native-mobile external evidence blocker/ {
    in_terminal_seed = 1
  }
  in_terminal_seed && /active_goal_blocker_report_final=1/ {
    saw_terminal_seed_flag = 1
    exit
  }
  END {
    if (!saw_terminal_seed_flag) exit 1
  }
' "$loop_file" || {
  printf '%s\n' "terminal native-mobile blocker verification finals must bypass generic final normalizers" >&2
  exit 1
}

grep -q 'avoid awaiting_decision pause' "$loop_file" || {
  printf '%s\n' "active goal continuations must not pause on generic missing-input decisions" >&2
  exit 1
}

grep -q 'docs/artificer-goal-blockers.md' "$loop_file" || {
  printf '%s\n' "active goal no-op fallback must write a committed blocker report" >&2
  exit 1
}

grep -q 'Exact Current External Evidence' "$loop_file" || {
  printf '%s\n' "active goal blocker reports must include exact toolchain and release evidence when evidence files exist" >&2
  exit 1
}

grep -q 'Record Artificer goal blockers' "$loop_file" || {
  printf '%s\n' "active goal no-op fallback must commit the blocker report through the project git workflow" >&2
  exit 1
}

grep -q 'active_goal_blocker_report_final=1' "$loop_file" || {
  printf '%s\n' "active goal blocker report finals must be marked to prevent stale seeded finals" >&2
  exit 1
}

grep -q 'active_goal_blocker_report_final:-0.*-ne 1' "$loop_file" || {
  printf '%s\n' "active goal blocker report finals must bypass generic programming concise-final normalization" >&2
  exit 1
}

grep -q 'scenario_depth_output_required.*active_goal_blocker_report_final:-0.*-ne 1' "$loop_file" || {
  printf '%s\n' "active goal blocker report finals must bypass scenario-depth audit text normalization" >&2
  exit 1
}

grep -q 'Active goal blocker final repaired after downstream normalizers removed the assistant message' "$loop_file" || {
  printf '%s\n' "active goal blocker finals must restore humane output if downstream gates strip the assistant message" >&2
  exit 1
}
