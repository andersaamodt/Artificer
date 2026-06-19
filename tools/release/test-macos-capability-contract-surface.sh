#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
template="$repo_root/templates/macos/App.swift.template"

grep -q 'private struct CoreCapabilityContract: Decodable, Hashable' "$template" || {
  printf '%s\n' "native capabilities model must decode typed capability contracts" >&2
  exit 1
}

for fragment in \
  'case userSurface = "user_surface"' \
  'case localOnly = "local_only"' \
  'let contract: CoreCapabilityContract' \
  'case id, name, status, scope, governed, kind, implementation, health, description, contract' \
  'container.decode(CoreCapabilityContract.self, forKey: .contract)' \
  'Activation: \\(capability.contract.activation)' \
  'Evidence: \\(capability.contract.evidence)' \
  'Surface: \\(capability.contract.userSurface)' \
  'capability.contract.localOnly' \
  'capability.contract.inspectable'
do
  grep -q "$fragment" "$template" || {
    printf '%s\n' "native capability surface missing contract fragment: $fragment" >&2
    exit 1
  }
done

printf '%s\n' "ok macOS capability contract surface: Preferences decodes and renders typed activation/evidence/user-surface contracts"
