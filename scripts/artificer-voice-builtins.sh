#!/bin/sh

set -eu

home=${HOME:?}
state_root=${ARTIFICER_NATIVE_STATE_ROOT:-${XDG_STATE_HOME:-"$home/.local/state"}/artificer-native}
state_dir=${ARTIFICER_VOICE_STATE_DIR:-"$state_root/voice-automations"}
numbers_file="$state_dir/numbered-targets.tsv"
dictation_file="$state_dir/dictation-mode"
last_notification_file="$state_dir/last-notification.txt"
PATH="${PATH:-/usr/bin:/bin}:/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
export PATH

usage() {
  cat <<'USAGE'
Usage: artificer-voice-builtins.sh handle PHRASE
       artificer-voice-builtins.sh cache-notification
       artificer-voice-builtins.sh dictation-active

Handles Artificer's Mac control command actions.
USAGE
}

ensure_state_dir() {
  mkdir -p "$state_dir"
}

normalize_phrase() {
  python3 - "$1" <<'PY'
import re
import sys

text = sys.argv[1] if len(sys.argv) > 1 else ""
text = text.lower()
text = re.sub(r"\bcode\s+x\b", "codex", text)
text = re.sub(r"\bthe\b", " ", text)
text = re.sub(r"[^a-z0-9 ]+", " ", text)
text = re.sub(r"\s+", " ", text).strip()
print(text)
PY
}

say_async() {
  text=$1
  [ -n "$text" ] || return 0
  if command -v say >/dev/null 2>&1; then
    say "$text" >/dev/null 2>&1 &
  fi
}

notify_user() {
  title=$1
  body=$2
  if command -v osascript >/dev/null 2>&1; then
    osascript - "$title" "$body" <<'OSA' >/dev/null 2>&1 || true
on run argv
  display notification (item 2 of argv) with title (item 1 of argv)
end run
OSA
  fi
}

message() {
  printf '%s\n' "$1"
}

run_open_app() {
  app_name=$1
  open -a "$app_name" >/dev/null 2>&1
}

activate_app() {
  app_name=$1
  app_name=$(resolve_app_name "$app_name")
  if run_open_app "$app_name"; then
    message "Switched to $app_name."
    return 0
  fi
  osascript - "$app_name" <<'OSA' >/dev/null
on run argv
  tell application (item 1 of argv) to activate
end run
OSA
  message "Switched to $app_name."
}

