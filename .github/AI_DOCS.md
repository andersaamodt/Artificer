# Artificer AI Docs

## Theurgy Native Runtime Migration

- Artificer is a wizardry-native cross-platform desktop app. Keep `app-blueprint/app.ir.yaml` as the shared native app source for macOS and Linux.
- The desktop app's hot runtime belongs in the compiled `artificer-core` Rust binary, not in expanding shell backends.
- Keep Swift/AppKit and Linux native host code as generated platform adapters. Do not replace the wizardry-native generation path with a one-platform app framework.
- Keep wizardry around Artificer for installation, inspection, repair, release, and compatibility spells.
- Shell backend actions may remain as compatibility wrappers, but new stateful or latency-sensitive behavior should enter through typed `artificer-core` commands.
- Run lifecycle state belongs in the compiled core `run-ledger` command surface. Queue marker files may remain compatibility inputs, but UI projections should prefer the typed ledger so a thread cannot be both queued/running/done through competing sources.
- Run ownership is part of the run ledger contract. Use `work_owner` values such as `queue`, `goal`, and later `automation` to distinguish ordinary queued user work from internal goal continuations; do not infer ownership from prompt text or transient UI state.
- User-facing run progress should come from semantic projection fields such as `progress_label`, derived from typed status and ownership. Do not render raw logs, controller traces, or prompt text as the primary progress surface.
- Platform adapters must preserve those semantic projection fields in typed UI models. Do not decode `progress_label`, `work_owner`, or active queue ids and then fall back to generic labels such as `Running` unless no semantic label exists.
- Direct filesystem fallbacks in native adapters must follow the same authority order as backend projections: read `run-ledger/current.json` first, then loose queue marker files only when no valid ledger record exists.
- General reasoning context from the compiled core belongs in typed sidecar files keyed by workspace, conversation, and queue item. Do not mutate the user-visible prompt or transcript to carry internal capability context.
- General reasoning context should advertise exact mediated core-tool commands when the model may need memory, image generation, resident-agent, or desktop-control actions.
- Resident background agent ticks belong in the existing automation daemon path; do not add a second background scheduler for the same lifecycle.
- Persistent session goals are the visible long-running work model. Do not reintroduce a separate visible "Until complete" checkbox; goal continuations may use the internal `until-complete` budget behind the scenes.
- Active goals must self-prompt before ordinary queued messages, then release the queue only when paused, deleted, or complete.
- Goal finalization must preserve lifecycle markers: use `Goal complete.` only for proved completion, and `Goal paused.` when the next required proof or action depends on an external state change that Artificer cannot perform from the current environment.
- Release artifacts must include the compiled core in `bin/artificer-core` for both portable/Linux bundles and macOS app bundles.
- Linux releases must include a native desktop artifact, not only the portable runtime bundle. The GTK host should resolve the staged runtime relative to its executable, not the source checkout.
- The macOS app executable should stay one native compiled desktop executable; background daemons and helpers may be separate compiled executables when they have independent lifecycle needs.
- macOS installs must surface duplicate running Artificer bundle paths because same-bundle-id apps from `/Applications` and `~/Applications` can confuse launch routing, accessibility, and GUI automation. Warn rather than killing or deleting user-running apps.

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
- Generated desktop and mobile adapters, build products, browser profiles, logs, caches, and app-instance state must never be written into the repo checkout. Store them under XDG/user-local/temp roots, migrate existing repo-local data forward when paths change, and keep the repo as source, not an operator instance.
- For Headquarters-style control-plane migrations, clone the existing tab/workflow point-by-point before redesigning. Preserve tree shape, sidebars/drawers, row menus, pills, path widgets, toggle placement, and status placement first; product improvement comes after parity.
- Reuse the incumbent app's state directory and preference files when handoff must be seamless. For Headquarters Deployments this meant reading the existing XDG-backed workspace state, deployment records, history files, and UI prefs instead of inventing a new data root.
- Move the unstable shell fan-out inward in a strict order: parse/read models first, then mutations, then status projection, then long-running actions. This keeps early native UI work fast while preserving a path to replace shell glue incrementally with typed core commands.
- Keep action names aligned with the old operational backend during migration. A typed core can still delegate to legacy backend commands, but the UI should call stable typed verbs so the shell bridge can be removed later without changing the native surface.
- For dense operational tabs, port transient UI state into typed/native models instead of recomputing from view code. Examples include expanded tree rows, drawer visibility, queue mode, online-sync toggles, collapsed success-pill state, and status-bar ownership.
- Do not synthesize "helpful" fallback pills or statuses in the native adapter when the old app would show nothing. In Headquarters Deployments, fake `Custom` or generic `Local` pills created visible parity regressions because only specific publish/runtime states should surface.
- Preserve the distinction between publish-state minipills and ordinary status pills. The tiny publish-state chip usually carries queue/check/push state, while runtime/live state uses the normal pill shape and different logic.
- For native host chrome, match the existing wizardry app conventions early: hidden title text, unified macOS titlebar, splash gated on real first snapshot, and content insets that respect traffic-light controls. Host-chrome mismatches are immediately visible even when backend parity is good.
- Theme support should be ported as a first-class workflow dependency for wizardry apps, not a finishing pass. If the original app supports full theming, the native conversion should expose the theme picker and theme tokens through the same typed preference/state path before calling the conversion done.
- Treat parity checklists as repo artifacts, not conversational notes. When migrating a complicated tab, write and maintain a concrete checklist of missing controls, drawers, widgets, state surfaces, and backend actions so later conversions can reuse the audit shape.

