#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)

sh "$repo_root/.tests/test-native-settings-parity.sh"
sh "$repo_root/.tests/test-native-compose-parity.sh"

printf '%s\n' "ok native dictation contract"
