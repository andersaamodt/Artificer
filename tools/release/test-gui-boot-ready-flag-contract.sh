#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
boot_file="$repo_root/hosted-web/static/artificer-app-modules/01-boot-and-storage.js"
index_md="$repo_root/hosted-web/pages/index.md"
index_html="$repo_root/hosted-web/pages/index.html"
version_tag="20260614-boot-ready-flag"

grep -q 'window.__artificerBooted = String(phase || "loading");' "$boot_file" || {
  printf '%s\n' "boot phase should expose non-ready phases for diagnostics" >&2
  exit 1
}

grep -q 'if (String(phase || "") === "ready")' "$boot_file" || {
  printf '%s\n' "ready phase should be handled explicitly" >&2
  exit 1
}

grep -q 'window.__artificerBootOverlayReleased && String(phase || "") !== "ready"' "$boot_file" || {
  printf '%s\n' "boot phase updates must not regress the automation-ready flag after ready" >&2
  exit 1
}

grep -q 'window.__artificerBooted = true;' "$boot_file" || {
  printf '%s\n' "GUI automation requires window.__artificerBooted === true after boot" >&2
  exit 1
}

grep -q "var versionTag = \"$version_tag\";" "$index_md" || {
  printf '%s\n' "index.md should bump the runtime asset version for the boot-ready contract" >&2
  exit 1
}

grep -q "var versionTag = \"$version_tag\";" "$index_html" || {
  printf '%s\n' "index.html should bump the runtime asset version for the boot-ready contract" >&2
  exit 1
}

printf '%s\n' "ok GUI boot ready flag contract: ready exposes boolean true for automation"
