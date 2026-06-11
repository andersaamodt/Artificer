codex_work_check_enabled() {
  options_json=$(self_improve_run_options_json 2>/dev/null || printf '{}')
  python3 - "$options_json" <<'PY'
import json
import sys

try:
    payload = json.loads(sys.argv[1] or "{}")
except Exception:
    payload = {}
enabled = payload.get("codex_work_check_enabled") is True
sys.exit(0 if enabled else 1)
PY
}

codex_work_check_root_dir() {
  printf '%s/codex-work-checks' "$mode_runtime_root"
}

codex_work_check_report_prompt() {
  cat <<'EOF'
You are checking one completed Artificer response as an independent Codex backstop.

Judge whether Artificer's output matches the user's prompt, is complete enough for the requested scope, is high quality, is honest about verification and residual risk, and avoids trace/internal scaffolding leaks.

If the output fails, propose one general Artificer upgrade that would improve future runs of this class. Do not propose a one-off patch tailored only to this exact prompt. Prefer changes to routing, controller contracts, verification gates, evidence capture, or UI feedback that address the root failure pattern.

Return only compact JSON:
{
  "status": "passed" | "failed" | "needs_review",
  "summary": "one sentence",
  "findings": ["short finding"],
  "upgrade": {
    "title": "general upgrade title or empty",
    "rationale": "why this general upgrade is needed or empty",
    "proposed_change": "what Artificer should change generally or empty",
    "scope": "controller|verification|ui|runtime|other",
    "risk_level": "low|medium|high"
  }
}
EOF
}

codex_work_check_build_report() {
  report_file=$1
  workspace_id=$2
  conversation_id=$3
  run_event_id=$4
  run_mode_value=$5
  model_name=$6
  queue_status_value=$7
  user_prompt_text=$8
  assistant_text=$9
  plan_text=${10}
  commands_json=${11}
  failures_text=${12}
  git_status_text=${13}
  git_diff_text=${14}

  {
    printf '%s\n\n' '# Artificer Work Check Report'
    printf '%s\n' '## Check Instructions'
    codex_work_check_report_prompt
    printf '\n%s\n' '## Run Metadata'
    printf '%s\n' "- workspace_id: $workspace_id"
    printf '%s\n' "- conversation_id: $conversation_id"
    printf '%s\n' "- run_event_id: $run_event_id"
    printf '%s\n' "- run_mode: $run_mode_value"
    printf '%s\n' "- model: $model_name"
    printf '%s\n' "- queue_status: $queue_status_value"
    printf '\n%s\n\n' '## User Prompt'
    printf '%s\n' "$user_prompt_text"
    printf '\n%s\n\n' '## Artificer Output'
    printf '%s\n' "$assistant_text"
    printf '\n%s\n\n' '## Plan'
    printf '%s\n' "$plan_text"
    printf '\n%s\n\n' '## Commands JSON'
    printf '%s\n' "$commands_json"
    printf '\n%s\n\n' '## Failures'
    printf '%s\n' "$failures_text"
    printf '\n%s\n\n' '## Git Status'
    printf '%s\n' "$git_status_text"
    printf '\n%s\n\n' '## Git Diff'
    printf '%s\n' "$git_diff_text"
  } > "$report_file"
}

