#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

[ -f "$template" ] || {
  printf '%s\n' "missing native app template: $template" >&2
  exit 1
}

if ! awk '
  /private var latestTaskEvent: RunEvent\?/ { in_block = 1 }
  in_block && /taskStatus.hasTasks,/ { saw_has_tasks = 1 }
  in_block && /taskStatus.hasPendingWork \|\| \(event.status == "running" && session.hasActiveQueueState\) else/ { saw_running_gate = 1 }
  in_block && /return event/ { in_block = 0 }
  END { exit !(saw_has_tasks && saw_running_gate) }
' "$template"; then
  printf '%s\n' "native task progress panel must require real tasks and active queue authority for running traces" >&2
  exit 1
fi

if ! grep -q 'var hasTasks: Bool' "$template"; then
  printf '%s\n' "native RunTaskStatus must expose an explicit non-empty task invariant" >&2
  exit 1
fi

if ! grep -q 'hasTasks && (total > completed || tasks.contains { !$0.done })' "$template"; then
  printf '%s\n' "native pending-work calculation must not treat zero-task snapshots as pending work" >&2
  exit 1
fi

printf '%s\n' "ok native active work panel: zero-task run events do not render task progress"
