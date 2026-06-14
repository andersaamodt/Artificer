#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd)
. "$repo_root/scripts/artificer-paths.sh"

if ! command -v cargo >/dev/null 2>&1; then
  printf '%s\n' "cargo is required for the experimental desktop pilot core test" >&2
  exit 1
fi

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/artificer-experimental-pilot.XXXXXX")
trap 'rm -rf "$tmp_root"' EXIT INT TERM

state_root="$tmp_root/state"
config_root="$tmp_root/config"
mkdir -p "$state_root" "$config_root"

(
  cd "$repo_root"
  sh "$repo_root/scripts/artificer-cargo" build --bin artificer-core >/dev/null
)

core=$(artificer_core_binary_path debug)
[ -x "$core" ] || {
  printf '%s\n' "missing compiled artificer-core: $core" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" experimental state > "$tmp_root/experimental.json"
python3 - "$tmp_root/experimental.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
features = {item.get("id"): item for item in payload.get("features", [])}
required = {
    "desktop_pilot",
    "verification_policy",
    "cognitive_workspace",
    "memory_evolution",
    "knowledge_graph_ingest",
    "formal_check",
    "run_interpretability",
    "harness_evolution",
    "artifact_regenerator",
}
missing = sorted(required - set(features))
assert not missing, missing
assert features["desktop_pilot"].get("enabled") is False, features["desktop_pilot"]
assert features["knowledge_graph_ingest"].get("tab") == "self-improve", features["knowledge_graph_ingest"]
PY

ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" desktop-pilot state > "$tmp_root/pilot-state.json"
python3 - "$tmp_root/pilot-state.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("enabled") is False, payload
assert "act" in payload.get("actions", []), payload
assert payload.get("write_policy") == "one-bounded-action-then-verify", payload
PY

ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" reasoning-policy state > "$tmp_root/reasoning-policy.json"
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" reasoning-policy resolve --policy verify > "$tmp_root/reasoning-verify.json"
python3 - "$tmp_root/reasoning-policy.json" "$tmp_root/reasoning-verify.json" <<'PY'
import json
import sys

state = json.load(open(sys.argv[1]))
policies = {item.get("id"): item for item in state.get("policies", [])}
for required in ["fast", "balanced", "deep", "verify", "debate", "formalize", "computer-pilot"]:
    assert required in policies, policies
resolved = json.load(open(sys.argv[2]))["policy"]
assert resolved.get("id") == "verify", resolved
assert resolved.get("use_verification") is True, resolved
assert resolved.get("verifier_count") >= 2, resolved
PY

if ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" desktop-pilot act --action keystroke --key 36 > "$tmp_root/disabled-act.json"; then
  printf '%s\n' "desktop pilot action unexpectedly succeeded while disabled" >&2
  exit 1
fi
grep '"desktop pilot is disabled' "$tmp_root/disabled-act.json" >/dev/null || {
  printf '%s\n' "disabled desktop pilot action did not report safety gate" >&2
  exit 1
}

ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" experimental set --feature desktop_pilot --enabled 1 > "$tmp_root/enabled.json"
python3 - "$tmp_root/enabled.json" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
features = {item.get("id"): item for item in payload.get("features", [])}
assert features["desktop_pilot"].get("enabled") is True, features["desktop_pilot"]
PY

ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" desktop-pilot plan --goal "Verify pilot contract" --expected "plan record" --falsifier "missing record" > "$tmp_root/plan.json"
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" desktop-pilot verify --prediction-id pilot-plan-test --outcome "passed" --evidence "contract test" > "$tmp_root/verify.json"
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" verification predict --scope "test" --claim "verification records work" --expected "prediction id" --falsifier "missing id" > "$tmp_root/verification-predict.json"
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" verification record --prediction-id "verify-pred-test" --outcome "passed" --evidence "contract test" > "$tmp_root/verification-record.json"

python3 - "$tmp_root/plan.json" "$tmp_root/verify.json" "$state_root/core/desktop-pilot.jsonl" "$tmp_root/verification-predict.json" "$tmp_root/verification-record.json" "$state_root/core/verification.jsonl" <<'PY'
import json
import sys

plan = json.load(open(sys.argv[1]))
verify = json.load(open(sys.argv[2]))
assert plan.get("success") is True, plan
assert verify.get("success") is True, verify
records = [json.loads(line) for line in open(sys.argv[3]) if line.strip()]
kinds = {record.get("kind") for record in records}
assert "desktop-pilot-plan" in kinds, records
assert "desktop-pilot-verification" in kinds, records
prediction = json.load(open(sys.argv[4]))
outcome = json.load(open(sys.argv[5]))
assert prediction.get("success") is True, prediction
assert outcome.get("success") is True, outcome
verification_records = [json.loads(line) for line in open(sys.argv[6]) if line.strip()]
verification_kinds = {record.get("kind") for record in verification_records}
assert "verification-prediction" in verification_kinds, verification_records
assert "verification-outcome" in verification_kinds, verification_records
PY

if ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" cognitive-workspace publish --kind hypothesis --summary "workspace should be gated" > "$tmp_root/workspace-disabled.json"; then
  printf '%s\n' "cognitive workspace publish unexpectedly succeeded while disabled" >&2
  exit 1
fi
grep '"cognitive workspace is disabled' "$tmp_root/workspace-disabled.json" >/dev/null || {
  printf '%s\n' "disabled cognitive workspace publish did not report safety gate" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" experimental set --feature cognitive_workspace --enabled 1 >/dev/null
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" cognitive-workspace publish --kind hypothesis --summary "blackboard records work" --evidence "contract test" --workspace-id ws --conversation-id conv > "$tmp_root/workspace-publish.json"
python3 - "$tmp_root/workspace-publish.json" "$state_root/core/cognitive-workspace.jsonl" <<'PY'
import json
import sys

published = json.load(open(sys.argv[1]))
assert published.get("success") is True, published
records = [json.loads(line) for line in open(sys.argv[2]) if line.strip()]
assert records[-1].get("entry_kind") == "hypothesis", records
PY

if ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" memory-evolution propose --source run --summary "memory should be gated" > "$tmp_root/memory-evolution-disabled.json"; then
  printf '%s\n' "memory evolution unexpectedly succeeded while disabled" >&2
  exit 1
fi
grep '"memory evolution is disabled' "$tmp_root/memory-evolution-disabled.json" >/dev/null || {
  printf '%s\n' "disabled memory evolution did not report safety gate" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" experimental set --feature memory_evolution --enabled 1 >/dev/null
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" memory-evolution propose --source run --summary "Accepted memories need conflict-aware projection" --confidence 0.72 > "$tmp_root/memory-evolution.json"
python3 - "$tmp_root/memory-evolution.json" "$state_root/core/memory-evolution.jsonl" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
records = [json.loads(line) for line in open(sys.argv[2]) if line.strip()]
assert records[-1].get("promotion_state") == "shadow", records
PY

if ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" knowledge-ingest ingest --source paper --title "Gated" --content "Knowledge graph ingest should be gated." > "$tmp_root/knowledge-disabled.json"; then
  printf '%s\n' "knowledge ingest unexpectedly succeeded while disabled" >&2
  exit 1
fi
grep '"knowledge graph ingest is disabled' "$tmp_root/knowledge-disabled.json" >/dev/null || {
  printf '%s\n' "disabled knowledge ingest did not report safety gate" >&2
  exit 1
}
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" experimental set --feature knowledge_graph_ingest --enabled 1 >/dev/null
ARTIFICER_STATE_ROOT="$state_root" ARTIFICER_CONFIG_ROOT="$config_root" "$core" knowledge-ingest ingest --source paper --title "Agents K" --content "Scientific agents need claim graphs. Evidence should remain attached to methods. Contradictions need explicit records." > "$tmp_root/knowledge.json"
python3 - "$tmp_root/knowledge.json" "$state_root/core/knowledge-ingest.jsonl" <<'PY'
import json
import sys

payload = json.load(open(sys.argv[1]))
assert payload.get("success") is True, payload
assert payload.get("claims") >= 2, payload
records = [json.loads(line) for line in open(sys.argv[2]) if line.strip()]
assert records[-1].get("kind") == "knowledge-object", records
assert len(records[-1].get("claims") or []) >= 2, records
PY

printf '%s\n' "ok experimental desktop pilot core: flags, policies, safety gates, verification, workspace, memory, knowledge, and records"
