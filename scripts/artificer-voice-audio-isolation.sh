#!/bin/sh

set -eu

home=${HOME:?}

json_escape() {
  python3 - "$1" <<'PY'
import json
import sys
print(json.dumps(sys.argv[1] if len(sys.argv) > 1 else ""))
PY
}

json_get() {
  python3 - "$1" "$2" <<'PY'
import json
import sys

try:
    value = json.loads(sys.argv[1])
except Exception:
    value = {}

for part in sys.argv[2].split("."):
    if isinstance(value, dict):
        value = value.get(part, "")
    else:
        value = ""
        break

if isinstance(value, bool):
    print("1" if value else "0")
elif value is None:
    print("")
else:
    print(str(value))
PY
}

audio_capture_command() {
  if [ -n "${WIZARDRY_AUDIO_CAPTURE-}" ]; then
    printf '%s\n' "$WIZARDRY_AUDIO_CAPTURE"
    return 0
  fi

  if command -v wizardry-audio-capture >/dev/null 2>&1; then
    command -v wizardry-audio-capture
    return 0
  fi

  for candidate in \
    "$home/.wizardry/spells/.arcana/voice-audio/wizardry-audio-capture" \
    "$home/git/wizardry/spells/.arcana/voice-audio/wizardry-audio-capture" \
    "$home/git/wizardry-apps/spells/.arcana/voice-audio/wizardry-audio-capture"
  do
    if [ -x "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

status_json() {
  capture_cmd=$(audio_capture_command 2>/dev/null || printf '')
  if [ -z "$capture_cmd" ]; then
    printf '{"success":true,"supported":false,"state":"unavailable","render_reference":false,"adapter":"none","message":"Wizardry voice-audio Arcana is not installed."}\n'
    return 0
  fi

  status_output=$("$capture_cmd" --status 2>/dev/null || printf '')
  if [ -z "$status_output" ]; then
    printf '{"success":true,"supported":false,"state":"unavailable","render_reference":false,"adapter":"none","message":"Wizardry audio capture status failed."}\n'
    return 0
  fi

  state=$(json_get "$status_output" state)
  message=$(json_get "$status_output" message)
  adapter=$(json_get "$status_output" adapter)
  render_reference=$(json_get "$status_output" render_reference)
  supported=$(json_get "$status_output" supported)

  [ -n "$state" ] || state=unavailable
  [ -n "$message" ] || message="Wizardry audio capture status is unavailable."
  [ -n "$adapter" ] || adapter=none
  [ "$render_reference" = 1 ] && render_reference=true || render_reference=false
  [ "$supported" = 1 ] && supported=true || supported=false

  printf '{"success":true,"supported":%s,"state":%s,"render_reference":%s,"adapter":%s,"message":%s}\n' \
    "$supported" \
    "$(json_escape "$state")" \
    "$render_reference" \
    "$(json_escape "$adapter")" \
    "$(json_escape "$message")"
}

case "${1-}" in
  status|"")
    status_json
    ;;
  *)
    printf '%s\n' "Usage: artificer-voice-audio-isolation.sh status" >&2
    exit 2
    ;;
esac
