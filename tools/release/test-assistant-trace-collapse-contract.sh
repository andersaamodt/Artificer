#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
ui_module="$repo_root/hosted-web/static/artificer-app-modules/03-ui-and-rendering.js"
native_template="$repo_root/templates/macos/App.swift.template"

[ -f "$ui_module" ] || {
  printf '%s\n' "missing UI module: $ui_module" >&2
  exit 1
}
[ -f "$native_template" ] || {
  printf '%s\n' "missing native template: $native_template" >&2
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

surface_block=$(sed -n '/function assistantMessageSurface(msg)/,/^  }/p' "$ui_module")
printf '%s' "$surface_block" | grep -F "assistantLooksLikeTrace(content)" >/dev/null || {
  printf '%s\n' "assistant message surface must classify trace-looking content before rendering" >&2
  exit 1
}
render_block=$(sed -n '/function renderMessageAt(index)/,/^    }/p' "$repo_root/hosted-web/static/artificer-app-modules/04b-dictation-wave-tail.js")
printf '%s' "$render_block" | grep -F "assistantMessageSurface(msg)" >/dev/null || {
  printf '%s\n' "assistant messages must pass through the collapsed Thinking surface classifier" >&2
  exit 1
}

native_detector=$(sed -n '/private func textLooksLikeOperationalTrace/,/^}/p' "$native_template")
printf '%s' "$native_detector" | grep -F 'auditHeadingCount >= 8' >/dev/null || {
  printf '%s\n' "native assistant trace detector must collapse audit-dense scaffold messages" >&2
  exit 1
}
printf '%s' "$native_detector" | grep -F 'cross-domain integrated reasoning decision synthesis' >/dev/null || {
  printf '%s\n' "native assistant trace detector must recognize leaked governed/controller synthesis text" >&2
  exit 1
}
printf '%s' "$native_detector" | grep -F 'typed reasoning record' >/dev/null || {
  printf '%s\n' "native assistant trace detector must recognize typed reasoning record leaks" >&2
  exit 1
}

native_splitter=$(sed -n '/private func splitAssistantTraceMessage/,/^  }/p' "$native_template")
printf '%s' "$native_splitter" | grep -F 'return (raw, "")' >/dev/null || {
  printf '%s\n' "native trace-only assistant messages must collapse behind Thinking instead of falling through to a visible bubble" >&2
  exit 1
}
if printf '%s' "$native_splitter" | grep -F 'guard !answer.isEmpty else { return nil }' >/dev/null; then
  printf '%s\n' "native trace splitter must not reject trace-only messages" >&2
  exit 1
fi

printf '%s\n' "ok assistant trace collapse: audit-dense assistant messages render behind Thinking in web and native surfaces"
