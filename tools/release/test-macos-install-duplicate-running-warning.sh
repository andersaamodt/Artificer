#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
installer="$repo_root/tools/release/install-artificer.sh"

python3 - "$installer" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()

required = [
    "warn_if_other_macos_artificer_is_running()",
    "Artificer\\.app\\/Contents\\/MacOS\\/Artificer",
    "Artificer is already running from a different bundle path",
    "command ~ /^awk -v target /",
    "warn_if_other_macos_artificer_is_running \"$target_app\"",
]

for fragment in required:
    if fragment not in text:
        raise SystemExit(f"installer missing duplicate-running warning fragment: {fragment}")

if "kill " in text or "killall" in text:
    raise SystemExit("installer duplicate-running guard must warn, not kill running apps")

print("ok macOS installer warns about duplicate running Artificer bundles without killing them")
PY
