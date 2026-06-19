#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
installer="$repo_root/tools/release/install-artificer.sh"

python3 - "$installer" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()

required = [
    "canonical_dir_if_present()",
    "warn_if_other_macos_artificer_is_running()",
    "Artificer\\.app\\/Contents\\/MacOS\\/",
    "Artificer is already running from a different bundle path",
    "command ~ /^awk -v target_macos_dir /",
    "index(command, target_macos_dir \"/\") != 1",
    "--retire-duplicates",
    "retire_duplicate_macos_artificer_bundles()",
    "retired_duplicate_app=",
    ".app.retired",
    "duplicate Artificer app is running and was not retired",
    "warn_if_other_macos_artificer_is_running \"$target_app\"",
]

for fragment in required:
    if fragment not in text:
        raise SystemExit(f"installer missing duplicate-running warning fragment: {fragment}")

if "kill " in text or "killall" in text:
    raise SystemExit("installer duplicate-running guard must warn, not kill running apps")

if "/Artificer\\.app\\/Contents\\/MacOS\\/Artificer/" in text:
    raise SystemExit("duplicate-running guard must not only match the installed executable name")

if 'find "$state_home"' in text:
    raise SystemExit("duplicate retirement must use bounded candidate roots, not a broad state-home scan")

print("ok macOS installer warns about duplicate running Artificer bundles without killing them")
PY
