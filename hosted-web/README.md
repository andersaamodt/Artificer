# Artificer Web

This directory contains Artificer Web, the browser client for a remote Artificer runtime.

Artificer Web is a peer remote client alongside Artificer Mobile. It can be served by Artificer Native's Remote Bridge for local/LAN/Tor access, or deployed separately and pointed at a Remote Bridge endpoint when the browser UI should live away from the LLM/runtime machine.

## Layout

- `pages/`: page source
- `static/`: frontend assets
- `cgi/`: backend API and runtime helpers

## Development And Release Tooling

- `scripts/`: probes, family gates, wrappers, release gates, and the headless runtime client
- `tests/fixtures/`: assay and regression inputs

Native desktop work still lives in the generated native surfaces. Browser-client work belongs here when it improves Artificer Web or the Remote Bridge contract it consumes.
