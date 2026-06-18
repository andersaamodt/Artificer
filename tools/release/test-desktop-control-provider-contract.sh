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
  if [ "${ARTIFICER_AGENT_DESKTOP_VERIFY_VALUE-}" ]; then
    printf '<text_field id="4" value="%s" focused editable actions="set_value" />\n' "$ARTIFICER_AGENT_DESKTOP_VERIFY_VALUE"
  else
    printf '{"ok":true,"command":"observe"}\n'
  fi
  ;;
screenshot)
  printf 'Screenshot saved to noisy-provider-output.png\n'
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
type)
  printf 'Typed provider text\n'
  ;;
interact)
  printf 'Performed provider interaction\n'
  ;;
click|scroll|key|focus)
  printf 'Provider action completed\n'
  ;;
*)
  :
  ;;
esac
STUB
chmod +x "$stub_dir/agent-desktop"
cat > "$stub_dir/slow-agent-desktop" <<'STUB'
#!/bin/sh
sleep 30
STUB
chmod +x "$stub_dir/slow-agent-desktop"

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
PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control observe > "$tmp_root/observe-all.json"
grep 'observe --max-elements 25' "$log_file" >/dev/null || {
  printf '%s\n' "desktop broad observe did not bound provider traversal" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control snapshot > "$tmp_root/snapshot.json"
grep '"method":"agent-desktop"' "$tmp_root/snapshot.json" >/dev/null || {
  printf '%s\n' "desktop snapshot did not report provider screenshot method" >&2
  exit 1
}
grep 'Screenshot saved' "$tmp_root/snapshot.json" >/dev/null && {
  printf '%s\n' "desktop snapshot leaked provider stdout before JSON" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control click-label --label Submit --app Browser >/dev/null
grep 'click --query \[name="Submit"\] --app Browser' "$log_file" >/dev/null || {
  printf '%s\n' "desktop click-label did not use provider selector" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control type-text --text "hello provider" > "$tmp_root/type-text.json"
grep 'type --text hello provider' "$log_file" >/dev/null || {
  printf '%s\n' "desktop type-text did not use provider type command" >&2
  exit 1
}
head -n 1 "$tmp_root/type-text.json" | grep '^{' >/dev/null || {
  printf '%s\n' "desktop type-text leaked provider stdout before JSON" >&2
  exit 1
}
grep '"verified":false' "$tmp_root/type-text.json" >/dev/null || {
  printf '%s\n' "desktop type-text should report provider-exit-only as unverified" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" ARTIFICER_AGENT_DESKTOP_VERIFY_VALUE="structured value" "$core" desktop-control set-focused-value --text "structured value" --app TextEdit > "$tmp_root/set-focused-value.json"
grep 'interact --app TextEdit --query text_field --action set-value --value structured value' "$log_file" >/dev/null || {
  printf '%s\n' "desktop set-focused-value did not use provider set-value action" >&2
  exit 1
}
head -n 1 "$tmp_root/set-focused-value.json" | grep '^{' >/dev/null || {
  printf '%s\n' "desktop set-focused-value leaked provider stdout before JSON" >&2
  exit 1
}
grep '"success":true' "$tmp_root/set-focused-value.json" >/dev/null || {
  printf '%s\n' "desktop set-focused-value did not succeed after observe verification" >&2
  exit 1
}
grep '"verified":true' "$tmp_root/set-focused-value.json" >/dev/null || {
  printf '%s\n' "desktop set-focused-value did not report verified state" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control set-focused-value --text "missing value" --app TextEdit > "$tmp_root/set-focused-value-unverified.json"
grep '"success":false' "$tmp_root/set-focused-value-unverified.json" >/dev/null || {
  printf '%s\n' "desktop set-focused-value should fail closed when verification does not observe the value" >&2
  exit 1
}
grep 'post-action verification did not observe the expected value' "$tmp_root/set-focused-value-unverified.json" >/dev/null || {
  printf '%s\n' "desktop set-focused-value verification failure should explain the failure" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control scroll --amount -3 >/dev/null
grep 'scroll --direction down --amount 3' "$log_file" >/dev/null || {
  printf '%s\n' "desktop scroll did not use provider direction and absolute amount" >&2
  exit 1
}

PATH="$stub_dir:/usr/bin:/bin" ARTIFICER_STATE_ROOT="$tmp_root/state" ARTIFICER_AGENT_DESKTOP_STUB_LOG="$log_file" "$core" desktop-control keystroke --key 'cmd+n' >/dev/null
grep 'key --name cmd+n' "$log_file" >/dev/null || {
  printf '%s\n' "desktop keystroke did not use provider key --name command" >&2
  exit 1
}

ARTIFICER_DESKTOP_CONTROL_COMMAND="$stub_dir/slow-agent-desktop" ARTIFICER_DESKTOP_CONTROL_PROVIDER_TIMEOUT_SEC=1 ARTIFICER_STATE_ROOT="$tmp_root/slow-state" "$core" desktop-control observe > "$tmp_root/slow-observe.json"
grep '"success":false' "$tmp_root/slow-observe.json" >/dev/null || {
  printf '%s\n' "desktop provider timeout did not produce a structured failure" >&2
  exit 1
}
grep 'desktop control provider timed out' "$tmp_root/slow-observe.json" >/dev/null || {
  printf '%s\n' "desktop provider timeout did not report a timeout" >&2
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

grep -q 'cargo", "install", "--locked", "agent-desktop"' "$repo_root/scripts/install-desktop-control-provider.sh" || {
  printf '%s\n' "desktop control installer should use locked agent-desktop installs" >&2
  exit 1
}

grep -q 'ARTIFICER_DESKTOP_CONTROL_INSTALL_TIMEOUT_SEC' "$repo_root/scripts/install-desktop-control-provider.sh" || {
  printf '%s\n' "desktop control installer should expose a bounded install timeout" >&2
  exit 1
}

printf '%s\n' "ok desktop control provider contract"
