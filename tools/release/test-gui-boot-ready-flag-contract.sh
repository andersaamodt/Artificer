#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
boot_file="$repo_root/hosted-web/static/artificer-app-modules/01-boot-and-storage.js"
boot_tail_file="$repo_root/hosted-web/static/artificer-app-modules/08b-event-bindings-and-boot-tail.js"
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

python3 - "$boot_tail_file" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()
refresh_index = text.find("refreshAll()")
ready_index = text.find("signalArtificerBootReady();")
if refresh_index < 0 or ready_index < 0:
    raise SystemExit("boot tail must call refreshAll and signalArtificerBootReady")
if ready_index < refresh_index:
    raise SystemExit("boot ready must not be signalled before refreshAll loads the first state snapshot")
PY

grep -q "var versionTag = \"$version_tag\";" "$index_md" || {
  printf '%s\n' "index.md should bump the runtime asset version for the boot-ready contract" >&2
  exit 1
}

grep -q "var versionTag = \"$version_tag\";" "$index_html" || {
  printf '%s\n' "index.html should bump the runtime asset version for the boot-ready contract" >&2
  exit 1
}

printf '%s\n' "ok GUI boot ready flag contract: ready exposes boolean true for automation"
