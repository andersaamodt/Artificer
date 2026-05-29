# Voice Audio Isolation Design

Artificer voice control must be local-first, cross-platform, and free-software
first. The system should not treat media playback, meetings, games, or other
computer output as user intent. It should also avoid cloning platform-specific
audio logic in every surface.

This design separates the problem into a shared Wizardry audio core and thin
platform capture adapters. The shared core owns the policy and signal
processing. Platform code only supplies audio streams.

## Goals

- Keep command recognition local and offline.
- Prefer free and open-source software for capture, processing, wake-word
  detection, VAD, echo cancellation, and ASR.
- Keep built-in deterministic commands fast.
- Require explicit wake phrases before custom actions, chat, or any
  non-pre-programmed response.
- Reduce false triggers from the computer's own audio without requiring a
  closed-source speech service.
- Make platform-specific audio plumbing swappable and auditable.

## Non-Goals

- Do not use cloud speech recognition as the default path.
- Do not depend on an OS assistant, OS wake-word engine, or proprietary voice
  identity API.
- Do not require every platform to expose output audio in the same way.
- Do not transcribe every output stream continuously unless a user explicitly
  enables a high-cost diagnostic mode.

## Architecture

The voice path should have four layers:

1. Capture adapters
   - `mic` stream: microphone audio.
   - `render` stream: audio the computer is playing, when available.
   - `activity` stream: cheap level/timing hints when render audio cannot be
     captured.
2. FOSS audio isolation core
   - VAD.
   - wake-word or wake-phrase gate.
   - render/mic correlation.
   - acoustic echo cancellation when a render reference is available.
   - optional speaker verification.
3. Recognition core
   - small keyword/grammar path for built-in commands.
   - ASR path for phrases that pass wake and safety gates.
4. Command policy
   - built-ins can run from explicit grammar.
   - custom/local actions require wake phrase.
   - chat opens or foregrounds Artificer before non-pre-programmed behavior.
   - autonomous action requires foreground Artificer context and explicit
     opt-in.

The policy layer should never need to know whether audio came from PipeWire,
CoreAudio, BlackHole, JACK, PulseAudio compatibility, or a future Wizardry audio
router.

## Capture Strategy

### Linux

Preferred path: PipeWire.

PipeWire is the best cross-desktop default because it already models audio as a
graph and can expose loopback nodes. Artificer should use a PipeWire adapter
when available, with PulseAudio compatibility as a compatibility layer.

Fallbacks:

- JACK adapter for users already routing audio through JACK.
- microphone-only mode with stricter wake phrase and grammar when no render
  stream is available.

### macOS

Preferred FOSS path: BlackHole or a Wizardry-managed virtual audio device.

BlackHole is open source and provides a standard virtual device model. Artificer
can guide users to route output through a multi-output device that includes both
their real speakers and the virtual device, then use the virtual device as the
render reference.

Acceptable platform path: CoreAudio device enumeration and capture.

CoreAudio itself is closed-source platform plumbing, but it is the standard
local audio API and does not imply cloud upload. It is acceptable as a thin
capture adapter when the audio-processing and recognition logic remain in the
shared FOSS core.

Fallbacks:

- microphone-only mode with stricter wake phrase and grammar.
- optional output activity hints from known playback commands only, not a claim
  of real echo cancellation.

### Mobile

Mobile platforms often restrict global output capture. Artificer Mobile should
default to foreground-only voice and should not promise system-wide media echo
isolation unless the platform exposes a trustworthy local capture route.

For media played by Artificer itself, the mobile app can provide its own render
reference directly to the shared core.

## Audio Isolation Core

The first implementation should use a cheap cascade:

1. VAD on microphone input.
2. Wake phrase / built-in grammar gate.
3. If render audio is available, compare mic and render timing/energy.
4. If the phrase is command-like and render audio is active, run AEC or
   correlation before ASR acceptance.
5. Only run full ASR on audio that survives the cheap gates.

This avoids continuously doubling recognition. The render stream does not need
full ASR for the normal path.

### Echo Cancellation

Use FOSS acoustic echo cancellation as a processing module, not as a platform
feature:

- WebRTC AudioProcessing / AEC3 is the first candidate for robust echo
  cancellation.
- SpeexDSP echo cancellation is a smaller candidate and useful for a simpler
  baseline.

Both require a reference signal representing what the speakers are playing. AEC
does not solve the problem if the render reference is missing, badly delayed,
or routed through an unobserved Bluetooth/HDMI path.

### Correlation Gate

Before full AEC, add a cheaper render-contamination gate:

