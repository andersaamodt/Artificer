#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
ROOT_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
. "$SCRIPT_DIR/common.sh"

if [ "$(uname -s 2>/dev/null || printf unknown)" != "Linux" ]; then
  printf '%s\n' "build-linux-app: Linux host is required" >&2
  exit 1
fi
for tool in meson ninja pkg-config cc cargo jq; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf '%s\n' "build-linux-app: $tool is required" >&2
    exit 1
  fi
done

out_dir=${1-"$ROOT_DIR/dist"}
if [ $# -eq 0 ]; then
  out_dir=$(artificer_dist_dir)
fi
version=$(artificer_version "$ROOT_DIR")
arch_raw=${ARTIFICER_TARGET_ARCH:-$(uname -m 2>/dev/null || printf unknown)}
case "$arch_raw" in
  x86_64|amd64) arch_slug="x86_64" ;;
  aarch64|arm64) arch_slug="arm64" ;;
  *)
    arch_slug=$(printf '%s' "$arch_raw" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9._-' '-')
    [ -n "$arch_slug" ] || arch_slug="unknown"
    ;;
esac

native_app_id=$(artificer_native_app_id "$ROOT_DIR")
native_app_name=$(artificer_native_app_name "$ROOT_DIR")
slug="artificer-$version-linux-native-$arch_slug"
generated_dir=$(artificer_native_linux_generated_dir)
build_dir="$(artificer_build_state_dir)/linux-build-release"

mkdir -p "$out_dir"
out_dir=$(CDPATH= cd -- "$out_dir" && pwd -P)
stage_dir="$out_dir/$slug"
archive="$out_dir/$slug.tar.gz"
runtime_dir="$stage_dir/share/artificer-app"

sh "$ROOT_DIR/scripts/render-native-desktop.sh" >/dev/null
rm -rf "$build_dir"
meson setup "$build_dir" "$generated_dir" >/dev/null
meson compile -C "$build_dir" >/dev/null

rm -rf "$stage_dir"
mkdir -p "$stage_dir/bin" "$stage_dir/share/applications" "$stage_dir/share/icons/hicolor/256x256/apps"
cp "$build_dir/$native_app_id" "$stage_dir/bin/$native_app_name"
chmod +x "$stage_dir/bin/$native_app_name"
artificer_stage_runtime "$ROOT_DIR" "$runtime_dir"
cp "$ROOT_DIR/assets/forge-icon.png" "$stage_dir/share/icons/hicolor/256x256/apps/artificer.png"

cat > "$stage_dir/share/applications/artificer.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$native_app_name
Exec=$native_app_name
Icon=artificer
Categories=Development;Utility;
Terminal=false
EOF

rm -f "$archive"
(
  cd "$out_dir"
  tar -czf "$archive" "$slug"
)
printf 'artifact=%s\n' "$archive"
printf 'app=%s\n' "$stage_dir"
