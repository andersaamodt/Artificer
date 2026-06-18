#!/bin/sh
set -eu

case "${1-}" in
--help|--usage|-h)
  cat <<'USAGE'
Usage: install-desktop-control-provider.sh [agent-desktop]

Installs or verifies Artificer's first-class desktop automation provider.
The provider must be free software or non-commercial-open-source compatible.

Providers:
  agent-desktop   Apache-2.0 accessibility-tree CLI for macOS, Linux, Windows
USAGE
  exit 0
  ;;
esac

provider=${1:-agent-desktop}

case "$provider" in
agent-desktop)
  ;;
*)
  printf '%s\n' "unsupported desktop control provider: $provider" >&2
  exit 1
  ;;
esac

if command -v agent-desktop >/dev/null 2>&1; then
  printf '{"success":true,"provider":"agent-desktop","installed":true,"command":"%s","license":"Apache-2.0"}\n' "$(command -v agent-desktop)"
  exit 0
fi

if ! command -v cargo >/dev/null 2>&1; then
  printf '%s\n' "cargo is required to install agent-desktop" >&2
  exit 1
fi

cargo install agent-desktop

if ! command -v agent-desktop >/dev/null 2>&1; then
  printf '%s\n' "agent-desktop install completed but command was not found on PATH" >&2
  exit 1
fi

printf '{"success":true,"provider":"agent-desktop","installed":true,"command":"%s","license":"Apache-2.0"}\n' "$(command -v agent-desktop)"
