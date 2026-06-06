#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
runtime_entry="$repo_root/hosted-web/pages/index.html"
runtime_source="$repo_root/hosted-web/pages/index.md"
style_file="$repo_root/hosted-web/static/style.css"
runtime_api_module="$repo_root/hosted-web/static/artificer-app-modules/01b-runtime-state-and-automation.js"
runtime_state_module="$repo_root/hosted-web/static/artificer-app-modules/05-api-and-state-sync.js"
remote_bridge_script="$repo_root/scripts/artificer-remote-bridge.sh"

for file in "$runtime_entry" "$runtime_source"; do
  [ -f "$file" ] || {
    printf '%s\n' "missing Artificer Web runtime entry: $file" >&2
    exit 1
  }

  if grep -q 'Loading fallback interface' "$file"; then
    printf '%s\n' "Artificer Web loader copy should not describe the full bundle as a fallback interface: $file" >&2
    exit 1
  fi

  if ! grep -q 'ARTIFICER_MODULE_TIMEOUT_MS' "$file"; then
    printf '%s\n' "Artificer Web split-module loader must have a bounded per-module timeout: $file" >&2
    exit 1
  fi

  if ! grep -q 'Promise.all' "$file"; then
    printf '%s\n' "Artificer Web split-module loader should fetch module fragments in parallel: $file" >&2
    exit 1
  fi

  if ! grep -q 'AbortController' "$file"; then
    printf '%s\n' "Artificer Web split-module loader should abort slow module requests before bundle fallback: $file" >&2
    exit 1
  fi

  if ! grep -q 'artificerAssetUrl' "$file"; then
    printf '%s\n' "Artificer Web loader must resolve dynamic assets through the current bridge URL: $file" >&2
    exit 1
  fi

  if grep -q 'script.src = "/static/artificer-app.js' "$file"; then
    printf '%s\n' "Artificer Web bundle fallback must not use root-relative static URLs under the bridge: $file" >&2
    exit 1
  fi
done

if grep -q 'text-transform:[[:space:]]*uppercase' "$style_file"; then
  printf '%s\n' "Artificer Web should not force all-caps UI text in CSS: $style_file" >&2
  exit 1
fi

if ! grep -q 'function artificerApiUrl' "$runtime_api_module"; then
  printf '%s\n' "Artificer Web runtime API calls must resolve through the current bridge URL: $runtime_api_module" >&2
  exit 1
fi

if grep -q 'requestJson("/cgi/artificer-api' "$runtime_api_module"; then
  printf '%s\n' "Artificer Web runtime API calls must not hardcode root-relative CGI URLs under the bridge: $runtime_api_module" >&2
  exit 1
fi

if ! grep -q 'versionTag = "20260605-fast-startup-shell' "$runtime_entry" || ! grep -q 'versionTag = "20260605-fast-startup-shell' "$runtime_source"; then
  printf '%s\n' "Artificer Web boot version must change when bridge API/runtime URL behavior changes" >&2
  exit 1
fi

if ! grep -q 'function artificerRemoteBridgeUrl' "$runtime_api_module"; then
  printf '%s\n' "Artificer Web runtime must be able to address fast Remote Bridge endpoints directly: $runtime_api_module" >&2
  exit 1
fi

if ! grep -q 'loadRemoteBridgeTreeState' "$runtime_state_module"; then
  printf '%s\n' "Artificer Web remote startup must use the fast Remote Bridge project/thread tree: $runtime_state_module" >&2
  exit 1
fi

if ! grep -q 'artificerRemoteBridgeUrl("/tree"' "$runtime_state_module"; then
  printf '%s\n' "Artificer Web remote startup must fetch /tree instead of blocking on full state: $runtime_state_module" >&2
  exit 1
fi

if grep -q 'pref_or_default state_workspace_limit 1' "$remote_bridge_script"; then
  printf '%s\n' "Artificer Remote Bridge must not default to a one-workspace state limit for Artificer Web" >&2
  exit 1
fi

if grep -q 'path_exists.*not in' "$remote_bridge_script"; then
  printf '%s\n' "Artificer Remote Bridge must not hide historical projects only because their original paths are missing" >&2
  exit 1
fi

if ! grep -q 'env\["ARTIFICER_DATA_ROOT"\] = data_root' "$remote_bridge_script"; then
  printf '%s\n' "Artificer Remote Bridge backend calls must use the configured Artificer data root" >&2
  exit 1
fi

if ! grep -q 'def direct_projects' "$remote_bridge_script" || ! grep -q 'def direct_sessions' "$remote_bridge_script"; then
  printf '%s\n' "Artificer Remote Bridge /tree must use a direct read-only project/session index instead of slow backend fan-out" >&2
  exit 1
fi

if grep -q 'sessions_payload = self.backend_json' "$remote_bridge_script"; then
  printf '%s\n' "Artificer Remote Bridge /tree must not spawn backend session scans during startup" >&2
  exit 1
fi

printf '%s\n' "ok Artificer Web loader contract: bridge-safe assets/API, parallel modules, and no all-caps boot copy"
