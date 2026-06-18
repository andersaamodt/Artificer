#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
. "$repo_root/scripts/artificer-paths.sh"

if ! command -v cargo >/dev/null 2>&1; then
  printf '%s\n' "cargo is required for desktop control provider contract test" >&2
  exit 1
fi

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-desktop-control-test.XXXXXX")
trap 'rm -rf "$tmp_root"' EXIT INT TERM

(
  cd "$repo_root"
  sh "$repo_root/scripts/artificer-cargo" build --bin artificer-core >/dev/null
)

core=$(artificer_core_binary_path debug)
stub_dir="$tmp_root/bin"
log_file="$tmp_root/agent-desktop.log"
mkdir -p "$stub_dir"

cat > "$stub_dir/agent-desktop" <<'STUB'
#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$ARTIFICER_AGENT_DESKTOP_STUB_LOG"
case "${1-}" in
observe)
  printf '{"ok":true,"command":"observe"}\n'
  ;;
screenshot)
  output=""
  shift
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --output)
        output=$2
        shift 2
        ;;
      *)
        shift
        ;;
    esac
  done
  [ -n "$output" ] || exit 2
  printf 'stub image\n' > "$output"
  ;;
*)
  :
  ;;
esac
STUB
chmod +x "$stub_dir/agent-desktop"

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control status > "$tmp_root/status.json"
grep '"provider":"agent-desktop"' "$tmp_root/status.json" >/dev/null || {
  printf '%s\n' "desktop control did not prefer agent-desktop provider" >&2
  exit 1
}
grep '"license":"Apache-2.0"' "$tmp_root/status.json" >/dev/null || {
  printf '%s\n' "desktop control did not report agent-desktop Apache-2.0 license" >&2
  exit 1
}
PATH="/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/no-provider-state" "$core" desktop-control status > "$tmp_root/no-provider-status.json"
grep '"provider":"legacy-native"' "$tmp_root/no-provider-status.json" >/dev/null || {
  printf '%s\n' "desktop control did not report legacy fallback when agent-desktop is absent" >&2
  exit 1
}
grep '"adapter":"legacy-native-fallback"' "$tmp_root/no-provider-status.json" >/dev/null || {
  printf '%s\n' "desktop control fallback adapter status is misleading" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control observe --app Calculator > "$tmp_root/observe.json"
grep '"provider":"agent-desktop"' "$tmp_root/observe.json" >/dev/null || {
  printf '%s\n' "desktop observe did not report provider output" >&2
  exit 1
}
grep 'observe --app Calculator' "$log_file" >/dev/null || {
  printf '%s\n' "desktop observe did not call agent-desktop with app argument" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control click-label --label Submit --app Browser >/dev/null
grep 'click --query \[name="Submit"\] --app Browser' "$log_file" >/dev/null || {
  printf '%s\n' "desktop click-label did not use provider selector" >&2
  exit 1
}

if grep -q 'command_status(name' "$repo_root/src/main.rs"; then
  printf '%s\n' "desktop open-app still executes the user-provided Linux app name directly" >&2
  exit 1
fi

grep -q 'linux_desktop_app_id_safe(name)' "$repo_root/src/main.rs" || {
  printf '%s\n' "desktop open-app no longer validates Linux .desktop app ids" >&2
  exit 1
}

printf '%s\n' "ok desktop control provider contract"
