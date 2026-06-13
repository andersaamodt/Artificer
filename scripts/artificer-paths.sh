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
