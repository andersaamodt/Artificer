#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/artificer-voice-builtins-test.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT INT HUP TERM

home_dir="$tmp_dir/home"
bin_dir="$tmp_dir/bin"
app_dir="$tmp_dir/Applications"
core_dir="$tmp_dir/core"
log_file="$tmp_dir/actions.log"
clipboard_file="$tmp_dir/clipboard.txt"
mkdir -p "$home_dir/.config/artificer" "$bin_dir" "$app_dir/Safari.app" "$app_dir/Codex.app" "$app_dir/Counterspell.app" "$core_dir/hosted-web/scripts" "$core_dir/hosted-web/cgi"
: > "$log_file"
: > "$clipboard_file"

cat > "$home_dir/.config/artificer/ui-prefs.env" <<'PREFS'
voice_automations=1
voice_automation_sound=0
voice_builtin_commands=1
voice_dictation_commands=1
voice_automation_llm_prompts=0
voice_automation_llm_actions=0
PREFS

cat > "$bin_dir/open" <<EOF
#!/bin/sh
printf 'open %s\n' "\$*" >> "$log_file"
exit 0
EOF

cat > "$bin_dir/osascript" <<EOF
#!/bin/sh
script_text=''
if [ "\${1-}" = "-" ] || [ "\$#" -eq 0 ]; then
  script_text=\$(cat 2>/dev/null || true)
fi
printf 'osascript %s\n' "\$*" >> "$log_file"
if [ -n "\${ARTIFICER_STUB_OSASCRIPT_DENY_KEYSTROKES-}" ] && printf '%s %s\n' "\$*" "\$script_text" | grep -q 'keystroke\\|key code'; then
  printf '%s\n' '50:112: execution error: System Events got an error: osascript is not allowed to send keystrokes. (1002)'
  exit 1
elif printf '%s %s\n' "\$*" "\$script_text" | grep -q 'Finder'; then
  printf '%s\n' '0, 0, 900, 900'
elif [ -n "\${ARTIFICER_STUB_NOTIFICATION-}" ]; then
  printf '%s\n' "\$ARTIFICER_STUB_NOTIFICATION"
fi
exit 0
EOF

cat > "$bin_dir/swift" <<EOF
#!/bin/sh
script_text=\$(cat 2>/dev/null || true)
printf 'swift %s\n' "\$*" >> "$log_file"
[ -z "\${ARTIFICER_STUB_SWIFT_FAIL-}" ] || exit 1
if printf '%s\n' "\$script_text" | grep -q 'VoiceCommandToastWindow'; then
  printf 'toast %s\n' "\$*" >> "$log_file"
  exit 0
fi
printf '%s\n' "\$script_text" | grep -q 'postMediaKey' || exit 1
exit 0
EOF

cat > "$bin_dir/say" <<EOF
#!/bin/sh
printf 'say %s\n' "\$*" >> "$log_file"
exit 0
EOF

cat > "$bin_dir/afplay" <<EOF
#!/bin/sh
printf 'afplay %s\n' "\$*" >> "$log_file"
exit 0
EOF

cat > "$bin_dir/pmset" <<EOF
#!/bin/sh
printf 'pmset %s\n' "\$*" >> "$log_file"
exit 0
EOF

cat > "$bin_dir/cliclick" <<EOF
#!/bin/sh
printf 'cliclick %s\n' "\$*" >> "$log_file"
exit 0
EOF

cat > "$bin_dir/pbcopy" <<EOF
#!/bin/sh
cat > "$clipboard_file"
printf 'pbcopy %s\n' "\$(cat "$clipboard_file")" >> "$log_file"
exit 0
EOF

cat > "$bin_dir/pbpaste" <<EOF
#!/bin/sh
cat "$clipboard_file"
exit 0
EOF

cat > "$bin_dir/local-latency-action" <<EOF
#!/bin/sh
sleep 0.05
printf '%s\n' 'local-action' >> "$log_file"
exit 0
EOF

