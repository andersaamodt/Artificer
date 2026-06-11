#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

builder="$repo_root/tools/release/build-linux-app.sh"
release_builder="$repo_root/tools/release/build-release-artifacts.sh"
template="$repo_root/templates/linux/main.c.template"

[ -x "$builder" ] || {
  printf '%s\n' "Linux native artifact builder is missing or not executable: $builder" >&2
  exit 1
}

grep -q 'build-linux-app.sh' "$release_builder" || {
  printf '%s\n' "release artifact builder does not produce the Linux native app artifact" >&2
  exit 1
}

grep -q '/proc/self/exe' "$template" || {
  printf '%s\n' "Linux native template does not resolve packaged runtime relative to the executable" >&2
  exit 1
}

grep -q 'share", "artificer-app", "scripts", "artificer-native-backend.sh"' "$template" || {
  printf '%s\n' "Linux native template does not look for the staged Artificer runtime" >&2
  exit 1
}

if [ "$(uname -s 2>/dev/null || printf unknown)" != "Linux" ]; then
  printf '%s\n' "ok Linux native artifact contract: static checks passed; build skipped on non-Linux host"
  exit 0
fi

for tool in meson ninja pkg-config cc cargo jq; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf '%s\n' "ok Linux native artifact contract: static checks passed; build skipped because $tool is unavailable"
    exit 0
  fi
done

if ! pkg-config --exists gtk4; then
  printf '%s\n' "ok Linux native artifact contract: static checks passed; build skipped because gtk4 is unavailable"
  exit 0
fi

tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-linux-artifact-test.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT INT TERM

"$builder" "$tmp_dir" >/dev/null
stage_dir=$(find "$tmp_dir" -mindepth 1 -maxdepth 1 -type d -name 'artificer-*-linux-native-*' | head -n 1)
[ -n "$stage_dir" ] || {
  printf '%s\n' "Linux native artifact stage directory was not created" >&2
  exit 1
}

[ -x "$stage_dir/bin/Artificer" ] || {
  printf '%s\n' "Linux native artifact missing app executable" >&2
  exit 1
}

[ -x "$stage_dir/share/artificer-app/bin/artificer-core" ] || {
  printf '%s\n' "Linux native artifact missing compiled Artificer core" >&2
  exit 1
}

[ -x "$stage_dir/share/artificer-app/scripts/artificer-native-backend.sh" ] || {
  printf '%s\n' "Linux native artifact missing backend bridge" >&2
  exit 1
}

printf '%s\n' "ok Linux native artifact contract: native executable and compiled runtime are staged"