codex_work_check_local_verdict_json() {
  report_file=$1
  python3 - "$report_file" <<'PY'
import json
import re
import sys

path = sys.argv[1]
try:
    text = open(path, "r", encoding="utf-8").read()
except Exception:
    text = ""

def section(name):
    pattern = r"^## " + re.escape(name) + r"\n(.*?)(?=^## |\Z)"
    match = re.search(pattern, text, flags=re.M | re.S)
    return (match.group(1).strip() if match else "")

prompt = section("User Prompt")
assistant = section("Artificer Output")
failures = section("Failures")
lower = assistant.lower()
findings = []
status = "passed"

if not assistant.strip():
    status = "failed"
    findings.append("Artificer produced no final output.")
if re.search(r"\b(mode_update|plan_update|done_claim|commands:|patch:)\b", lower):
    status = "failed"
    findings.append("The output appears to expose controller scaffolding or trace text.")
if re.search(r"\b(i (could not|couldn't|did not)|unable to|failed to|partial|not complete)\b", lower):
    if status != "failed":
        status = "needs_review"
    findings.append("The output signals incomplete work or a blocked result.")
if failures.strip():
    if status != "failed":
        status = "needs_review"
    findings.append("The run recorded failure evidence that should be reviewed.")

prompt_words = {w for w in re.findall(r"[a-zA-Z][a-zA-Z0-9_-]{3,}", prompt.lower()) if w not in {"that", "this", "with", "from", "should", "would", "could", "there", "after", "each", "prompt"}}
assistant_lower = assistant.lower()
missing_keywords = [w for w in sorted(prompt_words)[:80] if w not in assistant_lower]
if prompt_words and len(missing_keywords) > max(6, len(prompt_words) * 0.65):
    if status != "failed":
        status = "needs_review"
    findings.append("The output has weak lexical coverage of the prompt and may not address the requested scope.")

if not findings:
    findings.append("The output is non-empty, does not expose controller scaffolding, and has no recorded failure evidence.")

upgrade = {
    "title": "",
    "rationale": "",
    "proposed_change": "",
    "scope": "verification",
    "risk_level": "medium",
}
if status != "passed":
    upgrade = {
        "title": "Add prompt-output acceptance gating for weak completions",
        "rationale": "The backstop found signs that the final output may be incomplete, mismatched, or contaminated by internal scaffolding.",
        "proposed_change": "Add a general acceptance gate that compares the prompt, final output, failure evidence, and verification artifacts before marking a run done; route failures to a repair pass or an explicit bounded final instead of delivering an overbroad completion.",
        "scope": "verification",
        "risk_level": "medium",
    }

summary = {
    "passed": "Codex work check passed.",
    "failed": "Codex work check failed and proposed a general Artificer upgrade.",
    "needs_review": "Codex work check needs review and proposed a general Artificer upgrade.",
}[status]

print(json.dumps({
    "status": status,
    "summary": summary,
    "findings": findings[:6],
    "upgrade": upgrade,
}, ensure_ascii=False, separators=(",", ":")))
PY
}

codex_work_check_normalize_verdict_json() {
  raw_json=$1
  fallback_json=$2
  python3 - "$raw_json" "$fallback_json" <<'PY'
import json
import sys

raw_json, fallback_json = sys.argv[1:3]
try:
    payload = json.loads(raw_json or "{}")
except Exception:
    payload = {}
try:
    fallback = json.loads(fallback_json or "{}")
except Exception:
    fallback = {}

if not isinstance(payload, dict):
    payload = {}
status = str(payload.get("status", "")).strip().lower()
if status not in {"passed", "failed", "needs_review"}:
    status = str(fallback.get("status", "needs_review")).strip().lower()
    if status not in {"passed", "failed", "needs_review"}:
        status = "needs_review"
summary = " ".join(str(payload.get("summary") or fallback.get("summary") or "Codex work check completed.").split()).strip()
findings_raw = payload.get("findings")
if not isinstance(findings_raw, list):
    findings_raw = fallback.get("findings") if isinstance(fallback.get("findings"), list) else []
findings = []
for item in findings_raw:
    text = " ".join(str(item).split()).strip()
    if text:
        findings.append(text[:420])
    if len(findings) >= 6:
        break
upgrade_raw = payload.get("upgrade") if isinstance(payload.get("upgrade"), dict) else {}
fallback_upgrade = fallback.get("upgrade") if isinstance(fallback.get("upgrade"), dict) else {}
upgrade = {}
for key in ("title", "rationale", "proposed_change"):
    value = " ".join(str(upgrade_raw.get(key) or fallback_upgrade.get(key) or "").split()).strip()
    upgrade[key] = value[:900]
scope = str(upgrade_raw.get("scope") or fallback_upgrade.get("scope") or "other").strip().lower()
if scope not in {"controller", "verification", "ui", "runtime", "other"}:
    scope = "other"
risk = str(upgrade_raw.get("risk_level") or fallback_upgrade.get("risk_level") or "medium").strip().lower()
if risk not in {"low", "medium", "high"}:
    risk = "medium"
upgrade["scope"] = scope
upgrade["risk_level"] = risk
if status == "passed":
    upgrade = {"title": "", "rationale": "", "proposed_change": "", "scope": scope, "risk_level": risk}
print(json.dumps({
    "status": status,
    "summary": summary,
    "findings": findings,
    "upgrade": upgrade,
}, ensure_ascii=False, separators=(",", ":")))
PY
}

