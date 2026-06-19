#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

python3 - "$template" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()
required = [
    '.accessibilityIdentifier("artificer.transcript")',
    '.accessibilityIdentifier("artificer.thread.queue")',
    '.accessibilityIdentifier("artificer.thread.refresh")',
    '.accessibilityIdentifier("artificer.composer")',
    '.accessibilityIdentifier("artificer.composer.prompt")',
    'scrollView.setAccessibilityIdentifier("artificer.composer.prompt.scroll")',
    'textView.setAccessibilityIdentifier("artificer.composer.prompt.text")',
    '.accessibilityIdentifier("artificer.composer.attach")',
    '.accessibilityIdentifier("artificer.composer.dictate")',
    '.accessibilityIdentifier("artificer.composer.goal")',
    '.accessibilityIdentifier("artificer.composer.send")',
]

for fragment in required:
    if fragment not in text:
        raise SystemExit(f"macOS automation identifier missing: {fragment}")

print("ok macOS automation identifiers: chat transcript, composer, and primary controls expose stable targets")
PY