chmod +x "$bin_dir"/*

cat > "$core_dir/hosted-web/cgi/artificer-api" <<'EOF'
#!/bin/sh
printf 'Content-Type: application/json\n\n{"success":true}\n'
EOF

cat > "$core_dir/hosted-web/scripts/artificer-runtime-client" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >> "$log_file"
case "\$1 \$2" in
  "session create")
    printf '{"success":true,"session":{"id":"conversation-voice","workspace_id":"workspace-voice","title":"Voice","model":"","created":1,"updated":1,"queue":{}}}\n'
    ;;
  "session message")
    printf '{"success":true,"session":{"id":"conversation-voice","workspace_id":"workspace-voice","title":"Voice","model":"","created":1,"updated":2,"queue":{}}}\n'
    ;;
  "session run-next")
    printf '{"success":true,"session":{"id":"conversation-voice","workspace_id":"workspace-voice","title":"Voice","model":"","created":1,"updated":3,"queue":{}}}\n'
    ;;
  *)
    printf '{"success":true}\n'
    ;;
esac
EOF

chmod +x "$core_dir/hosted-web/cgi/artificer-api" "$core_dir/hosted-web/scripts/artificer-runtime-client"

run_voice() {
  HOME="$home_dir" \
  XDG_CONFIG_HOME="$home_dir/.config" \
  ARTIFICER_NATIVE_STATE_ROOT="$tmp_dir/state" \
  ARTIFICER_CORE_ROOT="$core_dir" \
  ARTIFICER_VOICE_APP_DIRS="$app_dir" \
  PATH="$bin_dir:/usr/bin:/bin" \
  sh "$repo_root/scripts/artificer-voice-automations.sh" handle-text "$1"
}

dictation_active() {
  HOME="$home_dir" \
  XDG_CONFIG_HOME="$home_dir/.config" \
  ARTIFICER_NATIVE_STATE_ROOT="$tmp_dir/state" \
  PATH="$bin_dir:/usr/bin:/bin" \
  sh "$repo_root/scripts/artificer-voice-builtins.sh" dictation-active >/dev/null 2>&1
}

run_voice "switch to Safari" | grep -q '"status":"triggered"' || {
  printf '%s\n' "switch-to app phrase should trigger a built-in command" >&2
  exit 1
}
grep -q 'open -a Safari' "$log_file" || {
  printf '%s\n' "switch-to app phrase should activate the named app" >&2
  exit 1
}

: > "$log_file"
run_voice "switch to Codex switch to Codex desktop" | grep -q '"status":"triggered"' || {
  printf '%s\n' "duplicated switch-to app phrase should still trigger a built-in command" >&2
  exit 1
}
grep -q 'open -a Codex' "$log_file" || {
  printf '%s\n' "duplicated Codex phrase should resolve to the installed Codex app" >&2
  exit 1
}

: > "$log_file"
run_voice "switch to safary" | grep -q '"status":"triggered"' || {
  printf '%s\n' "fuzzy app matching should tolerate small transcription edits" >&2
  exit 1
}
grep -q 'open -a Safari' "$log_file" || {
  printf '%s\n' "small app-name edit should resolve to the closest installed app" >&2
  exit 1
}

: > "$log_file"
run_voice "to counter spell" | grep -q '"status":"listening"' || {
  printf '%s\n' "bare to app phrase should not trigger app switching" >&2
  exit 1
}
if grep -q '^open ' "$log_file"; then
  printf '%s\n' "bare to app phrase should not open an app" >&2
  exit 1
fi

: > "$log_file"
run_voice "switch to counter spell" | grep -q '"status":"triggered"' || {
  printf '%s\n' "explicit switch-to app phrase should still trigger when it names an installed app" >&2
  exit 1
}
grep -q 'open -a Counterspell' "$log_file" || {
  printf '%s\n' "spaced Counterspell recognition should resolve to the installed Counterspell app" >&2
  exit 1
}

: > "$log_file"
run_voice "to nowhere" | grep -q '"status":"listening"' || {
  printf '%s\n' "bare to grammar should not trigger app switching" >&2
  exit 1
}
if grep -q '^open ' "$log_file"; then
  printf '%s\n' "unknown dropped switch-to app phrase should not open an app" >&2
  exit 1
fi

: > "$log_file"
run_voice "switch to choose application" | grep -q '"status":"listening"' || {
  printf '%s\n' "unknown switch-to app phrase should stay unmatched instead of falling back to macOS app selection" >&2
  exit 1
}
if grep -q '^open \|^osascript ' "$log_file"; then
  printf '%s\n' "unknown switch-to app phrase should not run open -a or AppleScript" >&2
  exit 1
fi

: > "$log_file"
run_voice "open nowhere" | grep -q '"status":"listening"' || {
  printf '%s\n' "unknown open app phrase should stay unmatched instead of falling back to macOS app selection" >&2
  exit 1
}
if grep -q '^open \|^osascript ' "$log_file"; then
  printf '%s\n' "unknown open app phrase should not run open -a or AppleScript" >&2
  exit 1
fi

: > "$log_file"
run_voice "to unleash it in our hearts i think" | grep -q '"status":"listening"' || {
  printf '%s\n' "ambient video speech starting with to should not trigger an app switch" >&2
  exit 1
}
if grep -q '^open ' "$log_file"; then
  printf '%s\n' "ambient video speech should not open an app through fuzzy dropped switch-to matching" >&2
  exit 1
fi

: > "$log_file"
run_voice "become an art critic" | grep -q '"status":"listening"' || {
  printf '%s\n' "ambient phrase containing a short app name should not trigger an app switch" >&2
  exit 1
}
if grep -q '^open ' "$log_file"; then
  printf '%s\n' "ambient phrase containing art should not open The Art" >&2
  exit 1
fi

run_voice "show grid" >/dev/null
run_voice "click 5" >/dev/null
grep -q 'cliclick c:450,450' "$log_file" || {
  printf '%s\n' "show grid followed by click 5 should click the center grid cell" >&2
  exit 1
}

: > "$log_file"
run_voice "play it" | grep -q '"status":"triggered"' || {
  printf '%s\n' "play it should trigger a built-in media command" >&2
  exit 1
}
grep -q 'swift - play it' "$log_file" || {
  printf '%s\n' "play it should post a system media key" >&2
  exit 1
}
sleep 0.2
grep -q 'toast - play it' "$log_file" || {
  printf '%s\n' "recognized built-in commands should show a global toast with the heard phrase" >&2
  exit 1
}

cat > "$home_dir/.config/artificer/ui-prefs.env" <<'PREFS'
voice_automations=1
voice_automation_sound=0
voice_builtin_commands=1
voice_dictation_commands=1
voice_automation_llm_prompts=1
voice_automation_llm_actions=0
selected_workspace_id=workspace-voice
PREFS
: > "$log_file"
run_voice "Artificer, play it" | grep -q '"last_action":"builtin"' || {
  printf '%s\n' "addressed built-in commands should trigger the built-in instead of creating a thread" >&2
  exit 1
}
grep -q 'swift - play it' "$log_file" || {
  printf '%s\n' "addressed play it should post a system media key" >&2
  exit 1
}
if grep -q '^session create ' "$log_file"; then
  printf '%s\n' "addressed built-in commands should not create a new Artificer thread" >&2
  exit 1
fi

: > "$log_file"
run_voice "Artificer, explain the build status" | grep -q '"last_action":"llm-prompt"' || {
  printf '%s\n' "wake phrase prompt should queue an Artificer LLM prompt" >&2
  exit 1
}
grep -q 'session create --workspace-id workspace-voice --title explain the build status --model' "$log_file" || {
  printf '%s\n' "wake phrase prompt should create a fresh Artificer thread" >&2
  exit 1
}
grep -q 'selected_conversation_id=conversation-voice' "$home_dir/.config/artificer/ui-prefs.env" || {
  printf '%s\n' "wake phrase prompt should persist the newly selected thread" >&2
  exit 1
}
sleep 0.2
grep -q 'toast - explain the build status' "$log_file" || {
  printf '%s\n' "wake phrase prompt should show a global toast with the heard prompt" >&2
  exit 1
}

cat > "$home_dir/.config/artificer/ui-prefs.env" <<'PREFS'
voice_automations=1
voice_automation_sound=0
voice_builtin_commands=1
voice_dictation_commands=1
voice_automation_llm_prompts=0
voice_automation_llm_actions=0
PREFS

ARTIFICER_STUB_NOTIFICATION='Messages
Alice
Dinner is ready' run_voice "read it" >/dev/null
run_voice "read it" >/dev/null
grep -q 'say Messages. Alice. Dinner is ready' "$log_file" || {
  printf '%s\n' "read it should read the cached notification text" >&2
  exit 1
}

run_voice "start dictation" >/dev/null
run_voice "hello comma world" >/dev/null
run_voice "stop dictation" >/dev/null
grep -q 'cliclick t:hello, world' "$log_file" || {
  printf '%s\n' "dictation mode should type through cliclick when it is available" >&2
  exit 1
}

run_voice "start listening" >/dev/null
run_voice "listening phrase period" >/dev/null
run_voice "show grid" >/dev/null
run_voice "click 5" >/dev/null
run_voice "stop listening" >/dev/null
grep -q 'cliclick t:listening phrase.' "$log_file" || {
  printf '%s\n' "start listening should enter dictation mode until stop listening" >&2
  exit 1
}
grep -q 'cliclick c:450,450' "$log_file" || {
  printf '%s\n' "show grid and click should still work while dictation mode is active" >&2
  exit 1
}

run_voice "dictate" >/dev/null
dictation_active || {
  printf '%s\n' "bare dictate should start dictation mode" >&2
  exit 1
}
run_voice "stop listening" >/dev/null
run_voice "dictate here is a sentence" >/dev/null
dictation_active || {
  printf '%s\n' "dictate with inline text should leave dictation mode active" >&2
  exit 1
}
run_voice "and it continues period" >/dev/null
run_voice "stop dictating" >/dev/null
if dictation_active; then
  printf '%s\n' "stop dictating should leave dictation mode" >&2
  exit 1
fi
grep -q 'cliclick t:here is a sentence' "$log_file" || {
  printf '%s\n' "dictate with inline text should type the inline phrase immediately" >&2
  exit 1
}
grep -q 'cliclick t:and it continues.' "$log_file" || {
  printf '%s\n' "dictate with inline text should keep dictating follow-on phrases" >&2
  exit 1
}

cat > "$home_dir/.config/artificer/ui-prefs.env" <<'EOF'
voice_automations=1
voice_automation_sound=1
voice_builtin_commands=1
voice_dictation_commands=1
voice_automation_llm_prompts=0
voice_automation_llm_actions=0
EOF
: > "$log_file"
run_voice "start listening" >/dev/null
sleep 0.5
: > "$log_file"
run_voice "background fan word" >/dev/null
sleep 0.1
if grep -q '^afplay ' "$log_file"; then
  printf '%s\n' "ordinary dictated text should not play the recognized-command sound" >&2
  exit 1
fi
run_voice "stop listening" >/dev/null

unmatched_json=$(run_voice "you")
printf '%s\n' "$unmatched_json" | grep -q '"status":"listening"' || {
  printf '%s\n' "unmatched phrases should leave voice automations listening" >&2
  exit 1
}
printf '%s\n' "$unmatched_json" | grep -q 'Say artificer first' || {
  printf '%s\n' "unmatched non-built-in phrases should ask for the configured address phrase instead of reporting a built-in failure" >&2
  exit 1
}
printf '%s\n' "$unmatched_json" | grep -q '"last_action":"unmatched"' || {
  printf '%s\n' "unmatched phrases should not keep the previous built-in action label" >&2
  exit 1
}

cat > "$home_dir/.config/artificer/ui-prefs.env" <<EOF
voice_automations=1
voice_automation_sound=1
voice_builtin_commands=1
voice_dictation_commands=1
voice_automation_llm_prompts=1
voice_automation_llm_actions=0
voice_wake_phrases=artificer, hey artificer
selected_workspace_id=workspace-voice
voice_local_action_1_name=Latency check
voice_local_action_1_command=$bin_dir/local-latency-action
voice_local_action_1_phrases=latency check, main screen turn on
EOF
: > "$log_file"
run_voice "latency check" | grep -q '"status":"listening"' || {
  printf '%s\n' "local actions should require a wake phrase" >&2
  exit 1
}
if grep -q '^local-action$' "$log_file"; then
  printf '%s\n' "local action without wake phrase should not run" >&2
  exit 1
fi

: > "$log_file"
run_voice "artificer latency check" >/dev/null
sleep 0.1
first_feedback_lines=$(grep -E '^(afplay|local-action)' "$log_file" | head -2 | tr '\n' ' ')
case "$first_feedback_lines" in
  afplay*" local-action "*) ;;
  *)
    printf '%s\n' "recognized-command sound should start before a matched local action runs" >&2
    printf '%s\n' "$first_feedback_lines" >&2
    exit 1
    ;;
esac
if grep -q '^session create ' "$log_file"; then
  printf '%s\n' "addressed local actions should not create a new Artificer thread" >&2
  exit 1
fi

: > "$log_file"
run_voice "hey artificer uh latency check now" | grep -q '"status":"triggered"' || {
  printf '%s\n' "wake-gated local action phrases should tolerate extra recognized words around the command" >&2
  exit 1
}
grep -q '^local-action$' "$log_file" || {
  printf '%s\n' "noisy wake-gated local action phrase should run the configured command" >&2
  exit 1
}

: > "$log_file"
run_voice "artificer mainscreen turn on" | grep -q '"status":"triggered"' || {
  printf '%s\n' "mainscreen recognition should implicitly match wake-gated main screen local action phrases" >&2
  exit 1
}

: > "$log_file"
run_voice "artificer latency checks" | grep -q '"status":"triggered"' || {
  printf '%s\n' "wake-gated custom phrase matching should tolerate small transcription edits" >&2
  exit 1
}
grep -q '^local-action$' "$log_file" || {
  printf '%s\n' "near-match custom phrase should run the configured command" >&2
  exit 1
}

: > "$log_file"
run_voice "you" | grep -q '"status":"listening"' || {
  printf '%s\n' "short stray recognition should not trigger a local action" >&2
  exit 1
}
if grep -q '^local-action$' "$log_file"; then
  printf '%s\n' "short stray recognition should not run the local action" >&2
  exit 1
fi

cat > "$home_dir/.config/artificer/ui-prefs.env" <<'EOF'
voice_automations=1
voice_automation_sound=0
voice_builtin_commands=1
voice_dictation_commands=1
voice_automation_llm_prompts=0
voice_automation_llm_actions=0
voice_wake_phrases=computer, assistant
EOF
custom_wake_json=$(run_voice "you")
printf '%s\n' "$custom_wake_json" | grep -q 'Say computer first' || {
  printf '%s\n' "unmatched phrases should name the configured address phrase, not a hardcoded one" >&2
  exit 1
}

: > "$log_file"
run_voice "play it" | grep -q '"status":"triggered"' || {
  printf '%s\n' "play it should trigger the built-in media play/pause action" >&2
  exit 1
}
grep -q 'swift - play-pause' "$log_file" || {
  printf '%s\n' "play it should send the native system play/pause media key event" >&2
  exit 1
}

: > "$log_file"
run_voice "play it play the music" | grep -q '"status":"triggered"' || {
  printf '%s\n' "play it followed by extra recognized words should still trigger play/pause" >&2
  exit 1
}
grep -q 'swift - play-pause' "$log_file" || {
  printf '%s\n' "play it with trailing words should send the system play/pause media key" >&2
  exit 1
}

: > "$log_file"
run_voice "pause it" | grep -q '"status":"triggered"' || {
  printf '%s\n' "pause it should trigger the built-in media play/pause action" >&2
  exit 1
}
grep -q 'swift - play-pause' "$log_file" || {
  printf '%s\n' "pause it should send the native system play/pause media key event" >&2
  exit 1
}

: > "$log_file"
run_voice "pause it now please" | grep -q '"status":"triggered"' || {
  printf '%s\n' "pause it followed by extra recognized words should still trigger play/pause" >&2
  exit 1
}
grep -q 'swift - play-pause' "$log_file" || {
  printf '%s\n' "pause it with trailing words should send the system play/pause media key" >&2
  exit 1
}

: > "$log_file"
run_voice "i want to play it" | grep -q '"status":"listening"' || {
  printf '%s\n' "embedded media command words should not trigger without a command prefix" >&2
  exit 1
}
if grep -q 'swift - play-pause\|cliclick kp:play-pause' "$log_file"; then
  printf '%s\n' "embedded media command words should not send a media key" >&2
  exit 1
fi

: > "$log_file"
run_voice "skip to the next track" | grep -q '"status":"triggered"' || {
  printf '%s\n' "skip to the next track should trigger the built-in next-track action" >&2
  exit 1
}
grep -q 'swift - next' "$log_file" || {
  printf '%s\n' "skip to the next track should send the native system next-track media key event" >&2
  exit 1
}

: > "$log_file"
run_voice "skip tracks" | grep -q '"status":"triggered"' || {
  printf '%s\n' "skip tracks should trigger the built-in next-track action" >&2
  exit 1
}
grep -q 'swift - next' "$log_file" || {
  printf '%s\n' "skip tracks should send the native system next-track media key event" >&2
  exit 1
}

: > "$log_file"
run_voice "go to the previous track" | grep -q '"status":"triggered"' || {
  printf '%s\n' "go to the previous track should trigger the built-in previous-track action" >&2
  exit 1
}
grep -q 'swift - previous' "$log_file" || {
  printf '%s\n' "go to the previous track should send the native system previous-track media key event" >&2
  exit 1
}

: > "$log_file"
ARTIFICER_STUB_SWIFT_FAIL=1 run_voice "pause it" | grep -q '"status":"triggered"' || {
  printf '%s\n' "pause it should still trigger when the native Swift media helper fails" >&2
  exit 1
}
grep -q 'cliclick kp:play-pause' "$log_file" || {
  printf '%s\n' "pause it should fall back to cliclick when the native media helper fails" >&2
  exit 1
}

: > "$log_file"
run_voice "show all windows" | grep -q '"status":"triggered"' || {
  printf '%s\n' "show all windows should trigger Mission Control" >&2
  exit 1
}
grep -q 'osascript -e tell application "System Events" to key code 126 using {control down}' "$log_file" || {
  printf '%s\n' "show all windows should send the Mission Control keyboard shortcut" >&2
  exit 1
}

: > "$log_file"
run_voice "show app windows" | grep -q '"status":"triggered"' || {
  printf '%s\n' "show app windows should trigger App Expose" >&2
  exit 1
}
grep -q 'osascript -e tell application "System Events" to key code 125 using {control down}' "$log_file" || {
  printf '%s\n' "show app windows should send the App Expose keyboard shortcut" >&2
  exit 1
}

: > "$log_file"
run_voice "show the desktop" | grep -q '"status":"triggered"' || {
  printf '%s\n' "show the desktop should trigger Show Desktop" >&2
  exit 1
}
grep -q 'osascript -e tell application "System Events" to key code 103' "$log_file" || {
  printf '%s\n' "show the desktop should send the Show Desktop keyboard shortcut" >&2
  exit 1
}

permission_json=$(
  ARTIFICER_STUB_OSASCRIPT_DENY_KEYSTROKES=1 run_voice "minimize window"
)
printf '%s\n' "$permission_json" | grep -q '"status":"waiting"' || {
  printf '%s\n' "Accessibility permission failures should leave voice automations waiting, not generically errored" >&2
  exit 1
}
printf '%s\n' "$permission_json" | grep -q 'Allow artificer-native in Accessibility' || {
  printf '%s\n' "Accessibility permission failures should name the required permission" >&2
  exit 1
}

run_voice "" | grep -q '"last_phrase":""' || {
  printf '%s\n' "empty listener text should clear stale last phrase status" >&2
  exit 1
}

grep -q 'voice_builtin_commands' "$repo_root/scripts/artificer-native-backend.sh" || {
  printf '%s\n' "native backend should persist built-in voice command preference" >&2
  exit 1
}

grep -q 'voice_dictation_commands' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native Preferences should expose voice dictation preference" >&2
  exit 1
}

grep -q 'voice_automation_sound_output' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native Preferences should expose recognized-command sound output selection" >&2
  exit 1
}

for visible_phrase in 'play it' 'pause it' 'skip tracks' 'show all windows' 'show app windows' 'show the desktop'; do
  grep -q "$visible_phrase" "$repo_root/templates/macos/App.swift.template" || {
    printf '%s\n' "native Voice Control tab should list built-in phrase: $visible_phrase" >&2
    exit 1
  }
  grep -q "$visible_phrase" "$repo_root/generated/macos/Sources/App/App.swift" || {
    printf '%s\n' "generated native Voice Control tab should list built-in phrase: $visible_phrase" >&2
    exit 1
  }
done

grep -q 'Media playback' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native Voice Control tab should include a media playback command row" >&2
  exit 1
}

grep -q 'voice-audio-outputs' "$repo_root/scripts/artificer-native-backend.sh" || {
  printf '%s\n' "native backend should list voice acknowledgement audio outputs" >&2
  exit 1
}

grep -q 'voiceAutomationCaptureSeconds: TimeInterval = 6.0' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should keep command capture windows short for fast recovery" >&2
  exit 1
}

grep -q 'runVoiceAutomationHostedLoopDetached()' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should use the recorder loop to avoid AVAudioEngine startup deadlocks" >&2
  exit 1
}

grep -q 'modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(keyState))' "$repo_root/scripts/artificer-voice-builtins.sh" || {
  printf '%s\n' "native media key helper should include macOS system-defined key state flags" >&2
  exit 1
}

grep -q 'handleNativeMediaVoiceCommandIfNeeded(transcription.text)' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice loop should actuate media commands from the authorized app process" >&2
  exit 1
}

grep -q 'event.post(tap: .cghidEventTap)' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice loop should post media keys through the HID event tap" >&2
  exit 1
}

grep -q 'native recorder captured.*window.elapsed' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native recorder loop should log capture window timing for recovery verification" >&2
  exit 1
}

grep -q 'voiceAutomationSpeechThresholdDecibels: Float = -65.0' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should catch quiet USB-camera microphone speech" >&2
  exit 1
}

grep -q 'voiceAutomationSpeechConfirmationSeconds: TimeInterval = 0.18' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should confirm speech quickly enough for command recovery" >&2
  exit 1
}

grep -q 'voiceAutomationCommandWindowSeconds: TimeInterval = 2.2' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should cap continuous speech/music command windows for fast actuation" >&2
  exit 1
}

grep -q 'elapsed >= voiceAutomationCommandWindowSeconds' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should finish command windows even when background audio never goes silent" >&2
  exit 1
}

grep -q 'persistedVoiceAutomationMicrophoneAccessGranted()' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should reuse its cached microphone grant during app restarts" >&2
  exit 1
}

grep -q 'Starting voice automation listener.' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should clear stale waiting status while startup capture initializes" >&2
  exit 1
}

grep -q 'voiceAutomationLoopPauseNanoseconds: UInt64 = 80_000_000' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should leave only a short gap between capture windows" >&2
  exit 1
}

grep -q 'waitForVoiceAutomationCaptureWindow' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should stop capture early after speech falls silent" >&2
  exit 1
}

grep -q 'recorder.isMeteringEnabled = true' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should enable metering for speech-end latency tuning" >&2
  exit 1
}

grep -q 'native recorder heard no speech' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should skip transcription for silent capture windows" >&2
  exit 1
}

python3 - "$repo_root/templates/macos/App.swift.template" <<'PY'
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1]).read_text()
recorder_start = source.find("nonisolated func runVoiceAutomationHostedLoopDetached() async")
status_start = source.find("nonisolated func runVoiceAutomationHeartbeatLoopDetached() async", recorder_start)
if recorder_start == -1 or status_start == -1:
    raise SystemExit("native voice listener should define recorder loop before heartbeat loop")
recorder_body = source[recorder_start:status_start]
if 'writeVoiceAutomationStatus(status: "listening", message: "Listening for voice automation phrases.")' not in recorder_body:
    raise SystemExit("native recorder loop should refresh status back to listening at startup")
PY

grep -q 'voiceAutomationProcessingLockIsStale' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should recover from stale transcription locks" >&2
  exit 1
}

grep -q 'owner.txt' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should write lock ownership metadata" >&2
  exit 1
}

grep -q 'voiceAutomationProcessingLockStaleSeconds: TimeInterval = 100' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should clear dead transcription locks promptly" >&2
  exit 1
}

grep -q 'voiceAutomationTranscriptionTimeoutSeconds: TimeInterval = 90' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should give cold local transcription enough time before timing out stuck helpers" >&2
  exit 1
}

grep -q 'terminateProcessTree' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native backend timeout should clear child helper processes" >&2
  exit 1
}

grep -q 'AVCaptureDevice.authorizationStatus(for: .audio)' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should trust the system microphone authorization state before requesting" >&2
  exit 1
}

grep -q 'AVCaptureDevice.requestAccess(for: .audio)' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should request microphone access without hanging on macOS 14 callbacks" >&2
  exit 1
}

grep -q 'AVAudioApplication.requestRecordPermission' "$repo_root/templates/macos/App.swift.template" || {
  printf '%s\n' "native voice listener should use the macOS audio recording permission API when available" >&2
  exit 1
}

python3 - "$repo_root/templates/macos/App.swift.template" <<'PY'
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1]).read_text()
match = re.search(r"func syncVoiceAutomationLoop\(\) \{(?P<body>.*?)\n  \}", source, re.S)
if not match:
    raise SystemExit("native voice listener should define syncVoiceAutomationLoop")
if "requestMicrophoneAccessForVoiceAutomations()" in match.group("body"):
    raise SystemExit("native voice listener should not issue duplicate microphone permission requests at loop startup")
init_match = re.search(r"init\(\) \{(?P<body>.*?)\n  \}", source, re.S)
if not init_match:
    raise SystemExit("native app should define an init body")
if "syncVoiceAutomationLoop()" in init_match.group("body"):
    raise SystemExit("native voice listener should start after the app window exists, not during app init")
if ".onAppear" not in source or "bootstrapFromWindowAppear()" not in source:
    raise SystemExit("native app should bootstrap voice startup from visible window appearance")
if "voiceAutomationMicrophoneAlreadyAuthorized()" not in source:
    raise SystemExit("native launch should check existing microphone authorization without prompting")
if "persistedVoiceAutomationMicrophoneAccessGranted()" not in source or "microphone-granted" not in source:
    raise SystemExit("native voice listener should cache a successful microphone grant across refreshes")
if "markVoiceAutomationMicrophoneAccessGranted()" not in source:
    raise SystemExit("native voice listener should centralize microphone grant caching")
if "persistedVoiceAutomationMicrophoneGrantFileExists()" not in source or "writeVoiceAutomationMicrophoneGrantFile()" not in source:
    raise SystemExit("native detached voice listener should check cached microphone grants without waiting on the UI actor")
if "sharedVoiceAutomationLoopTask" not in source:
    raise SystemExit("native voice listener should retain one process-level loop task across model refreshes")
if "sharedVoiceAutomationHeartbeatTask" not in source or "runVoiceAutomationHeartbeatLoopDetached()" not in source:
    raise SystemExit("native voice listener should keep app-hosted status heartbeats independent from audio capture")
if "runVoiceAutomationHostedLoopDetached()" not in source:
    raise SystemExit("native voice listener should run the app-hosted recorder loop")
if "startVoiceAutomationLoopAfterLaunchIfNeeded()" not in source:
    raise SystemExit("native launch should request microphone access after the app window exists when saved-on voice automations need it")
bootstrap_match = re.search(r"func bootstrap\(\) async \{(?P<body>.*?)\n  \}", source, re.S)
if not bootstrap_match:
    raise SystemExit("native app should define bootstrap")
bootstrap_body = bootstrap_match.group("body")
prefs_index = bootstrap_body.find("await loadDesktopPrefs()")
voice_index = bootstrap_body.find("await startVoiceAutomationLoopAfterLaunchIfNeeded()")
refresh_index = bootstrap_body.find("await refreshAll()")
if prefs_index == -1 or voice_index == -1 or refresh_index == -1:
    raise SystemExit("native bootstrap should load prefs, start voice, then refresh the rest")
if not (prefs_index < voice_index < refresh_index):
    raise SystemExit("native bootstrap should start saved-on voice before broad refresh work can block it")
if "native loop waiting for explicit microphone authorization" not in source:
    raise SystemExit("native launch should surface waiting state when microphone access is not granted")
loop_match = re.search(r"nonisolated func runVoiceAutomationLoopTickDetached\(\) async \{(?P<body>.*?)\n  \}", source, re.S)
if not loop_match:
    raise SystemExit("native voice listener should define detached loop ticks")
loop_body = loop_match.group("body")
if "startVoiceAutomationTranscriptionIfIdle" not in loop_body:
    raise SystemExit("native voice listener should keep capture separate from transcription scheduling")
if loop_body.find("acquireVoiceAutomationProcessingLock") != -1:
    raise SystemExit("native voice listener should not hold the transcription lock while recording")
if "writeVoiceAutomationAppHostedHeartbeat()" not in loop_body:
    raise SystemExit("native voice listener should publish an app-hosted status heartbeat")
sync_body = match.group("body")
if "runVoiceAutomationHostedLoopDetached()" not in sync_body:
    raise SystemExit("native app-hosted listener should use the recorder loop")
if "runVoiceAutomationHeartbeatLoopDetached()" not in sync_body:
    raise SystemExit("native app-hosted listener should start a heartbeat loop outside audio capture")
heartbeat_start = source.find("nonisolated func runVoiceAutomationHeartbeatLoopDetached() async")
heartbeat_end = source.find("nonisolated func runVoiceAutomationContinuousLoopDetached() async", heartbeat_start)
if heartbeat_start == -1 or heartbeat_end == -1:
    raise SystemExit("native voice listener should define heartbeat loop before fallback continuous capture code")
heartbeat_body = source[heartbeat_start:heartbeat_end]
if "writeVoiceAutomationAppHostedHeartbeat()" not in heartbeat_body or "2_000_000_000" not in heartbeat_body:
    raise SystemExit("native heartbeat loop should refresh app-hosted status without waiting on audio capture")
recorder_start = source.find("nonisolated func runVoiceAutomationHostedLoopDetached() async")
recorder_end = source.find("nonisolated func runVoiceAutomationHeartbeatLoopDetached() async", recorder_start)
if recorder_start == -1 or recorder_end == -1:
    raise SystemExit("native voice listener should define the recorder loop before heartbeat loop")
recorder_body = source[recorder_start:recorder_end]
if "scheduleNewestVoiceAutomationCaptureIfNeeded()" not in recorder_body:
    raise SystemExit("native recorder voice loop should retry queued captures instead of waiting for another successful transcription")
if "scheduleNewestVoiceAutomationCaptureIfNeeded()" not in source:
    raise SystemExit("native voice listener should drain queued captures after slow transcription releases the lock")
if "newestQueuedVoiceAutomationCaptureURL()" not in source:
    raise SystemExit("native voice listener should distinguish queued captures from the current recording file")
queued_match = re.search(r"nonisolated func newestQueuedVoiceAutomationCaptureURL\(\) -> URL\? \{(?P<body>.*?)\n  \}", source, re.S)
if not queued_match:
    raise SystemExit("native voice listener should define queued capture selection")
queued_body = queued_match.group("body")
if "voiceAutomationCaptureSeconds + 1.0" not in queued_body or "contentModificationDateKey" not in queued_body:
    raise SystemExit("native queued capture retry should ignore fresh in-progress recorder files")
scheduler_match = re.search(r"nonisolated func startVoiceAutomationTranscriptionIfIdle\(preferredAudioURL: URL\) \{(?P<body>.*?)\n  \}", source, re.S)
if not scheduler_match:
    raise SystemExit("native voice listener should define transcription scheduler")
scheduler_body = scheduler_match.group("body")
lock_index = scheduler_body.find("acquireVoiceAutomationProcessingLock()")
prune_index = scheduler_body.find("pruneVoiceAutomationCaptureBacklog")
if lock_index == -1 or prune_index == -1:
    raise SystemExit("native voice listener should lock before pruning queued captures")
if prune_index < lock_index:
    raise SystemExit("native voice listener must not prune captures while another transcription owns the lock")
prune_match = re.search(r"nonisolated func pruneVoiceAutomationCaptureBacklog\(keeping keptURL: URL\) \{(?P<body>.*?)\n  \}", source, re.S)
if not prune_match:
    raise SystemExit("native voice listener should define capture backlog pruning")
if "timeIntervalSince" in prune_match.group("body"):
    raise SystemExit("native voice listener should discard stale queued captures immediately after locking")
PY

grep -q 'app-hosted-heartbeat' "$repo_root/scripts/artificer-voice-automations.sh" || {
  printf '%s\n' "voice automation status should detect the native app-hosted listener" >&2
  exit 1
}

grep -q 'codesign --force --deep --sign - --identifier com.artificer.app' "$repo_root/tools/release/build-macos-app.sh" || {
  printf '%s\n' "macOS release app should be signed with the bundle identifier used for microphone permission" >&2
  exit 1
}

grep -q 'codesign --force --deep --sign - --identifier com.artificer.app' "$repo_root/tools/release/install-artificer.sh" || {
  printf '%s\n' "macOS installed app should be signed with the bundle identifier used for microphone permission" >&2
  exit 1
}

printf '%s\n' "ok voice built-ins"
