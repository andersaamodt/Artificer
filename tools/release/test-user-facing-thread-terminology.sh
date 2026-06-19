#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
native_template="$repo_root/templates/macos/App.swift.template"
app_ir="$repo_root/app-blueprint/app.ir.yaml"

for required in \
  '"label": "New Thread"' \
  '"title": "New Thread"' \
  'Button("New Thread")' \
  'EmptyStateView(title: "No Thread Selected", systemImage: "message", detail: "Select or create a thread.")' \
  'Ask Artificer, attach files, or queue work for the selected thread.' \
  'let title = "New thread \(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short))"' \
  'status nextStatus: String? = "Thread loaded."' \
  'statusMessage = "Thread created."'
do
  if ! grep -F "$required" "$app_ir" "$native_template" >/dev/null 2>&1; then
    printf '%s\n' "visible native thread terminology is missing: $required" >&2
    exit 1
  fi
done

for banned in \
  '"label": "New Session"' \
  '"title": "New Session"' \
  'Button("New Session")' \
  'No Session Selected' \
  'Select or create a session.' \
  'queue work for the selected session.' \
  'let title = "Native session \(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short))"' \
  'status nextStatus: String? = "Session loaded."' \
  'statusMessage = "Session created."'
do
  if grep -F "$banned" "$app_ir" "$native_template" >/dev/null 2>&1; then
    printf '%s\n' "visible native copy should say Thread, not: $banned" >&2
    exit 1
  fi
done

printf '%s\n' "ok user-facing thread terminology: native visible copy says Thread instead of Session"
