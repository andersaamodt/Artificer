# Defunct Non-Native Artificer Reference

This directory contains the old hosted/non-native Artificer surface. It is defunct and kept only as reference material for historical behavior and implementation details.

Do not implement new Artificer product work here unless the task explicitly names the defunct hosted/non-native version. Current Artificer UI work belongs in the native app surfaces, especially `generated/macos/` for macOS.

## Reference Layout

- `pages/`: page source
- `static/`: frontend assets
- `cgi/`: backend API and runtime helpers

## Development And Release Tooling

- `scripts/`: probes, family gates, wrappers, release gates, and the headless runtime client
- `tests/fixtures/`: assay and regression inputs

This directory is developer-facing. End users should install and run Artificer through the top-level public entrypoints instead.
