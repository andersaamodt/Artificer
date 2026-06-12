# Harness Evolution Spec

## Purpose

Artificer should be able to improve its own harnesses, but only through a governed, typed, auditable path. The goal is to strengthen reliability, programming performance, and humane UX without allowing opaque self-modification or metric gaming.

## Non-Goals

- Open-ended self-editing of the live harness.
- Silent mutation of safety boundaries, audit trails, or operator controls.
- Narrow patches that optimize one benchmark while degrading general capability.

## Capability Name

`harness_evolution`

## Design Principles

- Evidence-driven: proposals must originate from durable observed failures, benchmark gaps, or repeated UX regressions.
- Typed: each proposal, trial, and promotion decision should be stored as structured data.
- Governed: the governed reasoning path should constrain harness-evolution reasoning, not just user-task reasoning.
- Reversible: every adopted change must have a rollback path.
- Operator-visible: active lineage, trials, regressions, and promotion decisions must be inspectable.

## Scope Layers

Harness evolution must track target layer explicitly:

1. reasoning policy
2. execution harness
3. control-plane UX
4. capability adapters

Examples:

- reasoning policy: governed-transform selection, planning/decomposition policy
- execution harness: retry policy, queue orchestration, fallback policy, timeout handling
- control-plane UX: timeline ordering, humane errors, trace-collapse defaults
- capability adapters: memory, image generation, desktop control, programming context

## What May Evolve

- model-routing policy
- governed-transform selection policy
- planning / decomposition policy
- retry and recovery policy
- tool-use heuristics
- prompt scaffolds
- programming workflow state projections
- humane output shaping and collapse/display policy
- benchmark and assay definitions, subject to review

## What Must Not Self-Mutate Freely

- audit logging
- approval boundaries
- filesystem and command safety policy
- external-provider disclosure rules
- governed-kernel invocation integrity
- promotion gate logic itself

Changes in those areas should remain operator-owned or require an additional review gate.

## Candidate Artifact Contract

Each candidate improvement artifact should include:

- `id`
- `created_at`
- `target_layer`
- `problem_class`
- `evidence_refs`
- `hypothesis`
- `intervention_type`
- `expected_gain`
- `risk_summary`
- `rollback_condition`
- `verification_plan`
- `touched_files`
- `touched_capabilities`
- `status`

## Promotion States

- `proposed`
- `trial`
- `shadow`
- `adopted`
- `archived`
- `rejected`

`shadow` means the candidate runs on captured tasks or replayed sessions without controlling the live session.

## Required Evidence Sources

Valid triggers include:

- repeated timeout families
- repeated malformed controller output
- repeated poor UX outcomes
- repeated tool-selection errors
- repeated programming failure families
- benchmark gaps against external baselines
- governed-transform underuse or misuse

Vague self-assessments should not trigger evolution work.

## Governed Meta-Reasoning Flow

Harness evolution should use governed transforms such as:

1. observed failures -> normalized failure taxonomy
2. failure taxonomy -> candidate causal model
3. causal model -> admissible intervention set
4. intervention set -> minimal patch or plugin proposal
5. proposal -> verification obligations
6. verification results -> promotion judgment

## Runtime Architecture

### Core capability

Expose `harness_evolution` in `artificer-core` capability inventory with explicit implementation details.

### Durable state

Store append-only evidence and active projections under the Artificer state root:

- `harness-failures/`
- `harness-proposals/`
- `harness-trials/`
- `harness-benchmarks/`
- `promotion-history/`

### Execution model

- Candidate changes run in isolated branches, plugins, or typed configuration lanes.
- The live harness adopts only through promotion.
- Regression suites must include general reasoning, programming, humane UX, and governed-usage checks.

## Promotion Gates

Promotion should require:

- measurable improvement on the motivating benchmark family
- non-regression on a fixed general suite
- non-regression on programming tasks
- non-regression on humane-output UX checks
- no increase in trace leakage
- no weakening of operator-control boundaries
- repeated wins before broad adoption

## UI Surface

Expose a harness-evolution panel within the self-improve/runtime area showing:

- active harness lineage
- recent regressions
- proposed interventions
- shadow-vs-live comparison
- adopt / revert / archive controls

## Suggested First Phase

Start with evolvable policies rather than deep self-editing:

- queue resume and retry policy
- governed-transform selection policy
- programming harness fallback policy
- output shaping and trace-collapse policy
- benchmark-guided model-routing policy

## Success Criteria

The feature is successful when it improves recurring harness failures with:

- explicit evidence
- reversible changes
- measurable gains
- no safety boundary erosion
- no buildup of contradictory harness cruft