codex_work_check_run_external_json() {
  report_file=$1
  command_value=$(trim "${ARTIFICER_CODEX_WORK_CHECK_COMMAND:-}")
  [ -n "$command_value" ] || return 1

  prompt_file=$(mktemp)
  output_file=$(mktemp)
  codex_work_check_report_prompt > "$prompt_file"
  timeout_cmd=""
  if command -v timeout >/dev/null 2>&1; then
    timeout_cmd="timeout 180"
  elif command -v gtimeout >/dev/null 2>&1; then
    timeout_cmd="gtimeout 180"
  fi
  if [ -n "$timeout_cmd" ]; then
    if ARTIFICER_CODEX_WORK_CHECK_REPORT="$report_file" ARTIFICER_CODEX_WORK_CHECK_PROMPT="$prompt_file" sh -c "$timeout_cmd $command_value" < "$report_file" > "$output_file" 2>/dev/null; then
      sed -n '1,240p' "$output_file"
      rm -f "$prompt_file" "$output_file"
      return 0
    fi
  elif ARTIFICER_CODEX_WORK_CHECK_REPORT="$report_file" ARTIFICER_CODEX_WORK_CHECK_PROMPT="$prompt_file" sh -c "$command_value" < "$report_file" > "$output_file" 2>/dev/null; then
    sed -n '1,240p' "$output_file"
    rm -f "$prompt_file" "$output_file"
    return 0
  fi
  rm -f "$prompt_file" "$output_file"
  return 1
}

codex_work_check_for_run_json() {
  workspace_id=$1
  conversation_id=$2
  run_event_id=$3
  run_mode_value=$4
  model_name=$5
  queue_status_value=$6
  user_prompt_text=$7
  assistant_text=$8
  plan_text=$9
  commands_json=${10}
  failures_text=${11}
  git_status_text=${12}
  git_diff_text=${13}

  root_dir=$(codex_work_check_root_dir)
  mkdir -p "$root_dir"
  safe_event_id=$(printf '%s' "$run_event_id" | sed 's/[^A-Za-z0-9._-]/-/g')
  [ -n "$safe_event_id" ] || safe_event_id=$(new_id)
  report_file="$root_dir/$safe_event_id.md"
  verdict_file="$root_dir/$safe_event_id.json"

  codex_work_check_build_report \
    "$report_file" \
    "$workspace_id" \
    "$conversation_id" \
    "$safe_event_id" \
    "$run_mode_value" \
    "$model_name" \
    "$queue_status_value" \
    "$user_prompt_text" \
    "$assistant_text" \
    "$plan_text" \
    "$commands_json" \
    "$failures_text" \
    "$git_status_text" \
    "$git_diff_text"

  fallback_json=$(codex_work_check_local_verdict_json "$report_file")
  reviewer="local-fallback"
  raw_external=""
  if raw_external=$(codex_work_check_run_external_json "$report_file" 2>/dev/null); then
    reviewer="codex"
  else
    raw_external=""
  fi
  if [ -n "$(trim "$raw_external")" ]; then
    verdict_json=$(codex_work_check_normalize_verdict_json "$raw_external" "$fallback_json")
  else
    verdict_json=$(codex_work_check_normalize_verdict_json "$fallback_json" "$fallback_json")
  fi
  printf '%s\n' "$verdict_json" > "$verdict_file"

  report_json=$(json_escape "$report_file")
  verdict_path_json=$(json_escape "$verdict_file")
  reviewer_json=$(json_escape "$reviewer")
  python3 - "$verdict_json" "$report_json" "$verdict_path_json" "$reviewer_json" <<'PY'
import json
import sys

verdict_json, report_json, verdict_path_json, reviewer_json = sys.argv[1:5]
try:
    payload = json.loads(verdict_json or "{}")
except Exception:
    payload = {"status": "needs_review", "summary": "Codex work check could not be parsed.", "findings": [], "upgrade": {}}
payload["reviewer"] = json.loads('"' + reviewer_json + '"')
payload["report_path"] = json.loads('"' + report_json + '"')
payload["verdict_path"] = json.loads('"' + verdict_path_json + '"')
print(json.dumps(payload, ensure_ascii=False, separators=(",", ":")))
PY
}
