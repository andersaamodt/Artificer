# Artificer AI Docs

## Theurgy Native Runtime Migration

- Artificer is a wizardry-native cross-platform desktop app. Keep `app-blueprint/app.ir.yaml` as the shared native app source for macOS and Linux.
- The desktop app's hot runtime belongs in the compiled `artificer-core` Rust binary, not in expanding shell backends.
- Keep Swift/AppKit and Linux native host code as generated platform adapters. Do not replace the wizardry-native generation path with a one-platform app framework.
- Keep wizardry around Artificer for installation, inspection, repair, release, and compatibility spells.
- Shell backend actions may remain as compatibility wrappers, but new stateful or latency-sensitive behavior should enter through typed `artificer-core` commands.
- General reasoning context from the compiled core belongs in typed sidecar files keyed by workspace, conversation, and queue item. Do not mutate the user-visible prompt or transcript to carry internal capability context.
- General reasoning context should advertise exact mediated core-tool commands when the model may need memory, image generation, resident-agent, or desktop-control actions.
- Resident background agent ticks belong in the existing automation daemon path; do not add a second background scheduler for the same lifecycle.
- Release artifacts must include the compiled core in `bin/artificer-core` for both portable/Linux bundles and macOS app bundles.
- Linux releases must include a native desktop artifact, not only the portable runtime bundle. The GTK host should resolve the staged runtime relative to its executable, not the source checkout.
- The macOS app executable should stay one native compiled desktop executable; background daemons and helpers may be separate compiled executables when they have independent lifecycle needs.

## Converting A Project To Theurgy

- Convert to theurgy when a project has a reliable file-first data model but its GUI/backend path has become brittle from shell fan-out, WebView-only state merging, or long-running background automation.
- Start with a typed Rust core binary that owns parsing, validation, state projection, mutations, locks, and JSON command output. Keep compatibility shell wrappers only as temporary adapters around the core.
- Add a separate compiled daemon binary when background work has an independent lifecycle, such as polling, queueing, keep-alive, or scheduled automation. Do not hide daemon behavior in the UI process.
- Keep the native desktop source in `app-blueprint/app.ir.yaml`; generated SwiftUI/AppKit and GTK code are platform adapters, not the source of truth.
- Use the operational-console IR nodes (`TreeList`, `TreeNode`, `StatusPill`, `SplitPane`, `DetailDrawer`, `ActionMenu`, `ToggleGroup`, and `ProgressModal`) for dense control-plane apps instead of encoding those semantics in one-off platform templates.
- Reuse existing XDG/file-first state paths during migration when seamless handoff matters. If a new state home is necessary, implement migration-on-read and document both old and new roots before changing defaults.
- Model transient status separately from durable preferences. Passive reads and refreshes must not write user prefs, deployment state, or queue cursors unless the action is explicitly a write flow.
- Preserve CLI parity through typed core commands before polishing native UI controls. Every high-risk GUI action should map to a named core command with structured output and tests.
- Treat themes as a backend/core-discovered capability: expose available theme names, normalize selected theme values, persist through typed preferences, and apply the active token set instantly in native adapters.
- Conversion is complete only when the old GUI can be removed without losing workflows, tests cover the core command contract, generated native artifacts render from the IR, and AI-facing docs name the runtime/state paths.

## Core Runtime Capability Rules

- New capabilities must have typed command surfaces, JSON output, and file-first state under XDG-compatible config/state roots.
- Capability registry entries describe Artificer faculties, not only compiled modules. Always expose the implementation type (`compiled-core`, `hosted-runtime`, `external-executable`, `native-adapter`, etc.) so migration state is explicit.
- Promote a capability into `artificer-core` when it is hot-path, durable-state-owning, cross-platform, security-sensitive, or repeatedly brittle in shell/runtime glue.
- Current promotion order is semantic code context first, programming workflow state second, capability benchmark summaries third, governed transform record projection fourth, then selected self-improvement/model-routing projections only after those schemas stabilize.
- Do not add feature-specific shell branches when a typed Rust action can own the state model.
- Capability output shown to users must be concise and humane. Logs, audit records, and internal reasoning traces belong behind explicit inspection surfaces.
- Persistent memory, background agents, image generation, desktop control, command execution, and governed transforms should all be represented as governed capabilities rather than unrelated special cases.
- Governed capability context should improve the model's general reasoning path without dumping traces or system text into the conversation.
- Governed programming fallbacks must be subtype-specific. A source-model expansion prompt may trigger an events/procedures/simulation/deadline transform, and a platform-renderer prompt may trigger Android/iOS skeleton generation, but broad native-mobile prompts must not be hijacked by whichever fallback was added most recently.
- Native-mobile source-contract transforms should preserve a clean progression: missing scaffold -> expanded source model -> platform renderer -> optional toolchain build checks. Each phase needs its own predicate, verification final, stream label, and regression test.
- External providers, including image generators, must be explicit configuration. Do not hide remote services behind default behavior.
- Platform control must expose status and permission readiness before write/control actions.
- Dictation is the only retained voice feature. Do not reintroduce spoken command automation, voice-command preference panes, wake phrases, or voice-action dispatch under old voice automation names.
- Capability state should be append-only where audit matters, but user-facing actions must project active state. Do not expose raw event logs as the primary memory, agent, or artifact state.
- Native preferences should expose typed core capability panels when a capability becomes operational, not just a readiness row.
- In source checkouts, backend wrappers should prefer the newest local compiled `artificer-core` among `bin/`, debug, and release outputs so native UI calls stay responsive without ignoring fresh development builds. Installed bundles should prefer `bin/artificer-core`.
- Desktop control actions must stay structured and audited. Do not add a pass-through AppleScript, shell, or freeform automation endpoint.

## Verification

- Run `cargo fmt --check` and `cargo check` after Rust runtime changes.
- Run `tools/release/test-theurgy-core-runtime.sh` after changing the compiled core or native backend bridge.
- Run `tools/release/test-release-bundle-compiled-core.sh` after release staging changes.
- Run `tools/release/test-linux-native-artifact-contract.sh` after Linux native template or release artifact changes.
- Run `tools/release/test-macos-native-bundle-layout.sh` on macOS after bundle layout changes.
- Run `scripts/render-native-desktop.sh` after changing `app-blueprint/app.ir.yaml` or native templates.
