# Desktop Automation

Last reviewed: 2026-06-14

Artificer desktop automation is cross-platform by contract. macOS-only helpers are
compatibility fallbacks, not the primary architecture.

## Control Provider

Canonical command surface:

```sh
scripts/artificer-native-backend.sh desktop-control-status
scripts/artificer-native-backend.sh desktop-control-observe [APP_NAME]
scripts/artificer-native-backend.sh desktop-control-click-label LABEL [APP_NAME]
scripts/artificer-native-backend.sh desktop-control-snapshot
```

First-class installable:

| Provider | License | Role | Notes |
| --- | --- | --- | --- |
| `agent-desktop` | Apache-2.0 | Default actuator | Single-binary accessibility-tree CLI for macOS, Linux, and Windows. |
| `xa11y` | MIT | Foundation/library | Rust accessibility abstraction that backs the preferred style of provider. |

Install:

```sh
scripts/artificer-native-backend.sh desktop-control-install agent-desktop
```

The legacy `macos-control-*` backend actions remain as compatibility aliases only.
New code, docs, tests, and run-context guidance must use `desktop-control-*`.

## Vision Providers

Vision is a perception channel, not the actuator. Artificer should prefer the
accessibility tree for targeting and use vision for canvas-heavy UIs, visual
layout defects, missing labels, and post-action verification.

Recommendations are sorted by expected screenshot-analysis cost, with privacy
and licensing called out separately:

| Provider | Locality | Relative price | Privacy posture | License/terms posture | Best use |
| --- | --- | --- | --- | --- | --- |
| Local OmniParser-compatible parser | local | 0.00 marginal | Highest; screenshots stay local | Free/open tooling, but verify model-weight license before bundling | Element boxes and visual grounding |
| Gemini API / Vertex Gemini | remote | low | Explicit opt-in only; prefer paid API/Cloud terms over consumer Gemini app uploads | Commercial API, not bundled | Fast screenshot reasoning and verification |
| OpenAI vision-capable API | remote | medium | Explicit opt-in only | Commercial API, not bundled | General visual reasoning fallback |
| Anthropic vision-capable API | remote | medium | Explicit opt-in only | Commercial API, not bundled | Comparator for computer-use-style reasoning |

Configured provider status:

```sh
scripts/artificer-native-backend.sh vision-status
scripts/artificer-native-backend.sh vision-recommendations
scripts/artificer-native-backend.sh vision-provider-set PROVIDER [COMMAND]
```

Remote vision providers must never be used silently. Screenshots may contain
private desktop content, so every remote provider path needs explicit
configuration, audit records, and redaction policy before broad use.

## Browser Automation

Safari and Firefox are interchangeable for ordinary GUI verification. Use
cross-browser mode only when the task is actually about browser differences.

The preferred browser harness shape is:

- `auto` chooses Safari on macOS only when the Safari harness is explicitly
  requested or is the best available local option.
- Linux defaults to Firefox/Playwright.
- Shared probe logic should depend on browser/capture providers instead of
  hardcoding Safari, `osascript`, or `screencapture`.