resolve_app_name() {
  python3 - "$1" <<'PY'
import os
import re
import sys
from difflib import SequenceMatcher

raw = sys.argv[1] if len(sys.argv) > 1 else ""
require_match = os.environ.get("ARTIFICER_VOICE_APP_MATCH_REQUIRED") == "1"
strict_match = os.environ.get("ARTIFICER_VOICE_APP_STRICT") == "1"

def normalize(text):
    text = text.lower()
    text = re.sub(r"\bcode\s+x\b", "codex", text)
    text = re.sub(r"[^a-z0-9 ]+", " ", text)
    text = re.sub(r"\b(the|app|application|desktop)\b", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text

def compact(text):
    return normalize(text).replace(" ", "")

def phonetic_key(text):
    key = compact(text)
    key = re.sub(r"(cks|ks|cs)", "x", key)
    key = re.sub(r"ph", "f", key)
    key = re.sub(r"y$", "i", key)
    return key

def similarity(left, right):
    if not left or not right:
        return 0.0
    return SequenceMatcher(None, left, right).ratio()

phrase = normalize(raw)
phrase_compact = compact(raw)
phrase_phonetic = phonetic_key(raw)
phrase_words = phrase.split()
apps = []
app_dirs = os.environ.get("ARTIFICER_VOICE_APP_DIRS")
if app_dirs:
    folders = [folder for folder in app_dirs.split(":") if folder]
else:
    home = os.path.expanduser("~")
    folders = ["/Applications", os.path.join(home, "Applications"), "/System/Applications"]

for folder in folders:
    try:
        names = os.listdir(folder)
    except OSError:
        continue
    for name in names:
        if name.endswith(".app"):
            display = name[:-4]
            normalized = normalize(display)
            apps.append((normalized, normalized.replace(" ", ""), display))

def acceptable_strict_phrase(normalized):
    if not strict_match:
        return True
    normalized_words = normalized.split()
    if not normalized_words:
        return False
    if phrase == normalized:
        return True
    if phrase_words[:len(normalized_words)] == normalized_words:
        trailing = phrase_words[len(normalized_words):]
        return not trailing or all(word in {"app", "application", "desktop"} for word in trailing)
    return False

for normalized, normalized_compact, display in sorted(apps, key=lambda item: len(item[0]), reverse=True):
    normalized_phonetic = phonetic_key(normalized)
    if normalized and re.search(r"(^| )" + re.escape(normalized) + r"( |$)", phrase) and acceptable_strict_phrase(normalized):
        print(display)
        raise SystemExit(0)
    if normalized_compact and normalized_compact in phrase_compact and acceptable_strict_phrase(normalized):
        print(display)
        raise SystemExit(0)
    if normalized_phonetic and normalized_phonetic == phrase_phonetic and acceptable_strict_phrase(normalized):
        print(display)
        raise SystemExit(0)

ranked = []
for normalized, normalized_compact, display in apps:
    if strict_match and len(phrase_words) > len(normalized.split()) + 1:
        continue
    if min(len(phrase_compact), len(normalized_compact)) < 5:
        continue
    length_delta = abs(len(phrase_compact) - len(normalized_compact))
    if length_delta > max(2, len(normalized_compact) // 3):
        continue
    normalized_phonetic = phonetic_key(normalized)
    score = max(
        similarity(phrase, normalized),
        similarity(phrase_compact, normalized_compact),
        similarity(phrase_phonetic, normalized_phonetic),
    )
    if score >= 0.82:
        ranked.append((score, display))

ranked.sort(reverse=True)
if ranked and (len(ranked) == 1 or ranked[0][0] - ranked[1][0] >= 0.08):
    print(ranked[0][1])
    raise SystemExit(0)

if require_match:
    raise SystemExit(1)
print(raw.strip())
PY
}

activate_known_app() {
  app_name=$(ARTIFICER_VOICE_APP_MATCH_REQUIRED=1 ARTIFICER_VOICE_APP_STRICT=1 resolve_app_name "$1") || return 2
  activate_app "$app_name"
}

quit_app() {
  app_name=$1
  app_name=$(resolve_app_name "$app_name")
  osascript - "$app_name" <<'OSA' >/dev/null
on run argv
  tell application (item 1 of argv) to quit
end run
OSA
  message "Quit $app_name."
}

hide_app() {
  app_name=$1
  app_name=$(resolve_app_name "$app_name")
  osascript - "$app_name" <<'OSA' >/dev/null
on run argv
  tell application "System Events"
    set visible of process (item 1 of argv) to false
  end tell
end run
OSA
  message "Hid $app_name."
}

front_window_menu_item() {
  item_name=$1
  osascript - "$item_name" <<'OSA' >/dev/null
on run argv
  set targetItem to item 1 of argv
  tell application "System Events"
    set frontProcess to first application process whose frontmost is true
    tell frontProcess
      click menu item targetItem of menu "Window" of menu bar 1
    end tell
  end tell
end run
OSA
}

modifiers_script_text() {
  modifiers=$1
  out=""
  for word in $modifiers; do
    case "$word" in
      command|cmd)
        [ -z "$out" ] || out="$out, "
        out="${out}command down"
        ;;
      control|ctrl)
        [ -z "$out" ] || out="$out, "
        out="${out}control down"
        ;;
      option|alt)
        [ -z "$out" ] || out="$out, "
        out="${out}option down"
        ;;
      shift)
        [ -z "$out" ] || out="$out, "
        out="${out}shift down"
        ;;
    esac
  done
  [ -n "$out" ] || return 1
  printf '{%s}\n' "$out"
}

key_code_for() {
  case "$1" in
    escape|esc) printf '53\n' ;;
    return|enter) printf '36\n' ;;
    tab) printf '48\n' ;;
    space) printf '49\n' ;;
    delete|backspace) printf '51\n' ;;
    forward-delete|fwd-delete) printf '117\n' ;;
    left|arrow-left) printf '123\n' ;;
    right|arrow-right) printf '124\n' ;;
    down|arrow-down) printf '125\n' ;;
    up|arrow-up) printf '126\n' ;;
    home) printf '115\n' ;;
    end) printf '119\n' ;;
    page-up) printf '116\n' ;;
    page-down) printf '121\n' ;;
    grave|backtick) printf '50\n' ;;
    f1) printf '122\n' ;;
    f2) printf '120\n' ;;
    f3) printf '99\n' ;;
    f4) printf '118\n' ;;
    f5) printf '96\n' ;;
    f6) printf '97\n' ;;
    f7) printf '98\n' ;;
    f8) printf '100\n' ;;
    f9) printf '101\n' ;;
    f10) printf '109\n' ;;
    f11) printf '103\n' ;;
    f12) printf '111\n' ;;
    *) return 1 ;;
  esac
}

press_key_code() {
  code=$1
  modifiers=${2-}
  error_file=$(mktemp "${TMPDIR:-/tmp}/artificer-voice-osascript.XXXXXX")
  if using=$(modifiers_script_text "$modifiers" 2>/dev/null); then
    if ! osascript -e "tell application \"System Events\" to key code $code using $using" >"$error_file" 2>&1; then
      cat "$error_file"
      rm -f "$error_file"
      return 1
    fi
  else
    if ! osascript -e "tell application \"System Events\" to key code $code" >"$error_file" 2>&1; then
      cat "$error_file"
      rm -f "$error_file"
      return 1
    fi
  fi
  rm -f "$error_file"
}

press_keystroke() {
  key_text=$1
  modifiers=${2-}
  error_file=$(mktemp "${TMPDIR:-/tmp}/artificer-voice-osascript.XXXXXX")
  if using=$(modifiers_script_text "$modifiers" 2>/dev/null); then
    if ! osascript - "$key_text" "$using" >"$error_file" 2>&1 <<'OSA'
on run argv
  tell application "System Events" to keystroke (item 1 of argv) using (run script (item 2 of argv))
end run
OSA
    then
      cat "$error_file"
      rm -f "$error_file"
      return 1
    fi
  else
    if ! osascript - "$key_text" >"$error_file" 2>&1 <<'OSA'
on run argv
  tell application "System Events" to keystroke (item 1 of argv)
end run
OSA
    then
      cat "$error_file"
      rm -f "$error_file"
      return 1
    fi
  fi
  rm -f "$error_file"
}

