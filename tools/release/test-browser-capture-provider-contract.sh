#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
probe="$repo_root/hosted-web/scripts/gui-screenshot-layout-triage-probe.sh"
system="$repo_root/hosted-web/scripts/gui-regression-system.sh"

grep -q -- '--browser auto|safari|firefox' "$probe" || {
  printf '%s\n' "GUI screenshot layout probe does not expose browser provider selection" >&2
  exit 1
}

grep -q 'capture_firefox_screenshot_and_snapshot' "$probe" || {
  printf '%s\n' "GUI screenshot layout probe is missing Firefox capture support" >&2
  exit 1
}

grep -q 'capture_browser_screenshot_and_snapshot' "$probe" || {
  printf '%s\n' "GUI screenshot layout probe is missing browser-neutral capture wrapper" >&2
  exit 1
}

grep -q '"browser":"%s"' "$probe" || {
  printf '%s\n' "GUI screenshot layout probe does not record selected browser in JSON output" >&2
  exit 1
}

grep -q 'auto|safari|firefox' "$system" || {
  printf '%s\n' "GUI regression system no longer exposes Safari/Firefox selection" >&2
  exit 1
}

grep -q 'Linux)' "$system" && grep -q 'run_selected "firefox"' "$system" || {
  printf '%s\n' "GUI regression system should default Linux to Firefox" >&2
  exit 1
}

sh -n "$probe"
sh -n "$system"

printf '%s\n' "ok browser capture provider contract"
