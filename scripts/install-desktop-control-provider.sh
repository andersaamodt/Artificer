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

install_timeout=${ARTIFICER_DESKTOP_CONTROL_INSTALL_TIMEOUT_SEC:-900}
case "$install_timeout" in
  ''|*[!0-9]*)
    install_timeout=900
    ;;
esac

if command -v python3 >/dev/null 2>&1; then
  python3 - "$install_timeout" <<'PY'
import subprocess
import sys

timeout_seconds = int(sys.argv[1])
try:
    result = subprocess.run(["cargo", "install", "--locked", "agent-desktop"], timeout=timeout_seconds)
except subprocess.TimeoutExpired:
    sys.stderr.write(f"agent-desktop install timed out after {timeout_seconds}s\n")
    raise SystemExit(124)
raise SystemExit(result.returncode)
PY
else
  cargo install --locked agent-desktop
fi

if ! command -v agent-desktop >/dev/null 2>&1; then
  printf '%s\n' "agent-desktop install completed but command was not found on PATH" >&2
  exit 1
fi

printf '{"success":true,"provider":"agent-desktop","installed":true,"command":"%s","license":"Apache-2.0"}\n' "$(command -v agent-desktop)"
