#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)

if [ "$(uname -s 2>/dev/null || printf unknown)" != "Darwin" ]; then
  printf '%s\n' "ok macOS native bundle layout: skipped on non-macOS host"
  exit 0
fi

if ! command -v swift >/dev/null 2>&1; then
  printf '%s\n' "swift is required for macOS native bundle layout test" >&2
  exit 1
fi

tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-macos-bundle-test.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT INT TERM

sh "$repo_root/tools/release/build-macos-app.sh" "$tmp_dir" >/dev/null

app_bundle="$tmp_dir/Artificer.app"
bundle_exec="$app_bundle/Contents/MacOS/Artificer"
info_plist="$app_bundle/Contents/Info.plist"
runtime_script="$app_bundle/Contents/Resources/artificer-app/scripts/artificer-native-backend.sh"
core_binary="$app_bundle/Contents/Resources/artificer-app/bin/artificer-core"
resource_bundle="$app_bundle/Contents/Resources/artificer-native_App.bundle"

[ -x "$bundle_exec" ] || {
  printf '%s\n' "missing macOS app executable: $bundle_exec" >&2
  exit 1
}

file "$bundle_exec" | grep 'Mach-O' >/dev/null 2>&1 || {
  printf '%s\n' "macOS app executable is not a native Mach-O binary: $bundle_exec" >&2
  exit 1
}

[ -x "$runtime_script" ] || {
  printf '%s\n' "missing bundled native backend script: $runtime_script" >&2
  exit 1
}

[ -x "$core_binary" ] || {
  printf '%s\n' "missing bundled compiled Artificer core: $core_binary" >&2
  exit 1
}

[ "$(/usr/libexec/PlistBuddy -c 'Print :WizardryAppEntry' "$info_plist" 2>/dev/null || printf '')" = "Resources/artificer-app" ] || {
  printf '%s\n' "missing or incorrect WizardryAppEntry in $info_plist" >&2
  exit 1
}

[ -f "$resource_bundle/app-icon.png" ] || {
  printf '%s\n' "missing Swift resource bundle app icon: $resource_bundle/app-icon.png" >&2
  exit 1
}

printf '%s\n' "ok macOS native bundle layout: native executable, compiled core, bundle entrypoint, resource bundle, and staged runtime are present"