send_system_media_key() {
  media_key=$1
  error_file=$(mktemp "${TMPDIR:-/tmp}/artificer-voice-media.XXXXXX")
  if command -v swift >/dev/null 2>&1; then
    if swift - "$media_key" >"$error_file" 2>&1 <<'SWIFT'
import AppKit

let keyNames: [String: Int] = [
  "volume-up": 0,
  "volume-down": 1,
  "mute": 7,
  "play-pause": 16,
  "next": 17,
  "previous": 18
]

guard CommandLine.arguments.count > 1, let key = keyNames[CommandLine.arguments[1]] else {
  fputs("unknown media key\n", stderr)
  exit(2)
}

func postMediaKey(_ key: Int, down: Bool) {
  let keyState = down ? 0x0a00 : 0x0b00
  let data1 = (key << 16) | keyState
  guard let event = NSEvent.otherEvent(
    with: .systemDefined,
    location: .zero,
    modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(keyState)),
    timestamp: 0,
    windowNumber: 0,
    context: nil,
    subtype: 8,
    data1: data1,
    data2: -1
  )?.cgEvent else {
    fputs("could not create media key event\n", stderr)
    exit(1)
  }
  event.post(tap: .cghidEventTap)
}

postMediaKey(key, down: true)
postMediaKey(key, down: false)
SWIFT
    then
      rm -f "$error_file"
      return 0
    fi
  fi

  if command -v cliclick >/dev/null 2>&1; then
    case "$media_key" in
      play-pause) cliclick_key=play-pause ;;
      next) cliclick_key=play-next ;;
      previous) cliclick_key=play-previous ;;
      volume-up) cliclick_key=volume-up ;;
      volume-down) cliclick_key=volume-down ;;
      mute) cliclick_key=mute ;;
      *) rm -f "$error_file"; return 1 ;;
    esac
    if cliclick "kp:$cliclick_key" >"$error_file" 2>&1; then
      rm -f "$error_file"
      return 0
    fi
  fi

  rm -f "$error_file"
  case "$media_key" in
    play-pause) perform_key f8 ;;
    previous) perform_key f7 ;;
    next) perform_key f9 ;;
    volume-up) perform_key f12 ;;
    volume-down) perform_key f11 ;;
    mute) perform_key f10 ;;
    *) return 1 ;;
  esac
}

perform_key() {
  key_name=$1
  modifiers=${2-}
  if code=$(key_code_for "$key_name" 2>/dev/null); then
    press_key_code "$code" "$modifiers"
  else
    press_keystroke "$key_name" "$modifiers"
  fi
}

parse_key_spec() {
  python3 - "$1" <<'PY'
import sys

spec = sys.argv[1] if len(sys.argv) > 1 else ""
spec = spec.replace("page up", "page-up")
spec = spec.replace("page down", "page-down")
spec = spec.replace("forward delete", "forward-delete")
spec = spec.replace("arrow up", "arrow-up")
spec = spec.replace("arrow down", "arrow-down")
spec = spec.replace("arrow left", "arrow-left")
spec = spec.replace("arrow right", "arrow-right")
words = [w for w in spec.split() if w]
mod_words = {"command", "cmd", "control", "ctrl", "option", "alt", "shift"}
mods = []
keys = []
for word in words:
    if word in mod_words and not keys:
        mods.append(word)
    else:
        keys.append(word)
if not keys:
    print("\t")
else:
    print(keys[-1] + "\t" + " ".join(mods))
PY
}

press_key_spec() {
  spec=$1
  parsed=$(parse_key_spec "$spec")
  key_name=$(printf '%s\n' "$parsed" | awk -F '	' '{print $1}')
  modifiers=$(printf '%s\n' "$parsed" | awk -F '	' '{print $2}')
  [ -n "$key_name" ] || return 1
  perform_key "$key_name" "$modifiers"
  message "Pressed $spec."
}

type_text() {
  text=$1
  [ -n "$text" ] || return 0
  if command -v cliclick >/dev/null 2>&1; then
    cliclick "t:$text" >/dev/null
    return 0
  fi
  if command -v pbcopy >/dev/null 2>&1 && command -v pbpaste >/dev/null 2>&1; then
    clip_file=$(mktemp "${TMPDIR:-/tmp}/artificer-voice-clip.XXXXXX")
    pbpaste > "$clip_file" 2>/dev/null || :
    printf '%s' "$text" | pbcopy
    perform_key v command
    sleep 0.08
    pbcopy < "$clip_file" 2>/dev/null || :
    rm -f "$clip_file"
  else
    osascript - "$text" <<'OSA' >/dev/null
on run argv
  tell application "System Events" to keystroke (item 1 of argv)
end run
OSA
  fi
}

