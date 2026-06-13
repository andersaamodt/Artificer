#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
ROOT_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
. "$SCRIPT_DIR/common.sh"

out_dir=${1-"$ROOT_DIR/dist"}
if [ $# -eq 0 ]; then
  out_dir=$(artificer_dist_dir)
fi
version=$(artificer_version "$ROOT_DIR")
app_name="Artificer.app"

mkdir -p "$out_dir"
out_dir=$(CDPATH= cd -- "$out_dir" && pwd -P)
app_root="$out_dir/$app_name"
zip_path="$out_dir/artificer-$version-macos.zip"
artificer_build_native_macos_bundle "$ROOT_DIR" "$app_root"

rm -f "$zip_path"
(
  cd "$out_dir"
  ditto -c -k --sequesterRsrc --keepParent "$app_name" "$zip_path"
)
printf 'artifact=%s\n' "$zip_path"
printf 'app=%s\n' "$app_root"
