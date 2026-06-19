#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
ui_module="$repo_root/hosted-web/static/artificer-app-modules/03-ui-and-rendering.js"

[ -f "$ui_module" ] || {
  printf '%s\n' "missing UI module: $ui_module" >&2
  exit 1
}

trace_detector=$(sed -n '/function assistantLooksLikeTrace(text)/,/^  }/p' "$ui_module")
printf '%s' "$trace_detector" | grep -F 'auditHeadingCount >= 8' >/dev/null || {
  printf '%s\n' "assistant trace detector must collapse audit-dense scaffold messages" >&2
  exit 1
}
printf '%s' "$trace_detector" | grep -F 'cross-domain integrated reasoning decision synthesis' >/dev/null || {
  printf '%s\n' "assistant trace detector must recognize leaked governed/controller synthesis text" >&2
  exit 1
}
printf '%s' "$trace_detector" | grep -F 'auditHeadingCount >= 3' >/dev/null || {
  printf '%s\n' "assistant trace detector must combine internal markers with heading density" >&2
  exit 1
}

render_block=$(sed -n '/function renderMessageAt(index)/,/^    }/p' "$repo_root/hosted-web/static/artificer-app-modules/04b-dictation-wave-tail.js")
printf '%s' "$render_block" | grep -F "assistantLooksLikeTrace(msg.content || \"\")" >/dev/null || {
  printf '%s\n' "assistant messages that look like traces must render through the collapsed Thinking surface" >&2
  exit 1
}

printf '%s\n' "ok assistant trace collapse: audit-dense assistant messages render behind Thinking"