dictation_text_from_phrase() {
  python3 - "$1" <<'PY'
import sys

words = (sys.argv[1] if len(sys.argv) > 1 else "").split()
multi = {
    ("new", "line"): "\n",
    ("new", "paragraph"): "\n\n",
    ("question", "mark"): "?",
    ("exclamation", "mark"): "!",
    ("exclamation", "point"): "!",
    ("full", "stop"): ".",
    ("open", "parenthesis"): "(",
    ("close", "parenthesis"): ")",
    ("open", "quote"): "\"",
    ("close", "quote"): "\"",
}
single = {
    "comma": ",",
    "period": ".",
    "colon": ":",
    "semicolon": ";",
    "dash": "-",
    "hyphen": "-",
    "slash": "/",
}
out = []
i = 0
capitalize_next = False
while i < len(words):
    pair = tuple(words[i:i + 2])
    if pair in multi:
        token = multi[pair]
        i += 2
    else:
        word = words[i]
        i += 1
        if word == "capital" and i < len(words):
            capitalize_next = True
            continue
        token = single.get(word, word)
    if capitalize_next and token.isalpha():
        token = token[:1].upper() + token[1:]
        capitalize_next = False
    if token in {",", ".", "?", "!", ":", ";"}:
        if out:
            out[-1] = out[-1].rstrip() + token + " "
        else:
            out.append(token + " ")
    elif token in {")", "\""}:
        if out:
            out[-1] = out[-1].rstrip() + token + " "
        else:
            out.append(token + " ")
    elif token in {"(", "\n", "\n\n"}:
        out.append(token)
    elif token == "-":
        if out:
            out[-1] = out[-1].rstrip() + "-"
        else:
            out.append("-")
    else:
        out.append(token + " ")
print("".join(out), end="")
PY
}

dictation_active() {
  [ -f "$dictation_file" ]
}

dictation_allowed() {
  case "${ARTIFICER_VOICE_DICTATION_ENABLED:-1}" in
    1|true|yes|on|enabled) return 0 ;;
    *) return 1 ;;
  esac
}

start_dictation() {
  dictation_allowed || {
    message "Voice dictation is disabled in Preferences."
    return 1
  }
  ensure_state_dir
  date +%s > "$dictation_file"
  say_async "Dictation on."
  message "Dictation mode on."
}

stop_dictation() {
  rm -f "$dictation_file"
  say_async "Dictation off."
  message "Dictation mode off."
}

handle_dictation_phrase() {
  phrase=$1
  dictation_allowed || {
    stop_dictation
    return 1
  }
  case "$phrase" in
    "stop dictation"|"stop dictating"|"end dictation"|"command mode"|"cancel dictation"|"stop listening")
      stop_dictation
      return 0
      ;;
    "start dictation"|"start listening"|"dictation mode"|"begin dictation")
      message "Dictation mode already on."
      return 0
      ;;
    "dictate")
      message "Dictation mode already on."
      return 0
      ;;
    "new line")
      type_text "$(printf '\n')"
      message "Typed newline."
      return 0
      ;;
    "new paragraph")
      type_text "$(printf '\n\n')"
      message "Typed paragraph break."
      return 0
      ;;
    "delete word")
      perform_key delete option
      message "Deleted word."
      return 0
      ;;
    "delete sentence"|"delete line")
      perform_key delete command
      message "Deleted line."
      return 0
      ;;
    "show numbers"|"show names")
      show_numbered_targets
      return 0
      ;;
    "hide numbers"|"hide grid")
      rm -f "$numbers_file"
      message "Hid voice targets."
      return 0
      ;;
    "show grid")
      show_grid_targets screen
      return 0
      ;;
    "show window grid")
      show_grid_targets window
      return 0
      ;;
    "click "[0-9]*)
      click_number "${phrase#click }" click
      return 0
      ;;
    "double click "[0-9]*)
      click_number "${phrase#double click }" double
      return 0
      ;;
    "right click "[0-9]*)
      click_number "${phrase#right click }" right
      return 0
      ;;
    "drag "*)
      parsed=$(python3 - "$phrase" <<'PY'
import re
import sys
m = re.match(r"drag ([0-9]+) to ([0-9]+)$", sys.argv[1])
if m:
    print(m.group(1), m.group(2))
PY
)
      [ -n "$parsed" ] || return 2
      drag_number_to_number $(printf '%s\n' "$parsed")
      return 0
      ;;
  esac
  case "$phrase" in
    "dictate "*) text_phrase=${phrase#dictate } ;;
    *) text_phrase=$phrase ;;
  esac
  text=$(dictation_text_from_phrase "$text_phrase")
  type_text "$text"
  message "Dictation text."
}

notification_text_now() {
  osascript <<'OSA' 2>/dev/null || true
set outText to ""
tell application "System Events"
  if exists process "Notification Center" then
    tell process "Notification Center"
      repeat with w in windows
        try
          set elementsList to entire contents of w
          repeat with e in elementsList
            try
              set candidate to name of e as text
              if candidate is not "" and outText does not contain candidate then set outText to outText & candidate & linefeed
            end try
            try
              set candidate to value of e as text
              if candidate is not "" and outText does not contain candidate then set outText to outText & candidate & linefeed
            end try
            try
              set candidate to description of e as text
              if candidate is not "" and outText does not contain candidate then set outText to outText & candidate & linefeed
            end try
          end repeat
        end try
      end repeat
    end tell
  end if
end tell
return outText
OSA
}

