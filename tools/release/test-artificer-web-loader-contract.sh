#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
runtime_entry="$repo_root/hosted-web/pages/index.html"
runtime_source="$repo_root/hosted-web/pages/index.md"
style_file="$repo_root/hosted-web/static/style.css"
runtime_api_module="$repo_root/hosted-web/static/artificer-app-modules/01b-runtime-state-and-automation.js"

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

printf '%s\n' "ok Artificer Web loader contract: bridge-safe assets/API, parallel modules, and no all-caps boot copy"