## Core Runtime Capability Rules

- New capabilities must have typed command surfaces, JSON output, and file-first state under XDG-compatible config/state roots.
- Capability registry entries describe Artificer faculties, not only compiled modules. Always expose the implementation type (`compiled-core`, `hosted-runtime`, `external-executable`, `native-adapter`, etc.) so migration state is explicit.
- Capability registry entries must include a typed `artificer.capability-contract/v1` contract describing activation, evidence, user surface, local-only/provider behavior, and inspectability. Preferences, run context, and GUI readiness surfaces should consume this contract rather than duplicating capability semantics in ad hoc text.
- Promote a capability into `artificer-core` when it is hot-path, durable-state-owning, cross-platform, security-sensitive, or repeatedly brittle in shell/runtime glue.
- Current promotion order is semantic code context first, programming workflow state second, capability benchmark summaries third, governed transform record projection fourth, then selected self-improvement/model-routing projections only after those schemas stabilize.
- Do not add feature-specific shell branches when a typed Rust action can own the state model.
- Capability output shown to users must be concise and humane. Logs, audit records, and internal reasoning traces belong behind explicit inspection surfaces.
- Persistent memory, background agents, image generation, desktop control, command execution, and governed transforms should all be represented as governed capabilities rather than unrelated special cases.
- Governed capability context should improve the model's general reasoning path without dumping traces or system text into the conversation.
- Native backend hot paths that only project local state, such as `projects-state-light`, `sessions`, and `session-light`, must stay filesystem-local and must not eagerly resolve the hosted runtime or compiled core first.
- Native startup/sidebar projections must prefer typed `run-ledger` records over loose queue status files when both exist. Loose queue files are fallback compatibility state, not authoritative lifecycle truth.
- Compiled-core discovery for native backend health and preference surfaces must stay bounded: probe candidates concurrently, cache short-lived responsiveness results, and preserve still-fresh cache entries when a narrower follow-up probe rewrites the cache.
- Governed programming fallbacks must be subtype-specific. A source-model expansion prompt may trigger an events/procedures/simulation/deadline transform, and a platform-renderer prompt may trigger Android/iOS skeleton generation, but broad native-mobile prompts must not be hijacked by whichever fallback was added most recently.
- Native-mobile source-contract transforms should preserve a clean progression: missing scaffold -> expanded source model -> platform renderer -> UI sections/product data -> app-depth source contract -> runtime/storage/build evidence. Each phase needs its own predicate, verification final, stream label, and regression test.
- Broad native-mobile full-app runs must require source-backed product data and validation before app-depth/runtime completion can be accepted. Generated screens that contain richer examples are not enough if `data/domain-fixture.json`, `docs/spec-coverage.md`, and `scripts/validate.sh` still reflect scaffold-level source truth.
- Product-depth native-mobile source data must not keep scaffold residue like `Example State`, `Example County`, `Example City`, or `*.placeholder` source IDs. Use bounded sample catalog entries when live legal completeness is out of scope, and validate that they remain clearly bounded rather than placeholder-only.
- Broad native-mobile requests such as "complete the whole app to spec" must not be satisfied by scaffold, renderer, UI-section, or fixture evidence alone. Route those through the app-depth/full-spec gate, add source-backed runtime/workflow/privacy/report/source-lifecycle contracts, and keep finals explicitly bounded to the deepest verified slice until platform builds, runtime behavior, privacy/security, source data, and release evidence actually exist.
- Source-contract phase predicates must point at the real generated frontier, not the nearest earlier contract. If a later phase depends on generated platform files, runtime stores, or richer fixtures, do not let an app-depth or contract-only readiness check stand in for that missing platform/runtime layer.
- Scaffold transforms for governed native-mobile work must emit the minimum source model and fixture vocabulary required by every later deterministic transform. Do not let later renderer/runtime slices depend on IR keys, fixture fields, or coverage phrases that the scaffold path never writes.
- Product workflow evidence is a distinct native-mobile frontier after runtime-action evidence. Broad full-app work must prove generated onboarding/privacy, declaration-first discovery, source lifecycle, report actions, and user-initiated simulation surfaces before claiming product workflow readiness.
- Mobile UX surface evidence is a distinct native-mobile frontier after product workflow evidence. It should record generated Android/iOS surface structure, section/action counts, core product areas, workflow coverage, and placeholder absence while keeping simulator/device interaction and screenshots as later evidence.
- Host-run workflow evidence can prove generated surfaces and local contracts, but it must keep simulator/device interaction, live legal completeness, signing, and release packaging as separate bounded evidence.
- Local state-mutation evidence is a distinct native-mobile frontier after product workflow evidence. It must host-run representative declaration, source-decision, report, simulation, and privacy mutations into XDG state before claiming local state mutation readiness.
- Host-run local mutation evidence still does not prove on-device persistence. Keep Android/iOS simulator or device storage evidence, screenshots, signing, and release packaging as later bounded gates.
- Device-smoke evidence is a distinct native-mobile frontier after local state-mutation evidence. It must probe Android and iOS simulator/device tooling, verify generated startup/workflow surfaces, and record explicit unavailable/failed statuses instead of implying device execution.
- Device-smoke evidence is not store readiness. It can unblock diagnosis of local simulator/device availability, but signing, privacy disclosures, packaging, screenshots from a real simulator/device, and release artifacts remain separate gates.
- Release-readiness evidence is a distinct native-mobile frontier after device-smoke evidence. It must record package identity, privacy disclosure coverage, signing prerequisite status, packaging checklist, and artifact inventory before any release-readiness claim is made.
- Release-readiness evidence may be blocker-honest. It must not claim store readiness unless signed artifacts, device/simulator proof, privacy disclosures, and packaging artifacts are all present and verified.
- Native-mobile build-smoke evidence may use an App Forge Android debug APK as artifact inventory when the normal Forge pipeline has already built the workspace and local Gradle is unavailable. This must be explicit (`builder=forge` or equivalent), must point to an existing Forge artifact, and must not imply signing, simulator/device execution, iOS build success, or store readiness.
- Coverage-summary promotion across governed native-mobile phases must be canonicalized. Do not rely on one exact prior sentence when advancing scaffold -> app-depth -> runtime-state -> source-catalog -> build-evidence -> local-build-smoke -> runtime-shell summaries.
- When a broad governed run reaches a deeper verified frontier later in the same session, finalization must discard any preserved shallow verify summary and regenerate the final from the deepest verified phase. Earlier scaffold-only wording is stale evidence once runtime-shell or later readiness has been proved.
- External providers, including image generators, must be explicit configuration. Do not hide remote services behind default behavior.
- Platform control must expose status and permission readiness before write/control actions.
- Full-system piloting must go through `artificer-core desktop-pilot` observe/plan/act/verify records. Keep pilot actions one bounded step at a time, gated by the Experimental feature switch, and backed by structured desktop-control primitives.
- Desktop control is cross-platform by contract. Use `desktop-control-*` as the canonical backend/core surface; keep `macos-control-*` only as compatibility aliases.
- The preferred desktop actuator is the first-class Wizardry-installable `agent-desktop` provider, backed by accessibility trees. Legacy `osascript`, `cliclick`, `xdotool`, and screenshot commands are fallback compatibility paths, not the primary automation architecture.
- Desktop automation dependencies must be free software or non-commercial-open-source compatible when bundled or installed by Wizardry. Remote commercial model APIs may be configurable providers, but they are never bundled and must be explicit opt-in.
- Desktop write actions must distinguish provider execution from verified state change. When an app-scoped action has observable post-state, verify through a follow-up accessibility observation or vision check and fail closed if the expected state is not observed; raw typing paths must report that they are provider-exit-only and unverified.
- Vision recognition is a perception/verification channel, not the primary actuator. Prefer accessibility-tree targeting first, then explicitly configured screenshot vision providers for visual grounding, layout judgment, or post-action verification.
- Safari and Firefox must be interchangeable for ordinary GUI verification. Hardcode Safari only for Safari-specific checks; otherwise route through a browser/capture provider and default Linux to Firefox/Playwright.
- Verification records belong in `artificer-core verification` as claim/expected/falsifier/outcome/evidence data. Use them to support risky action completion instead of relying on conversational claims.
- Cognitive workspace entries belong in `artificer-core cognitive-workspace` as concise typed operational state. Do not store hidden reasoning traces there; publish hypotheses, evidence, blockers, tool requests, decisions, and risks.
- Reasoning policy presets belong in `artificer-core reasoning-policy`, not in scattered prompt text. Keep policy output explicit: compute budget, reasoning effort, verifier count, workspace use, verification use, and desktop-pilot caution.
- Memory evolution must stay shadow-first: `artificer-core memory-evolution` may propose projected memories, but active memory changes still go through the existing memory proposal/commit policy.
- Knowledge graph ingest belongs under Self-improve evidence. `artificer-core knowledge-ingest` stores claim-oriented knowledge objects and must stay gated by its Self-improve/Experimental switch while it is experimental.
- Formal checks belong in `artificer-core formal-check` as narrow invariant/spec records. Do not represent broad proof or model confidence as formal verification.
- Run interpretability belongs in `artificer-core run-interpretability` as outcome, failure-mode, and evidence reports. Keep attribution categories operational and inspectable.
- Harness evolution belongs in `artificer-core harness-evolution` as rollbackable candidates moving through proposed, trial, shadow, active, adopted, and archived states.
- Specialist model faculties belong in `artificer-core model-faculty` and whole-artifact revision proposals belong in `artificer-core artifact-regenerator`. Providers, purposes, risks, and artifact targets must be explicit.
- Run guidance from these faculties belongs in compiled-core run-context sidecars: resolved policy, completion gates, and recent operational evidence. Do not inject that guidance directly into user-visible prompts or transcripts.
- Hosted finalization must consume compiled-core run-context gates before appending final assistant messages. When a gate lacks required evidence, convert `DONE` to `VERIFY` and emit a bounded incomplete response instead of claiming completion.
- Experimental faculties must be declared through the compiled-core experimental registry and surfaced in native Preferences. Keep execution disabled when the switch is off even if schemas and audit files exist.
- Dictation is the only retained voice feature. Do not reintroduce spoken command automation, voice-command preference panes, wake phrases, or voice-action dispatch under old voice automation names.
- Capability state should be append-only where audit matters, but user-facing actions must project active state. Do not expose raw event logs as the primary memory, agent, or artifact state.
- Native preferences should expose typed core capability panels when a capability becomes operational, not just a readiness row.
- Model-routing policy must preserve the user-selected conversation model as primary. Capability consultants may be configured per capability, but hidden selected-model overrides must stay out of the run path unless the user explicitly opts into a transparent policy mode.
- In source checkouts, backend wrappers should prefer the newest local compiled `artificer-core` among `bin/`, debug, and release outputs so native UI calls stay responsive without ignoring fresh development builds. Installed bundles should prefer `bin/artificer-core`.
- Desktop control actions must stay structured and audited. Do not add a pass-through AppleScript, shell, or freeform automation endpoint.

## Verification

- Run `cargo fmt --check` and `cargo check` after Rust runtime changes.
- Run `tools/release/test-theurgy-core-runtime.sh` after changing the compiled core or native backend bridge.
- Run `tools/release/test-release-bundle-compiled-core.sh` after release staging changes.
- Run `tools/release/test-linux-native-artifact-contract.sh` after Linux native template or release artifact changes.
- Run `tools/release/test-macos-native-bundle-layout.sh` on macOS after bundle layout changes.
- Run `scripts/render-native-desktop.sh` after changing `app-blueprint/app.ir.yaml` or native templates. The generated output belongs under `${XDG_STATE_HOME:-$HOME/.local/state}/artificer/generated`, not under the repo.