clean_notification_text() {
  awk '
    BEGIN { count = 0 }
    {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "")
      if ($0 == "") next
      if (tolower($0) ~ /^(notification center|close|clear all|options|actions)$/) next
      if (seen[$0]) next
      seen[$0] = 1
      count++
      printf "%s%s", (count == 1 ? "" : ". "), $0
      if (count >= 8) exit
    }
    END { if (count > 0) printf "\n" }
  '
}

cache_notification() {
  ensure_state_dir
  text=$(notification_text_now | clean_notification_text)
  [ -n "$text" ] || return 0
  printf '%s\n' "$text" > "$last_notification_file"
}

read_notification() {
  ensure_state_dir
  cache_notification || true
  text=""
  if [ -f "$last_notification_file" ]; then
    text=$(sed -n '1p' "$last_notification_file")
  fi
  if [ -z "$text" ]; then
    say_async "I do not see a notification to read."
    message "No visible or cached notification was available."
    return 1
  fi
  say_async "$text"
  message "Read notification: $text"
}

visible_targets_now() {
  osascript <<'OSA' 2>/dev/null || true
set outText to ""
tell application "System Events"
  set frontProcess to first application process whose frontmost is true
  tell frontProcess
    if not (exists window 1) then return ""
    set elementList to entire contents of window 1
    repeat with e in elementList
      try
        set roleName to role of e as text
        if roleName is "AXButton" or roleName is "AXCheckBox" or roleName is "AXRadioButton" or roleName is "AXPopUpButton" or roleName is "AXMenuButton" or roleName is "AXTextField" or roleName is "AXLink" then
          set posValue to position of e
          set sizeValue to size of e
          set xValue to (item 1 of posValue) + ((item 1 of sizeValue) / 2)
          set yValue to (item 2 of posValue) + ((item 2 of sizeValue) / 2)
          set labelValue to ""
          try
            set labelValue to name of e as text
          end try
          if labelValue is "" then
            try
              set labelValue to description of e as text
            end try
          end if
          if labelValue is not "" then set outText to outText & labelValue & tab & (xValue as integer) & tab & (yValue as integer) & linefeed
        end if
      end try
    end repeat
  end tell
end tell
return outText
OSA
}

save_numbered_targets() {
  ensure_state_dir
  visible_targets_now | awk -F '	' '
    NF >= 3 && $1 != "" {
      key = tolower($1) "|" $2 "|" $3
      if (seen[key]) next
      seen[key] = 1
      count++
      printf "%d\t%s\t%s\t%s\n", count, $1, $2, $3
      if (count >= 40) exit
    }
  ' > "$numbers_file"
  [ -s "$numbers_file" ]
}

save_grid_targets() {
  scope=$1
  ensure_state_dir
  if [ "$scope" = window ]; then
    bounds=$(
      osascript 2>/dev/null <<'OSA' || printf ''
tell application "System Events"
  set frontProcess to first application process whose frontmost is true
  tell frontProcess
    set posValue to position of window 1
    set sizeValue to size of window 1
    return ((item 1 of posValue) as text) & "," & ((item 2 of posValue) as text) & "," & (((item 1 of posValue) + (item 1 of sizeValue)) as text) & "," & (((item 2 of posValue) + (item 2 of sizeValue)) as text)
  end tell
end tell
OSA
    )
  else
    bounds=$(osascript -e 'tell application "Finder" to get bounds of window of desktop' 2>/dev/null || printf '')
  fi
  [ -n "$bounds" ] || return 1
  python3 - "$bounds" > "$numbers_file" <<'PY'
import sys

parts = [int(float(part.strip())) for part in sys.argv[1].split(",")[:4]]
left, top, right, bottom = parts
width = max(1, right - left)
height = max(1, bottom - top)
n = 1
for row in range(3):
    for col in range(3):
        x = left + int(width * (col + 0.5) / 3)
        y = top + int(height * (row + 0.5) / 3)
        print(f"{n}\tGrid {n}\t{x}\t{y}")
        n += 1
PY
}

show_numbered_targets() {
  if ! save_numbered_targets; then
    message "No clickable targets found."
    return 1
  fi
  summary=$(awk -F '	' 'NR <= 12 { printf "%s %s. ", $1, $2 }' "$numbers_file")
  notify_user "Artificer Voice Numbers" "$summary"
  say_async "$summary"
  message "Numbered visible controls."
}

show_grid_targets() {
  scope=$1
  save_grid_targets "$scope"
  summary=$(awk -F '	' '{ printf "%s. ", $1 }' "$numbers_file")
  notify_user "Artificer Voice Grid" "Say click 1 through click 9."
  say_async "Grid shown. Say click 1 through click 9."
  message "Numbered $scope grid: $summary"
}

target_coords() {
  number=$1
  awk -F '	' -v wanted="$number" '$1 == wanted { print $3 " " $4; found = 1; exit } END { exit found ? 0 : 1 }' "$numbers_file"
}

