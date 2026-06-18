#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

grep -q 'pick_workspace_path()' "$repo_root/hosted-web/cgi/lib/00-bootstrap.sh" || {
  printf '%s\n' "missing cross-platform workspace picker wrapper" >&2
  exit 1
}

grep -q 'pick_workspace_path_linux()' "$repo_root/hosted-web/cgi/lib/00-bootstrap.sh" || {
  printf '%s\n' "missing Linux workspace picker implementation" >&2
  exit 1
}

grep -q 'pick_ssh_pub_path()' "$repo_root/hosted-web/cgi/lib/00-bootstrap.sh" || {
  printf '%s\n' "missing cross-platform SSH public key picker wrapper" >&2
  exit 1
}

grep -q 'pick_ssh_pub_path_linux()' "$repo_root/hosted-web/cgi/lib/00-bootstrap.sh" || {
  printf '%s\n' "missing Linux SSH public key picker implementation" >&2
  exit 1
}

if grep -q 'pick_workspace_path_macos' "$repo_root/hosted-web/cgi/actions/pick_workspace.sh"; then
  printf '%s\n' "workspace action still calls macOS-only picker directly" >&2
  exit 1
fi

grep -q 'param "native_picker"' "$repo_root/hosted-web/cgi/actions/pick_workspace.sh" || {
  printf '%s\n' "workspace picker action should require explicit native_picker request" >&2
  exit 1
}

if grep -q 'pick_ssh_pub_path_macos\|SSH key picker is available on macOS only' "$repo_root/hosted-web/cgi/actions/git_choose_ssh_key.sh"; then
  printf '%s\n' "SSH key action still exposes a macOS-only picker path" >&2
  exit 1
fi

grep -q 'param "native_picker"' "$repo_root/hosted-web/cgi/actions/git_choose_ssh_key.sh" || {
  printf '%s\n' "SSH key picker action should require explicit native_picker request" >&2
  exit 1
}

grep -q 'pick_workspace", { native_picker: "1" }' "$repo_root/hosted-web/static/artificer-app-modules/07b-settings-and-actions-tail.js" || {
  printf '%s\n' "workspace browse UI should explicitly request the native picker" >&2
  exit 1
}

grep -q 'git_choose_ssh_key", { native_picker: "1" }' "$repo_root/hosted-web/static/artificer-app-modules/08-event-bindings-and-boot.js" || {
  printf '%s\n' "SSH key UI should explicitly request the native picker" >&2
  exit 1
}

printf '%s\n' "ok cross-platform picker contract"
