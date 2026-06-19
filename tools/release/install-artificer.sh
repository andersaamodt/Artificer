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

usage() {
  cat <<'USAGE'
Usage: install-artificer [--root ROOT_DIR] [--home HOME_DIR] [--system|--user] [--app-dir APP_PATH] [--install-root DIR]

Installs a standalone Artificer runtime and launcher.

Defaults:
  - runtime payload: ~/.local/share/artificer/app
  - command shim: ~/.local/bin/artificer
  - macOS app bundle: /Applications/Artificer.app (falls back to ~/Applications)
  - Linux desktop entry: ~/.local/share/applications/artificer.desktop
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

canonical_path_if_present() {
  path_value=${1-}
  parent_dir=$(dirname "$path_value")
  base_name=$(basename "$path_value")
  if [ -d "$parent_dir" ]; then
    parent_canonical=$(CDPATH= cd -- "$parent_dir" 2>/dev/null && pwd -P) || return 1
    printf '%s/%s\n' "$parent_canonical" "$base_name"
    return 0
  fi
  return 1
}

warn_if_other_macos_artificer_is_running() {
  target_bundle=${1-}
  target_executable=$(canonical_path_if_present "$target_bundle/Contents/MacOS/Artificer" 2>/dev/null || printf '%s' "$target_bundle/Contents/MacOS/Artificer")
  ps -axo pid=,command= 2>/dev/null | awk -v target="$target_executable" '
    /Artificer\.app\/Contents\/MacOS\/Artificer/ {
      pid=$1
      command=$0
      sub(/^[[:space:]]*[0-9]+[[:space:]]+/, "", command)
      if (command ~ /^awk -v target /) {
        next
      }
      if (command != target) {
        printf "install-artificer: warning: Artificer is already running from a different bundle path: pid=%s path=%s\n", pid, command > "/dev/stderr"
      }
    }
  '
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
    else
      target_app="$home_dir/Applications/Artificer.app"
      install_macos_bundle "$target_app"
      printf '%s\n' "installed_app=$target_app"
      warn_if_other_macos_artificer_is_running "$target_app"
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
