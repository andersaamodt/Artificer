#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
backend="$root/scripts/artificer-native-backend.sh"
tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-native-data-root.XXXXXX")
trap 'rm -rf "$tmp_root"' EXIT HUP INT TERM

workspace_id=1775465960-26727-110858
state_root="$tmp_root/state"
workspace_dir="$state_root/artificer/workspaces/$workspace_id"
mkdir -p "$workspace_dir/conversations"
printf '%s\n' "Native Root Fixture" >"$workspace_dir/name"
printf '%s\n' "$root" >"$workspace_dir/path"

for index in 1 2 3; do
  conversation_id="177546596${index}-29222-12178${index}"
  conversation_dir="$workspace_dir/conversations/$conversation_id"
  mkdir -p "$conversation_dir/queue"
  printf '%s\n' "Thread $index" >"$conversation_dir/title"
  printf '%s\n' "model-$index" >"$conversation_dir/model"
  printf '%s\n' "$index" >"$conversation_dir/created"
  printf '%s\n' "$((index + 10))" >"$conversation_dir/updated"
done

projects_json=$(XDG_STATE_HOME="$state_root" "$backend" projects)
printf '%s\n' "$projects_json" | jq -e \
  --arg workspace_id "$workspace_id" \
  '.projects[] | select(.id == $workspace_id and .session_count == 3 and .path_exists == 1)' >/dev/null

sessions_json=$(XDG_STATE_HOME="$state_root" "$backend" sessions "$workspace_id")
printf '%s\n' "$sessions_json" | jq -e \
  '.sessions | length == 3 and all(.[]; (.workspace_id != null) and (.queue.pending == 0))' >/dev/null

grep -q 'ARTIFICER_DATA_ROOT=${ARTIFICER_DATA_ROOT:-${XDG_STATE_HOME:-"$home/.local/state"}/artificer}' "$backend" || {
  printf '%s\n' "native backend should default runtime client to the old Artificer data root" >&2
  exit 1
}

printf '%s\n' "ok native data root"
