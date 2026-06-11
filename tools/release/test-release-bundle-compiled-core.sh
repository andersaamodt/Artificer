#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

if ! command -v cargo >/dev/null 2>&1; then
  printf '%s\n' "cargo is required for release bundle compiled core test" >&2
  exit 1
fi

tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-release-core-test.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT INT TERM

sh "$repo_root/tools/release/build-release-bundle.sh" "$tmp_dir" >/dev/null

stage_dir=$(find "$tmp_dir" -mindepth 1 -maxdepth 1 -type d -name 'artificer-*' | head -n 1)
[ -n "$stage_dir" ] || {
  printf '%s\n' "release bundle stage directory was not created" >&2
  exit 1
}

core_binary="$stage_dir/bin/artificer-core"
[ -x "$core_binary" ] || {
  printf '%s\n' "release bundle missing compiled artificer-core: $core_binary" >&2
  exit 1
}

"$core_binary" status | grep '"runtime":"theurgy-rust"' >/dev/null || {
  printf '%s\n' "bundled artificer-core did not run" >&2
  exit 1
}

printf '%s\n' "ok release bundle compiled core: staged portable artifact includes runnable artificer-core"
