#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
runtime_entry="$repo_root/hosted-web/pages/index.html"
runtime_source="$repo_root/hosted-web/pages/index.md"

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
done

printf '%s\n' "ok Artificer Web loader contract: parallel module fetches with bounded fallback copy"
