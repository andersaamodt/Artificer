#!/bin/sh

set -eu

home=${HOME:?}
state_root=${ARTIFICER_NATIVE_STATE_ROOT:-${XDG_STATE_HOME:-"$home/.local/state"}/artificer-native}
helper_dir="$state_root/voice-automations/helpers"
helper_bin="$helper_dir/artificer-ack-sound-player"
sound_file=${ARTIFICER_ACK_SOUND_FILE:-/System/Library/Sounds/Glass.aiff}

json_escape() {
  python3 - "$1" <<'PY'
import json
import sys
print(json.dumps(sys.argv[1] if len(sys.argv) > 1 else ""))
PY
}

list_outputs() {
  python3 <<'PY'
import json
import subprocess

outputs = [{"id": "default", "label": "Default"}]
seen = {"default"}
try:
    raw = subprocess.check_output(["system_profiler", "SPAudioDataType", "-json"], text=True, stderr=subprocess.DEVNULL, timeout=4)
    payload = json.loads(raw)
except Exception:
    payload = {}

items = []
for group in payload.get("SPAudioDataType", []):
    items.extend(group.get("_items", []))

builtin_added = False
for item in items:
    name = str(item.get("_name") or "").strip()
    if not name or "coreaudio_device_output" not in item:
        continue
    transport = str(item.get("coreaudio_device_transport") or "")
    if transport == "coreaudio_device_type_builtin" and not builtin_added:
        outputs.append({"id": "builtin", "label": "Built-in speaker"})
        seen.add("builtin")
        builtin_added = True
    device_id = "name:" + name
    if device_id not in seen:
        outputs.append({"id": device_id, "label": name})
        seen.add(device_id)

print(json.dumps({"success": True, "outputs": outputs}, separators=(",", ":")))
PY
}

ensure_helper() {
  mkdir -p "$helper_dir"
  if [ -x "$helper_bin" ]; then
    return 0
  fi
  helper_src="$helper_dir/artificer-ack-sound-player.m"
  cat > "$helper_src" <<'OBJC'
#import <AppKit/AppKit.h>
#import <CoreAudio/CoreAudio.h>

static NSString *StringProperty(AudioDeviceID device, AudioObjectPropertySelector selector) {
  AudioObjectPropertyAddress address = { selector, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain };
  CFStringRef value = NULL;
  UInt32 size = sizeof(value);
  if (AudioObjectGetPropertyData(device, &address, 0, NULL, &size, &value) != noErr || value == NULL) {
    return nil;
  }
  return CFBridgingRelease(value);
}

static UInt32 UInt32Property(AudioDeviceID device, AudioObjectPropertySelector selector) {
  AudioObjectPropertyAddress address = { selector, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain };
  UInt32 value = 0;
  UInt32 size = sizeof(value);
  if (AudioObjectGetPropertyData(device, &address, 0, NULL, &size, &value) != noErr) {
    return 0;
  }
  return value;
}

static BOOL HasOutput(AudioDeviceID device) {
  AudioObjectPropertyAddress address = { kAudioDevicePropertyStreamConfiguration, kAudioDevicePropertyScopeOutput, kAudioObjectPropertyElementMain };
  UInt32 size = 0;
  if (AudioObjectGetPropertyDataSize(device, &address, 0, NULL, &size) != noErr || size == 0) {
    return NO;
  }
  AudioBufferList *buffers = malloc(size);
  if (!buffers) {
    return NO;
  }
  BOOL hasOutput = NO;
  if (AudioObjectGetPropertyData(device, &address, 0, NULL, &size, buffers) == noErr) {
    for (UInt32 i = 0; i < buffers->mNumberBuffers; i++) {
      if (buffers->mBuffers[i].mNumberChannels > 0) {
        hasOutput = YES;
        break;
      }
    }
  }
  free(buffers);
  return hasOutput;
}

static NSString *ResolveDeviceUID(NSString *target) {
  AudioObjectPropertyAddress address = { kAudioHardwarePropertyDevices, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain };
  UInt32 size = 0;
  if (AudioObjectGetPropertyDataSize(kAudioObjectSystemObject, &address, 0, NULL, &size) != noErr || size == 0) {
    return nil;
  }
  UInt32 count = size / sizeof(AudioDeviceID);
  AudioDeviceID *devices = malloc(size);
  if (!devices) {
    return nil;
  }
  if (AudioObjectGetPropertyData(kAudioObjectSystemObject, &address, 0, NULL, &size, devices) != noErr) {
    free(devices);
    return nil;
  }
  NSString *wantedName = target;
  if ([target hasPrefix:@"name:"]) {
    wantedName = [target substringFromIndex:5];
  }
  NSString *resolved = nil;
  for (UInt32 i = 0; i < count; i++) {
    AudioDeviceID device = devices[i];
    if (!HasOutput(device)) {
      continue;
    }
    NSString *name = StringProperty(device, kAudioObjectPropertyName);
    NSString *uid = StringProperty(device, kAudioDevicePropertyDeviceUID);
    UInt32 transport = UInt32Property(device, kAudioDevicePropertyTransportType);
    if (!uid) {
      continue;
    }
    if ([target isEqualToString:@"builtin"] && transport == kAudioDeviceTransportTypeBuiltIn) {
      resolved = uid;
      break;
    }
    if ([wantedName caseInsensitiveCompare:name ?: @""] == NSOrderedSame || [wantedName isEqualToString:uid]) {
      resolved = uid;
      break;
    }
  }
  free(devices);
  return resolved;
}

int main(int argc, const char * argv[]) {
  @autoreleasepool {
    if (argc < 3) {
      return 2;
    }
    NSString *soundPath = [NSString stringWithUTF8String:argv[1]];
    NSString *target = [NSString stringWithUTF8String:argv[2]];
    NSSound *sound = [[NSSound alloc] initWithContentsOfFile:soundPath byReference:YES];
    if (!sound) {
      return 1;
    }
    if (![target isEqualToString:@"default"] && [target length] > 0) {
      NSString *uid = ResolveDeviceUID(target);
      if (uid && [uid length] > 0) {
        [sound setPlaybackDeviceIdentifier:uid];
      }
    }
    if (![sound play]) {
      return 1;
    }
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:2.0];
    while ([sound isPlaying] && [until timeIntervalSinceNow] > 0) {
      [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    }
  }
  return 0;
}
OBJC
  clang -fobjc-arc -framework AppKit -framework CoreAudio "$helper_src" -o "$helper_bin" >/dev/null 2>&1
}

play_sound() {
  target=${1:-default}
  case "$target" in
    ""|default)
      if command -v afplay >/dev/null 2>&1; then
        afplay "$sound_file" >/dev/null 2>&1
      fi
      return 0
      ;;
  esac
  if ensure_helper; then
    "$helper_bin" "$sound_file" "$target" >/dev/null 2>&1 || {
      if command -v afplay >/dev/null 2>&1; then
        afplay "$sound_file" >/dev/null 2>&1
      fi
    }
  elif command -v afplay >/dev/null 2>&1; then
    afplay "$sound_file" >/dev/null 2>&1
  fi
}

case "${1-}" in
  list)
    list_outputs
    ;;
  play)
    play_sound "${2:-default}"
    ;;
  --help|--usage|-h)
    printf '%s\n' "Usage: artificer-ack-sound.sh list|play [OUTPUT_ID]"
    ;;
  *)
    printf '%s\n' "artificer-ack-sound: expected list or play" >&2
    exit 2
    ;;
esac