- Keep a short rolling window of mic and render energy.
- Estimate delay between render and mic using correlation.
- If mic activity follows render activity with a stable short delay and no
  independent near-end speech pattern, mark the window as likely playback.
- Suppress non-wake, non-built-in actions during likely playback.

This is not a replacement for AEC, but it is cheap and should catch the common
case where a video voice is simply playing through speakers.

### Output ASR Comparison

Output ASR should be optional and narrow:

- Do not transcribe output continuously by default.
- Use it only when a mic transcript would trigger a risky action and render
  activity was high.
- Use a small/fast model or phrase-only grammar when possible.
- If render transcript closely matches mic transcript, reject or require
  foreground confirmation.

This mode can be useful for diagnostics and high-risk actions, but it should not
be the baseline.

### Speaker Verification

Speaker verification can help, but it is not the safety boundary.

Use it as a confidence input only:

- local enrollment only
- clear UI for enrolled voices
- no cloud service
- conservative failure behavior

Music, room reflections, other people nearby, and device changes can all defeat
voice identity in normal homes. Wake phrase plus explicit grammar remains the
primary boundary.

## Command Policy

Voice commands should be classified before action:

| Class | Examples | Required Gate | Behavior |
| --- | --- | --- | --- |
| Built-in deterministic | `pause it`, `switch to Firefox`, `show all windows` | explicit command grammar | run immediately |
| Custom/local action | `main screen on`, user spellbook commands | wake phrase + custom phrase match | run configured command |
| Chat prompt | `Artificer, why did that fail?` | wake phrase | foreground Artificer and start or reuse a conversation |
| Autonomous action | any non-pre-programmed operation | wake phrase + foreground chat + user-enabled action policy | act only through visible Artificer context |
| Ambiguous playback-contaminated phrase | media voice resembles a command | reject or foreground confirmation | do not run in background |

The existing wake-phrase gate is the first step of this policy. The next step
is to make non-built-in voice prompts foreground Artificer with a distinct
sound and conversation state before model reasoning or action begins.

## Implementation Phases

### Phase 1: Shared Policy And Instrumentation

- Keep the current wake phrase gate.
- Add structured voice decision logs:
  - capture mode
  - render reference available
  - VAD result
  - wake phrase result
  - command class
  - contamination score
  - final action
- Add a status surface in Preferences that says whether echo isolation is
  active, degraded, or unavailable.

### Phase 2: Capture Adapter Contract

Define a small adapter interface:

```text
wizardry-audio-capture --mode mic
wizardry-audio-capture --mode render
wizardry-audio-capture --status
```

The output should be PCM frames plus a small JSON status stream. Artificer
should call the adapter through a stable command or local socket, not through
native UI code.

### Phase 3: Linux PipeWire Adapter

- Implement render reference capture using PipeWire loopback/monitor nodes.
- Add detection for PipeWire availability.
- Fall back cleanly to microphone-only mode.
- Add release tests for status parsing and degraded-mode policy.

### Phase 4: macOS FOSS Adapter

- Detect BlackHole or a Wizardry-managed virtual device.
- Explain routing without hiding that a virtual device is being used.
- Capture the render reference from that device.
- Keep CoreAudio use limited to enumeration/capture plumbing.

### Phase 5: Shared DSP Core

- Add render/mic energy correlation.
- Add an AEC module behind a build-time or runtime capability check.
- Prefer WebRTC AudioProcessing if packaging is manageable.
- Keep SpeexDSP available as a simpler fallback if WebRTC packaging is too
  heavy for a target.

### Phase 6: Optional Output Transcript Check

- Only run when the previous gates find a risky match.
- Reject or foreground-confirm if output transcript matches the mic command.
- Keep this disabled by default until latency and CPU are measured.

## Default Recommendation

Build the system as FOSS-first shared logic with platform capture adapters:

- Linux: PipeWire render reference first.
- macOS: BlackHole/Wizardry virtual audio device first, CoreAudio as thin local
  plumbing only.
- All platforms: microphone-only degraded mode with wake phrase, explicit
  grammar, and no background custom/chat action unless the wake gate passed.

This keeps Wizardry's core behavior portable and auditable while still using
the best local capture mechanism available on each platform.

## References

- PipeWire loopback module: https://docs.pipewire.org/devel/page_module_loopback.html
- PipeWire `pw-loopback`: https://docs.pipewire.org/devel/page_man_pw-loopback_1.html
- BlackHole macOS virtual audio driver: https://github.com/ExistentialAudio/BlackHole
- WebRTC AEC3 source tree: https://webrtc.googlesource.com/src/+/main/modules/audio_processing/aec3/
- SpeexDSP manual: https://www.speex.org/docs/manual/speex-manual.pdf
