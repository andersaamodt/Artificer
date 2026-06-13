#!/bin/sh
set -eu

artificer_state_dir() {
  printf '%s\n' "${ARTIFICER_STATE_ROOT:-${XDG_STATE_HOME:-$HOME/.local/state}/artificer}"
}

artificer_build_state_dir() {
  printf '%s\n' "${ARTIFICER_BUILD_STATE_ROOT:-${XDG_STATE_HOME:-$HOME/.local/state}/artificer}"
}

artificer_cargo_target_dir() {
  printf '%s\n' "$(artificer_build_state_dir)/cargo-target"
}

artificer_core_binary_path() {
  profile=${1-debug}
  printf '%s\n' "$(artificer_cargo_target_dir)/$profile/artificer-core"
}

artificer_dist_dir() {
  printf '%s\n' "$(artificer_build_state_dir)/dist"
}

artificer_repo_root() {
  if [ -n "${ARTIFICER_REPO_ROOT:-}" ]; then
    printf '%s\n' "$ARTIFICER_REPO_ROOT"
    return
  fi
  if [ -n "${ROOT_DIR:-}" ]; then
    printf '%s\n' "$ROOT_DIR"
    return
  fi
  if [ -n "${APP_ROOT:-}" ]; then
    printf '%s\n' "$APP_ROOT"
    return
  fi
  if [ -n "${project_dir:-}" ]; then
    printf '%s\n' "$project_dir"
    return
  fi
  printf '%s\n' "$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)"
}

artificer_native_macos_package_dir() {
  printf '%s\n' "${ARTIFICER_NATIVE_MACOS_PACKAGE_DIR:-$(artificer_repo_root)/generated/macos}"
}

artificer_native_macos_build_dir() {
  printf '%s\n' "${ARTIFICER_NATIVE_MACOS_BUILD_DIR:-$(artificer_build_state_dir)/native-macos-swift}"
}
