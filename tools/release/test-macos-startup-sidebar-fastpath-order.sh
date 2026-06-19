#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()
start = text.find("  func hydrateStartupSidebar() async {")
if start < 0:
    raise SystemExit("native startup sidebar hydrator is missing")
end = text.find("  private func finishStartupHydration", start)
if end < 0:
    raise SystemExit("native startup sidebar hydrator boundary is missing")
block = text[start:end]

required = [
    "loadStartupSidebarCacheFromDisk()",
    "await loadStartupSidebarSnapshot()",
    "loadStartupSidebarSnapshotFromFilesystem()",
]
positions = []
for needle in required:
    pos = block.find(needle)
    if pos < 0:
        raise SystemExit(f"startup sidebar hydrator missing {needle}")
    positions.append(pos)

if positions != sorted(positions):
    raise SystemExit(
        "startup sidebar must try disk cache, then single backend light projection, "
        "then direct filesystem repair fallback"
    )

if block.find("loadStartupSidebarSnapshotFromFilesystem()") < block.find("await loadStartupSidebarSnapshot()"):
    raise SystemExit("direct filesystem startup walk must not precede backend light projection")

print("ok macOS startup sidebar fast path order: cache -> backend projection -> filesystem repair")
PY
