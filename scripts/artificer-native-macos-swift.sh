#!/bin/sh
set -eu
PATH=/usr/bin:/bin:/usr/sbin:/sbin${PATH:+:$PATH}

script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
# shellcheck source=/dev/null
. "$script_dir/artificer-paths.sh"

usage() {
  cat <<'EOF'
Usage: artificer-native-macos-swift.sh ACTION [SWIFT_ARGS...]

Actions:
  build [ARGS...]        Run `swift build` for generated/macos using an external scratch path.
  run [ARGS...]          Run `swift run` for generated/macos using an external scratch path.
  test [ARGS...]         Run `swift test` for generated/macos using an external scratch path.
  print-paths            Print the package path and external scratch path.
EOF
}

action=${1-}
if [ -z "$action" ]; then
  usage >&2
  exit 2
fi
shift || true

package_dir=$(artificer_native_macos_package_dir)
scratch_dir=$(artificer_native_macos_build_dir)
mkdir -p "$scratch_dir"

case "$action" in
  build|run|test)
    exec swift "$action" --package-path "$package_dir" --scratch-path "$scratch_dir" "$@"
    ;;
  print-paths)
    printf '%s\n' "package_dir=$package_dir"
    printf '%s\n' "scratch_dir=$scratch_dir"
    ;;
  --help|-h|help)
    usage
    ;;
  *)
    printf '%s\n' "artificer-native-macos-swift: unsupported action: $action" >&2
    usage >&2
    exit 2
    ;;
esac
