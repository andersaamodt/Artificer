#!/bin/sh
set -eu

artificer_version() {
  root=${1-}
  [ -n "$root" ] || return 1
  if [ -f "$root/VERSION" ]; then
    sed -n '1p' "$root/VERSION"
    return 0
  fi
  printf '%s\n' '0.0.0'
}

artificer_stage_runtime() {
  root=${1-}
  dest=${2-}
  [ -n "$root" ] || {
    printf '%s\n' 'artificer_stage_runtime: ROOT required' >&2
    exit 2
  }
  [ -n "$dest" ] || {
    printf '%s\n' 'artificer_stage_runtime: DEST required' >&2
    exit 2
  }
  rm -rf "$dest"
  mkdir -p "$dest"

  for entry in \
    Cargo.toml \
    Cargo.lock \
    VERSION \
    LICENSE \
    README.md \
    CHANGELOG.md \
    artificer \
    run-artificer \
    install \
    uninstall \
    assets \
    docs \
    hosted-web \
    scripts \
    src \
    theurgy.project.toml \
    tools/release; do
    [ -e "$root/$entry" ] || continue
    parent=$(dirname "$entry")
    [ "$parent" = "." ] || mkdir -p "$dest/$parent"
    cp -R "$root/$entry" "$dest/$entry"
  done

  find "$dest" -name '.DS_Store' -delete
  rm -rf "$dest/hosted-web/.assay-reports" \
         "$dest/hosted-web/.playwright-browsers" \
         "$dest/hosted-web/.tmp-gui-probe-sites" \
         "$dest/hosted-web/.venv-gui-playwright" \
         "$dest/.git" \
         "$dest/packaging" \
         "$dest/.github"
  rm -f "$dest/hosted-web/static/artificer-app.js"
  if core_binary=$(artificer_build_core_binary "$root" 2>/dev/null); then
    mkdir -p "$dest/bin"
    cp "$core_binary" "$dest/bin/artificer-core"
    chmod +x "$dest/bin/artificer-core"
  fi
  chmod +x "$dest/artificer" "$dest/run-artificer" "$dest/install" "$dest/uninstall"
  find "$dest/scripts" "$dest/tools/release" -type f -name '*.sh' -exec chmod +x {} + 2>/dev/null || true
}

artificer_build_core_binary() {
  root=${1-}
  [ -n "$root" ] || return 1
  [ -f "$root/Cargo.toml" ] || return 1
  if ! command -v cargo >/dev/null 2>&1; then
    return 1
  fi
  (
    cd "$root"
    cargo build --release --bin artificer-core >/dev/null
  )
  binary="$root/target/release/artificer-core"
  [ -x "$binary" ] || return 1
  printf '%s\n' "$binary"
}

wizardry_invoke_path_for_dir() {
  wiz_dir=${1-}
  [ -n "$wiz_dir" ] || return 1
  printf '%s\n' "$wiz_dir/spells/.imps/sys/invoke-wizardry"
}

wizardry_runtime_present_for_dir() {
  wiz_dir=${1-}
  [ -n "$wiz_dir" ] || return 1
  invoke_path=$(wizardry_invoke_path_for_dir "$wiz_dir")
  [ -f "$invoke_path" ]
}

wizardry_clone_repo() {
  target_dir=$1
  repo_url=$2
  branch=${3-main}
  if ! command -v git >/dev/null 2>&1; then
    return 1
  fi
  git clone --depth=1 --branch="$branch" "$repo_url" "$target_dir" >/dev/null 2>&1
}

wizardry_download_repo_tarball() {
  target_dir=$1
  repo_url=$2
  branch=${3-main}
  tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-wizardry.XXXXXX")
  archive="$tmp_dir/wizardry.tar.gz"
  extract_root="$tmp_dir/extract"
  mkdir -p "$extract_root"

  tar_url="$repo_url/archive/refs/heads/$branch.tar.gz"
  fetched=0
  if command -v curl >/dev/null 2>&1; then
    if curl -fsSL "$tar_url" -o "$archive"; then
      fetched=1
    fi
  fi
  if [ "$fetched" -ne 1 ] && command -v wget >/dev/null 2>&1; then
    if wget -qO "$archive" "$tar_url"; then
      fetched=1
    fi
  fi
  if [ "$fetched" -ne 1 ]; then
    rm -rf "$tmp_dir"
    return 1
  fi

  if ! tar -xzf "$archive" -C "$extract_root"; then
    rm -rf "$tmp_dir"
    return 1
  fi
  extracted_dir=$(find "$extract_root" -mindepth 1 -maxdepth 1 -type d | head -n 1)
  if [ -z "$extracted_dir" ] || [ ! -d "$extracted_dir" ]; then
    rm -rf "$tmp_dir"
    return 1
  fi
  rm -rf "$target_dir"
  mkdir -p "$(dirname "$target_dir")"
  mv "$extracted_dir" "$target_dir"
  rm -rf "$tmp_dir"
}

