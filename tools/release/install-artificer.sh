#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
ROOT_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
. "$SCRIPT_DIR/common.sh"

root=$ROOT_DIR
home_dir=$HOME
scope=auto
app_dir=''
install_root=''
retire_duplicates=0

usage() {
  cat <<'USAGE'
Usage: install-artificer [--root ROOT_DIR] [--home HOME_DIR] [--system|--user] [--app-dir APP_PATH] [--install-root DIR] [--retire-duplicates]

Installs a standalone Artificer runtime and launcher.

Defaults:
  - runtime payload: ~/.local/share/artificer/app
  - command shim: ~/.local/bin/artificer
  - macOS app bundle: /Applications/Artificer.app (falls back to ~/Applications)
  - Linux desktop entry: ~/.local/share/applications/artificer.desktop

Options:
  --retire-duplicates  Move non-running duplicate Artificer.app bundles aside after install
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --help|--usage|-h)
      usage
      exit 0
      ;;
    --root)
      root=${2-}
      [ -n "$root" ] || exit 2
      shift 2
      ;;
    --home)
      home_dir=${2-}
      [ -n "$home_dir" ] || exit 2
      shift 2
      ;;
    --system)
      scope=system
      shift
      ;;
    --user)
      scope=user
      shift
      ;;
    --app-dir)
      app_dir=${2-}
      [ -n "$app_dir" ] || exit 2
      shift 2
      ;;
    --install-root)
      install_root=${2-}
      [ -n "$install_root" ] || exit 2
      shift 2
      ;;
    --retire-duplicates)
      retire_duplicates=1
      shift
      ;;
    *)
      printf '%s\n' "install-artificer: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

version=$(artificer_version "$root")
[ -n "$install_root" ] || install_root="$home_dir/.local/share/artificer/app"
bin_dir="$home_dir/.local/bin"
config_dir="$home_dir/.config/artificer"
shim="$bin_dir/artificer"
root_file="$config_dir/install-root"
version_file="$config_dir/version"

mkdir -p "$bin_dir" "$config_dir"
wizardry_dir=$(ensure_wizardry_installed "$home_dir")
artificer_stage_runtime "$root" "$install_root"
printf '%s\n' "$install_root" > "$root_file"
printf '%s\n' "$version" > "$version_file"

cat > "$shim" <<SHIM
#!/bin/sh
set -eu
exec "$install_root/artificer" "\$@"
SHIM
chmod +x "$shim"

install_macos_bundle() {
  target=$1
  stage_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-install-macos.XXXXXX")
  trap 'rm -rf "$stage_dir"' EXIT HUP INT TERM
  staged_bundle="$stage_dir/Artificer.app"
  artificer_build_native_macos_bundle "$root" "$staged_bundle"
  if artificer_install_macos_bundle_atomically "$staged_bundle" "$target"; then
    :
  else
    status=$?
    rm -rf "$stage_dir"
    trap - EXIT HUP INT TERM
    if [ "$status" -eq 65 ]; then
      printf '%s\n' "install-artificer: refusing to replace the existing macOS app because the newly built bundle failed launch-policy validation" >&2
    elif [ "$status" -eq 66 ]; then
      printf '%s\n' "install-artificer: refusing to install the macOS app because the newly built bundle failed launch-policy validation" >&2
    fi
    return "$status"
  fi
  rm -rf "$stage_dir"
  trap - EXIT HUP INT TERM
}

canonical_dir_if_present() {
  path_value=${1-}
  if [ -d "$path_value" ]; then
    CDPATH= cd -- "$path_value" 2>/dev/null && pwd -P
    return 0
  fi
  return 1
}

warn_if_other_macos_artificer_is_running() {
  target_bundle=${1-}
  target_macos_dir=$(canonical_dir_if_present "$target_bundle/Contents/MacOS" 2>/dev/null || printf '%s' "$target_bundle/Contents/MacOS")
  ps -axo pid=,command= 2>/dev/null | awk -v target_macos_dir="$target_macos_dir" '
    /Artificer\.app\/Contents\/MacOS\// {
      pid=$1
      command=$0
      sub(/^[[:space:]]*[0-9]+[[:space:]]+/, "", command)
      if (command ~ /^awk -v target_macos_dir /) {
        next
      }
      if (index(command, target_macos_dir "/") != 1) {
        printf "install-artificer: warning: Artificer is already running from a different bundle path: pid=%s path=%s\n", pid, command > "/dev/stderr"
      }
    }
  '
}