click_number() {
  number=$1
  click_kind=${2-click}
  [ -f "$numbers_file" ] || {
    message "No numbered targets are active."
    return 1
  }
  coords=$(target_coords "$number") || {
    message "No target numbered $number."
    return 1
  }
  x=$(printf '%s\n' "$coords" | awk '{print $1}')
  y=$(printf '%s\n' "$coords" | awk '{print $2}')
  command -v cliclick >/dev/null 2>&1 || {
    message "cliclick is required for numbered clicking."
    return 1
  }
  case "$click_kind" in
    double) cliclick "dc:$x,$y" >/dev/null ;;
    right) cliclick "rc:$x,$y" >/dev/null ;;
    *) cliclick "c:$x,$y" >/dev/null ;;
  esac
  message "Clicked $number."
}

drag_number_to_number() {
  from_number=$1
  to_number=$2
  [ -f "$numbers_file" ] || {
    message "No numbered targets are active."
    return 1
  }
  from_coords=$(target_coords "$from_number") || return 1
  to_coords=$(target_coords "$to_number") || return 1
  from_x=$(printf '%s\n' "$from_coords" | awk '{print $1}')
  from_y=$(printf '%s\n' "$from_coords" | awk '{print $2}')
  to_x=$(printf '%s\n' "$to_coords" | awk '{print $1}')
  to_y=$(printf '%s\n' "$to_coords" | awk '{print $2}')
  command -v cliclick >/dev/null 2>&1 || {
    message "cliclick is required for dragging."
    return 1
  }
  cliclick "dd:$from_x,$from_y" "dm:$to_x,$to_y" "du:$to_x,$to_y" >/dev/null
  message "Dragged $from_number to $to_number."
}

click_control_by_name() {
  target=$1
  osascript - "$target" <<'OSA' >/dev/null
on run argv
  set targetName to item 1 of argv
  tell application "System Events"
    set frontProcess to first application process whose frontmost is true
    tell frontProcess
      if not (exists window 1) then error "No front window"
      set elementList to entire contents of window 1
      repeat with e in elementList
        try
          set candidate to ""
          try
            set candidate to name of e as text
          end try
          if candidate is "" then
            try
              set candidate to description of e as text
            end try
          end if
          ignoring case
            if candidate is targetName then
              click e
              return
            end if
          end ignoring
        end try
      end repeat
      error "No visible control named " & targetName
    end tell
  end tell
end run
OSA
  message "Clicked $target."
}

move_pointer() {
  direction=$1
  amount=${2-80}
  case "$amount" in
    ''|*[!0-9]*) amount=80 ;;
  esac
  command -v cliclick >/dev/null 2>&1 || {
    message "cliclick is required for pointer movement."
    return 1
  }
  case "$direction" in
    up) cliclick "m:+0,-$amount" >/dev/null ;;
    down) cliclick "m:+0,+$amount" >/dev/null ;;
    left) cliclick "m:-$amount,+0" >/dev/null ;;
    right) cliclick "m:+$amount,+0" >/dev/null ;;
    *) return 1 ;;
  esac
  message "Moved pointer $direction."
}

canonical_no_arg_command_prefix() {
  python3 - "$1" <<'PY'
import re
import sys

phrase = sys.argv[1] if len(sys.argv) > 1 else ""
commands = [
    "go to the previous track",
    "go to the previous song",
    "skip to the next track",
    "skip to the next song",
    "go to previous track",
    "go to previous song",
    "go to next track",
    "go to next song",
    "play the previous track",
    "play the next track",
    "show all windows for this app",
    "show windows for this app",
    "show current app windows",
    "show application windows",
    "show the desktop",
    "toggle full screen",
    "switch to previous window",
    "switch to next window",
    "minimize this window",
    "minimise this window",
    "maximize this window",
    "maximise this window",
    "close this window",
    "play previous track",
    "play next track",
    "previous track",
    "previous song",
    "skip backwards",
    "skip backward",
    "skip to next track",
    "skip to next song",
    "skip tracks",
    "skip track",
    "skip this",
    "skip song",
    "next track",
    "next song",
    "pause it",
    "play it",
    "resume it",
    "play pause",
    "play or pause",
    "toggle playback",
    "toggle play pause",
    "toggle media",
    "start playback",
    "stop playback",
    "volume up",
    "volume down",
    "turn volume up",
    "turn volume down",
    "turn up volume",
    "turn down volume",
    "turn it up",
    "turn it down",
    "lower volume",
    "mute volume",
    "toggle mute",
    "mute it",
    "unmute it",
    "show all windows",
    "show open windows",
    "show every window",
    "window overview",
    "mission control",
    "app expose",
    "application expose",
    "show app windows",
    "show this app windows",
    "show desktop",
    "hide all windows",
    "hide windows",
    "reveal desktop",
    "close window",
    "close this",
    "minimize window",
    "minimise window",
    "minimize this",
    "minimise this",
    "zoom window",
    "zoom this window",
    "maximize window",
    "maximise window",
    "full screen",
    "enter full screen",
    "exit full screen",
    "go full screen",
    "leave full screen",
    "next window",
    "previous window",
    "prior window",
    "last window",
    "lock screen",
    "sleep screen",
    "turn off screen",
    "read that aloud",
    "read that please",
    "read it please",
    "read it",
    "read that",
    "what was that",
    "repeat the notification",
    "undo",
    "redo",
    "copy",
    "cut",
    "paste",
    "select all",
    "scroll down",
    "scroll up",
    "scroll left",
    "scroll right",
    "page down",
    "page up",
    "go to top",
    "go to bottom",
    "bottom",
    "top",
]

normalized = []
for command in commands:
    command = re.sub(r"\bthe\b", " ", command.lower())
    command = re.sub(r"[^a-z0-9 ]+", " ", command)
    command = re.sub(r"\s+", " ", command).strip()
    if command and command not in normalized:
        normalized.append(command)

for command in sorted(normalized, key=len, reverse=True):
    if phrase == command or phrase.startswith(command + " "):
        print(command)
        raise SystemExit(0)
raise SystemExit(1)
PY
}

