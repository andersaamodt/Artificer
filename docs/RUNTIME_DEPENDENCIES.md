# Runtime Dependencies

Artificer prefers POSIX shell for runtime paths, but some features rely on extra system tools.

## Required For Core Runtime

- POSIX shell (`/bin/sh`)
- standard POSIX userland (`awk`, `sed`, `grep`, `find`, `mktemp`, `tr`, `wc`)
- `python3` (used by automations schedule normalization and self-improvement pipelines)
- `perl` (used by advanced run parsing/normalization and patch/runtime transforms)
- Governed Work Kernel executable (`governed-work-kernel`) for governed reasoning records, typed continuation, and final acceptance gates. It is a separately installed AGPL-3.0-or-later runtime dependency, not bundled or linked into Artificer.

## Optional / Feature-Gated

- `node`: used for JS syntax checks when available
- `jq`: used by selected diagnostic/probe tooling
- Ollama CLI/runtime: required for local model inference

## Dependency Tightening Notes

- Core bootstrap text-normalization paths now include shell fallback behavior when `perl` is unavailable for basic sanitization.
- Probe and assay scripts may continue to use Python/Perl where they provide major clarity or robustness benefits.
- Governed Work Kernel integration must stay at a process/file boundary such as CLI plus JSON/files. Do not vendor, link, or copy its upstream Rust crates into Artificer.
- All reasoning-bearing runs must initialize a governed record, record their reasoning transform, and pass the governed acceptance gate before finalizing as done.