macos_bundle_is_running() {
  bundle_path=${1-}
  macos_dir=$(canonical_dir_if_present "$bundle_path/Contents/MacOS" 2>/dev/null || printf '%s' "$bundle_path/Contents/MacOS")
  ps -axo command= 2>/dev/null | awk -v macos_dir="$macos_dir" '
    index($0, macos_dir "/") == 1 { found = 1 }
    END { exit(found ? 0 : 1) }
  '
}

retire_duplicate_macos_artificer_bundles() {
  target_bundle=${1-}
  target_canonical=$(canonical_dir_if_present "$target_bundle" 2>/dev/null || printf '%s' "$target_bundle")
  state_home=${XDG_STATE_HOME:-"$home_dir/.local/state"}
  stamp=$(date -u +%Y%m%d%H%M%S)

  retire_candidate_bundle() {
    candidate=${1-}
    [ -d "$candidate" ] || return 0
    candidate_canonical=$(canonical_dir_if_present "$candidate" 2>/dev/null || printf '%s' "$candidate")
    [ "$candidate_canonical" != "$target_canonical" ] || return 0
    if macos_bundle_is_running "$candidate"; then
      printf '%s\n' "install-artificer: warning: duplicate Artificer app is running and was not retired: $candidate" >&2
      return 0
    fi
    candidate_parent=$(dirname "$candidate")
    retired_candidate="$candidate_parent/Artificer.stale-$stamp.app.retired"
    retire_suffix=0
    while [ -e "$retired_candidate" ]; do
      retire_suffix=$((retire_suffix + 1))
      retired_candidate="$candidate_parent/Artificer.stale-$stamp-$retire_suffix.app.retired"
    done
    mv "$candidate" "$retired_candidate"
    printf '%s\n' "retired_duplicate_app=$retired_candidate"
  }

  retire_candidate_bundle "/Applications/Artificer.app"
  retire_candidate_bundle "$home_dir/Applications/Artificer.app"
  retire_candidate_bundle "$state_home/artificer/dist/Artificer.app"

  for candidate in \
    "$state_home"/wizardry-apps/forge/checkouts/*/workbench/dist/macos/Artificer.app \
    "$state_home"/wizardry-apps/forge/checkouts/*/workbench/dist/macos-native-workspaces/artificer/Artificer.app \
    "$state_home"/wizardry-apps/repo-artifacts/*/_tmp/workbench/dist/macos/Artificer.app
  do
    retire_candidate_bundle "$candidate"
  done
}

os=$(uname -s 2>/dev/null || printf unknown)
case "$os" in
  Darwin)
    if [ -n "$app_dir" ]; then
      target_app=$app_dir
    elif [ "$scope" = "user" ]; then
      target_app="$home_dir/Applications/Artificer.app"
    else
      target_app="/Applications/Artificer.app"
    fi
    if mkdir -p "$(dirname "$target_app")" >/dev/null 2>&1; then
      install_macos_bundle "$target_app"
      printf '%s\n' "installed_app=$target_app"
      warn_if_other_macos_artificer_is_running "$target_app"
      if [ "$retire_duplicates" -eq 1 ]; then
        retire_duplicate_macos_artificer_bundles "$target_app"
      fi
    else
      target_app="$home_dir/Applications/Artificer.app"
      install_macos_bundle "$target_app"
      printf '%s\n' "installed_app=$target_app"
      warn_if_other_macos_artificer_is_running "$target_app"
      if [ "$retire_duplicates" -eq 1 ]; then
        retire_duplicate_macos_artificer_bundles "$target_app"
      fi
    fi
    ;;
  Linux)
    apps_dir="$home_dir/.local/share/applications"
    desktop_file="$apps_dir/artificer.desktop"
    mkdir -p "$apps_dir"
    cat > "$desktop_file" <<DESKTOP
[Desktop Entry]
Type=Application
Version=1.0
Name=Artificer
Comment=Local-first AI assistant
Exec=/bin/sh "$shim"
Terminal=false
Categories=Development;Utility;
StartupNotify=true
DESKTOP
    printf '%s\n' "installed_desktop=$desktop_file"
    ;;
esac

printf '%s\n' "installed_command=$shim"
printf '%s\n' "wizardry_dir=$wizardry_dir"
printf '%s\n' "install_root=$install_root"
printf '%s\n' "version=$version"
