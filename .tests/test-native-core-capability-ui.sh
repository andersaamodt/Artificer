#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
. "$root/scripts/artificer-paths.sh"
template="$root/templates/macos/App.swift.template"
generated="$(artificer_generated_root)/macos/Sources/App/App.swift"

for file in "$template" "$generated"; do
  grep -q 'PreferencesSection("Persistent Memory")' "$file" || {
    printf '%s\n' "Native runtime preferences should expose persistent memory: $file" >&2
    exit 1
  }
  grep -q 'PreferencesSection("Background Agents")' "$file" || {
    printf '%s\n' "Native runtime preferences should expose background agents: $file" >&2
    exit 1
  }
  grep -q 'PreferencesSection("Image Generation")' "$file" || {
    printf '%s\n' "Native runtime preferences should expose image generation: $file" >&2
    exit 1
  }
  grep -q 'PreferencesSection("Desktop Control")' "$file" || {
    printf '%s\n' "Native runtime preferences should expose desktop control: $file" >&2
    exit 1
  }
  grep -q 'capabilities registered' "$file" || {
    printf '%s\n' "Native runtime preferences should describe the broader capability registry: $file" >&2
    exit 1
  }
  grep -q 'promotionCandidate' "$file" || {
    printf '%s\n' "Native runtime preferences should decode capability promotion candidates: $file" >&2
    exit 1
  }
  grep -q 'promotionPriority' "$file" || {
    printf '%s\n' "Native runtime preferences should decode capability promotion priority: $file" >&2
    exit 1
  }
  grep -q 'promotionTarget' "$file" || {
    printf '%s\n' "Native runtime preferences should decode capability promotion target: $file" >&2
    exit 1
  }
  grep -q 'implementation' "$file" || {
    printf '%s\n' "Native runtime preferences should show capability implementation type: $file" >&2
    exit 1
  }
  grep -q 'coreCapabilityFilterOptions' "$file" || {
    printf '%s\n' "Native runtime preferences should expose capability registry filters: $file" >&2
    exit 1
  }
  grep -q 'accessibilityLabel("Capability view' "$file" || {
    printf '%s\n' "Native runtime preferences should expose named capability filter buttons: $file" >&2
    exit 1
  }
  grep -q 'Semantic Faculties' "$file" || {
    printf '%s\n' "Native runtime preferences should group semantic capabilities separately: $file" >&2
    exit 1
  }
  grep -q 'Hosted Runtime' "$file" || {
    printf '%s\n' "Native runtime preferences should group hosted runtime capabilities separately: $file" >&2
    exit 1
  }
  grep -q 'health' "$file" || {
    printf '%s\n' "Native runtime preferences should surface per-capability health: $file" >&2
    exit 1
  }
  grep -q 'runBackend("image-generate"' "$file" || {
    printf '%s\n' "Native runtime preferences should call the image generation backend: $file" >&2
    exit 1
  }
  grep -q 'runBackend("background-agent-upsert"' "$file" || {
    printf '%s\n' "Native runtime preferences should call the background agent backend: $file" >&2
    exit 1
  }
  grep -q 'runBackend("memory-commit"' "$file" || {
    printf '%s\n' "Native runtime preferences should call the persistent memory backend: $file" >&2
    exit 1
  }
  grep -q 'runBackend("desktop-control-click"' "$file" || {
    printf '%s\n' "Native runtime preferences should call the desktop click backend: $file" >&2
    exit 1
  }
  grep -q 'timeoutSeconds(for action: String)' "$file" || {
    printf '%s\n' "Native backend calls should have action-aware default timeouts: $file" >&2
    exit 1
  }
  grep -q '"self-improve-run", "automation-run"' "$file" || {
    printf '%s\n' "Native backend timeout policy should preserve deliberate long-running actions: $file" >&2
    exit 1
  }
done

printf '%s\n' "ok native core capability UI"