handle_phrase() {
  phrase=$(normalize_phrase "$1")
  [ -n "$phrase" ] || return 2

  if dictation_active; then
    handle_dictation_phrase "$phrase"
    return 0
  fi

  if canonical_phrase=$(canonical_no_arg_command_prefix "$phrase" 2>/dev/null); then
    phrase=$canonical_phrase
  fi

  case "$phrase" in
    "read it"|"read that"|"read that aloud"|"can you read that"|"read that please"|"read it please"|"what was that"|"what did that say"|"what did that notification say"|"repeat the notification")
      read_notification
      return 0
      ;;
    "start dictation"|"start listening"|"dictation mode"|"begin dictation"|"dictate")
      dictation_allowed || return 2
      start_dictation
      return 0
      ;;
    "start listening "*)
      dictation_allowed || return 2
      start_dictation >/dev/null
      text=$(dictation_text_from_phrase "${phrase#start listening }")
      type_text "$text"
      message "Dictation mode on. Dictated text."
      return 0
      ;;
    "stop dictation"|"stop dictating"|"stop listening"|"end dictation"|"command mode")
      stop_dictation
      return 0
      ;;
    "dictate "*)
      dictation_allowed || return 2
      start_dictation >/dev/null
      text=$(dictation_text_from_phrase "${phrase#dictate }")
      type_text "$text"
      message "Dictation mode on. Dictated text."
      return 0
      ;;
    "show numbers"|"show names")
      show_numbered_targets
      return 0
      ;;
    "hide numbers"|"hide grid")
      rm -f "$numbers_file"
      message "Hid voice targets."
      return 0
      ;;
    "show grid")
      show_grid_targets screen
      return 0
      ;;
    "show window grid")
      show_grid_targets window
      return 0
      ;;
    "click "[0-9]*)
      click_number "${phrase#click }" click
      return 0
      ;;
    "double click "[0-9]*)
      click_number "${phrase#double click }" double
      return 0
      ;;
    "right click "[0-9]*)
      click_number "${phrase#right click }" right
      return 0
      ;;
    "drag "*)
      parsed=$(python3 - "$phrase" <<'PY'
import re
import sys
m = re.match(r"drag ([0-9]+) to ([0-9]+)$", sys.argv[1])
if m:
    print(m.group(1), m.group(2))
PY
)
      [ -n "$parsed" ] || return 2
      drag_number_to_number $(printf '%s\n' "$parsed")
      return 0
      ;;
    "click "*)
      click_control_by_name "${phrase#click }"
      return 0
      ;;
    "press "*)
      press_key_spec "${phrase#press }"
      return 0
      ;;
    "undo")
      perform_key z command
      message "Undo."
      return 0
      ;;
    "redo")
      perform_key z "command shift"
      message "Redo."
      return 0
      ;;
    "copy")
      perform_key c command
      message "Copy."
      return 0
      ;;
    "cut")
      perform_key x command
      message "Cut."
      return 0
      ;;
    "paste")
      perform_key v command
      message "Paste."
      return 0
      ;;
    "select all")
      perform_key a command
      message "Select all."
      return 0
      ;;
    "delete word")
      perform_key delete option
      message "Deleted word."
      return 0
      ;;
    "delete sentence"|"delete line")
      perform_key delete command
      message "Deleted line."
      return 0
      ;;
    "scroll down"|"page down")
      perform_key page-down
      message "Scrolled down."
      return 0
      ;;
    "scroll up"|"page up")
      perform_key page-up
      message "Scrolled up."
      return 0
      ;;
    "scroll left")
      perform_key left shift
      message "Scrolled left."
      return 0
      ;;
    "scroll right")
      perform_key right shift
      message "Scrolled right."
      return 0
      ;;
    "top"|"go to top")
      perform_key up command
      message "Went to top."
      return 0
      ;;
    "bottom"|"go to bottom")
      perform_key down command
      message "Went to bottom."
      return 0
      ;;
    "play"|"play it"|"pause"|"pause it"|"resume"|"resume it"|"play pause"|"play or pause"|"toggle playback"|"toggle play pause"|"toggle media"|"start playback"|"stop playback")
      send_system_media_key play-pause
      message "Toggled playback."
      return 0
      ;;
    "next track"|"next song"|"skip track"|"skip tracks"|"skip this"|"skip it"|"skip song"|"skip ahead"|"go next"|"go to next track"|"go to next song"|"go to next"|"go to next one"|"go to next tune"|"go to next item"|"go to the next track"|"go to the next song"|"go to the next one"|"skip to next track"|"skip to next song"|"skip to the next track"|"skip to the next song"|"play next"|"play next track"|"play the next track")
      send_system_media_key next
      message "Next track."
      return 0
      ;;
    "previous track"|"previous song"|"last track"|"last song"|"back track"|"back a track"|"go back"|"go back a track"|"go previous"|"go to previous"|"go to previous track"|"go to previous song"|"go to the previous track"|"go to the previous song"|"skip back"|"skip backwards"|"skip backward"|"play previous"|"play previous track"|"play the previous track")
      send_system_media_key previous
      message "Previous track."
      return 0
      ;;
    "volume up"|"turn volume up"|"turn up volume"|"turn it up"|"louder")
      send_system_media_key volume-up
      message "Volume up."
      return 0
      ;;
    "volume down"|"turn volume down"|"turn down volume"|"turn it down"|"quieter"|"lower volume")
      send_system_media_key volume-down
      message "Volume down."
      return 0
      ;;
    "mute"|"mute it"|"mute volume"|"unmute"|"unmute it"|"toggle mute")
      send_system_media_key mute
      message "Toggled mute."
      return 0
      ;;
    "close"|"close window"|"close this"|"close this window")
      perform_key w command
      message "Closed window."
      return 0
      ;;
    "minimize"|"minimise"|"minimize window"|"minimise window"|"minimize this"|"minimise this"|"minimize this window"|"minimise this window")
      perform_key m command
      message "Minimized window."
      return 0
      ;;
    "zoom"|"zoom window"|"zoom this window"|"maximize"|"maximise"|"maximize window"|"maximise window"|"maximize this window"|"maximise this window")
      front_window_menu_item Zoom
      message "Zoomed window."
      return 0
      ;;
    "full screen"|"enter full screen"|"exit full screen"|"toggle full screen"|"go full screen"|"leave full screen")
      perform_key f "control command"
      message "Toggled full screen."
      return 0
      ;;
    "next window"|"switch window"|"switch to next window"|"cycle windows"|"cycle window")
      perform_key grave command
      message "Next window."
      return 0
      ;;
    "previous window"|"prior window"|"last window"|"switch to previous window"|"switch to prior window")
      perform_key grave "command shift"
      message "Previous window."
      return 0
      ;;
    "show desktop"|"show the desktop"|"desktop"|"hide all windows"|"hide windows"|"reveal desktop")
      perform_key f11
      message "Show desktop."
      return 0
      ;;
    "mission control"|"show all windows"|"all windows"|"show windows"|"show open windows"|"show every window"|"overview"|"window overview")
      perform_key up control
      message "Mission Control."
      return 0
      ;;
    "app expose"|"application expose"|"show app windows"|"show application windows"|"show current app windows"|"show this app windows"|"show windows for this app"|"show all windows for this app")
      perform_key down control
      message "App Expose."
      return 0
      ;;
    "lock screen")
      perform_key q "control command"
      message "Locked screen."
      return 0
      ;;
    "sleep screen"|"turn off screen")
      pmset displaysleepnow >/dev/null
      message "Slept displays."
      return 0
      ;;
    "move pointer up"|"move mouse up")
      move_pointer up
      return 0
      ;;
    "move pointer down"|"move mouse down")
      move_pointer down
      return 0
      ;;
    "move pointer left"|"move mouse left")
      move_pointer left
      return 0
      ;;
    "move pointer right"|"move mouse right")
      move_pointer right
      return 0
      ;;
    "move pointer up "*|"move mouse up "*)
      move_pointer up "${phrase##* }"
      return 0
      ;;
    "move pointer down "*|"move mouse down "*)
      move_pointer down "${phrase##* }"
      return 0
      ;;
    "move pointer left "*|"move mouse left "*)
      move_pointer left "${phrase##* }"
      return 0
      ;;
    "move pointer right "*|"move mouse right "*)
      move_pointer right "${phrase##* }"
      return 0
      ;;
    "switch to "*)
      activate_app "${phrase#switch to }"
      return 0
      ;;
    "to "*)
      activate_known_app "${phrase#to }"
      return 0
      ;;
    "open "*)
      activate_app "${phrase#open }"
      return 0
      ;;
    "launch "*)
      activate_app "${phrase#launch }"
      return 0
      ;;
    "quit "*)
      quit_app "${phrase#quit }"
      return 0
      ;;
    "hide "*)
      hide_app "${phrase#hide }"
      return 0
      ;;
    "show "*)
      activate_app "${phrase#show }"
      return 0
      ;;
  esac

  return 2
}

case "${1-}" in
  --help|--usage|-h)
    usage
    ;;
  cache-notification)
    cache_notification || true
    ;;
  dictation-active)
    dictation_active
    ;;
  handle)
    shift
    handle_phrase "${1-}"
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac
