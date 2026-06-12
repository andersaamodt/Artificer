#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
ROOT_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
. "$SCRIPT_DIR/common.sh"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-install-guard.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM

staged_bundle="$tmp_dir/staged/Artificer.app"
target_bundle="$tmp_dir/Applications/Artificer.app"
mkdir -p "$staged_bundle/Contents" "$staged_bundle/Contents/MacOS" "$target_bundle/Contents" "$target_bundle/Contents/MacOS"

cat > "$staged_bundle/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Artificer</string>
</dict></plist>
EOF

cat > "$target_bundle/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Artificer</string>
</dict></plist>
EOF

printf '%s\n' '#!/bin/sh' 'exit 0' > "$staged_bundle/Contents/MacOS/Artificer"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$target_bundle/Contents/MacOS/Artificer"
chmod +x "$staged_bundle/Contents/MacOS/Artificer" "$target_bundle/Contents/MacOS/Artificer"
printf '%s\n' 'known-good' > "$target_bundle/Contents/MacOS/sentinel.txt"

ARTIFICER_SPCTL_COMMAND=false
export ARTIFICER_SPCTL_COMMAND
status=0
if artificer_install_macos_bundle_atomically "$staged_bundle" "$target_bundle"; then
  fail "install helper should reject replacing an existing bundle when launch-policy preflight fails"
else
  status=$?
fi
[ "$status" -eq 65 ] || fail "install helper should return 65 when it refuses to replace an existing rejected bundle"
[ -f "$target_bundle/Contents/MacOS/sentinel.txt" ] || fail "existing bundle should remain intact when replacement is refused"
[ ! -d "$staged_bundle" ] || fail "staged bundle should be consumed into temporary install staging on refusal"

printf '%s\n' "ok macOS install guard: existing bundle is preserved when a newly built candidate fails launch-policy validation"