ensure_wizardry_installed() {
  home_dir=${1-"$HOME"}
  repo_url=${ARTIFICER_WIZARDRY_REPO_URL:-https://github.com/andersaamodt/wizardry}
  repo_branch=${ARTIFICER_WIZARDRY_REPO_BRANCH:-main}
  wiz_dir=${WIZARDRY_DIR:-$home_dir/.wizardry}

  if wizardry_runtime_present_for_dir "$wiz_dir"; then
    printf '%s\n' "$wiz_dir"
    return 0
  fi

  mkdir -p "$(dirname "$wiz_dir")"
  if [ ! -d "$wiz_dir" ] || [ ! -f "$wiz_dir/install" ]; then
    if ! wizardry_clone_repo "$wiz_dir" "$repo_url" "$repo_branch"; then
      if ! wizardry_download_repo_tarball "$wiz_dir" "$repo_url" "$repo_branch"; then
        printf '%s\n' "failed to download wizardry from $repo_url" >&2
        return 1
      fi
    fi
  fi

  if [ ! -x "$wiz_dir/install" ] && [ -f "$wiz_dir/install" ]; then
    chmod +x "$wiz_dir/install" 2>/dev/null || true
  fi
  if [ ! -f "$wiz_dir/install" ]; then
    printf '%s\n' "wizardry install script missing at $wiz_dir/install" >&2
    return 1
  fi

  WIZARDRY_INSTALL_DIR="$wiz_dir" sh "$wiz_dir/install" >/dev/null </dev/null || {
    printf '%s\n' "wizardry installer failed at $wiz_dir/install" >&2
    return 1
  }

  if ! wizardry_runtime_present_for_dir "$wiz_dir"; then
    printf '%s\n' "wizardry runtime still missing after install at $wiz_dir" >&2
    return 1
  fi
  printf '%s\n' "$wiz_dir"
}

artificer_native_app_id() {
  root=${1-}
  [ -n "$root" ] || return 1
  jq -r '.app.id' "$root/app-blueprint/app.ir.yaml"
}

artificer_native_app_name() {
  root=${1-}
  [ -n "$root" ] || return 1
  jq -r '.app.name' "$root/app-blueprint/app.ir.yaml"
}

artificer_build_native_macos_bundle() {
  root=${1-}
  bundle=${2-}
  [ -n "$root" ] || {
    printf '%s\n' 'artificer_build_native_macos_bundle: ROOT required' >&2
    exit 2
  }
  [ -n "$bundle" ] || {
    printf '%s\n' 'artificer_build_native_macos_bundle: BUNDLE required' >&2
    exit 2
  }
  if ! command -v swift >/dev/null 2>&1; then
    printf '%s\n' 'artificer_build_native_macos_bundle: swift is required on macOS' >&2
    exit 1
  fi
  if ! command -v jq >/dev/null 2>&1; then
    printf '%s\n' 'artificer_build_native_macos_bundle: jq is required' >&2
    exit 1
  fi

  bundle_version=$(artificer_version "$root")
  native_app_id=$(artificer_native_app_id "$root")
  native_app_name=$(artificer_native_app_name "$root")
  generated_dir="$root/generated/macos"
  resources_dir="$bundle/Contents/Resources"
  macos_dir="$bundle/Contents/MacOS"
  runtime_dir="$resources_dir/artificer-app"
  resource_bundle_name="${native_app_id}_App.bundle"

  sh "$root/scripts/render-native-desktop.sh" >/dev/null
  (
    cd "$generated_dir"
    swift build -c release >/dev/null
  )

  executable_src=$(find "$generated_dir/.build" -type f -path "*/release/$native_app_id" | head -n 1)
  [ -n "$executable_src" ] || {
    printf '%s\n' "artificer_build_native_macos_bundle: missing built executable for $native_app_id" >&2
    exit 1
  }
  build_dir=$(dirname "$executable_src")
  resource_bundle_src="$build_dir/$resource_bundle_name"
  [ -d "$resource_bundle_src" ] || {
    printf '%s\n' "artificer_build_native_macos_bundle: missing resource bundle $resource_bundle_name" >&2
    exit 1
  }

  rm -rf "$bundle"
  mkdir -p "$macos_dir" "$resources_dir"
  cp "$executable_src" "$macos_dir/$native_app_name"
  chmod +x "$macos_dir/$native_app_name"
  cp -R "$resource_bundle_src" "$bundle/$resource_bundle_name"
  artificer_stage_runtime "$root" "$runtime_dir"
  cp "$root/assets/icons/macos/forge.icns" "$resources_dir/ArtificerIcon.icns"

  cat > "$bundle/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>$native_app_name</string>
<key>CFBundleDisplayName</key><string>$native_app_name</string>
<key>CFBundleIdentifier</key><string>com.artificer.app</string>
<key>NSMicrophoneUsageDescription</key><string>Artificer uses the microphone for local dictation.</string>
<key>CFBundleVersion</key><string>$bundle_version</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleExecutable</key><string>$native_app_name</string>
<key>CFBundleIconFile</key><string>ArtificerIcon.icns</string>
<key>WizardryAppEntry</key><string>Resources/artificer-app</string>
</dict></plist>
PLIST

  if command -v codesign >/dev/null 2>&1; then
    codesign --force --deep --sign - --identifier com.artificer.app "$bundle" >/dev/null 2>&1 || true
  fi
}
