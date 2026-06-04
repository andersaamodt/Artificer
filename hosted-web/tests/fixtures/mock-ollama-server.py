#!/usr/bin/env python3
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


MODEL_NAME = "stub-model:latest"


def controller_output(prompt: str) -> str:
    if "You are Code Reviewer mode" in prompt:
        return (
            "REVIEW_DECISION:\n"
            "done\n\n"
            "REVIEW_FEEDBACK:\n"
            "No actionable findings.\n"
        )

    if "You are a high-quality conversational assistant." in prompt:
        return (
            "Outcome: The governed reasoning path compared the options and chose the lower-risk reversible step first.\n"
            "Verification Evidence: The answer names the decision, the evidence basis, the main risk, and the next improvement.\n"
            "Risks: The result is bounded to the stated scenario and should be revisited if new constraints appear.\n"
            "Next Improvement: Capture the next observation after trying the reversible step.\n"
        )

    if (
        "hello.sh" in prompt
        and (
            "approval_required" in prompt
            or "Command approval required before execution." in prompt
            or "awaiting command approval" in prompt
            or "previously approved command:" in prompt
        )
    ):
        return (
            "MODE_UPDATE:\n"
            "target=hello.sh\n"
            "blocking=none\n"
            "confidence=0.92\n\n"
            "COMMANDS:\n"
            "test -f hello.sh\n"
            "./hello.sh\n\n"
            "CONTRACT:\n"
            "NONE\n\n"
            "PATCH:\n"
            "NONE\n\n"
            "DONE_CLAIM:\n"
            "yes\n\n"
            "PLAN_UPDATE:\n"
            "Goal:\n"
            "- finish the requested shell script slice\n"
            "Subgoals:\n"
            "- confirm the file exists\n"
            "- run the script and capture output\n"
            "Constraints:\n"
            "- stay inside the workspace root\n"
            "Unknowns:\n"
            "- none\n"
            "Next Action:\n"
            "- finalize the response\n"
            "Completion Criteria:\n"
            "- script output is verified in this run\n\n"
            "CHECKPOINT:\n"
            "- verification commands are ready\n\n"
            "DECISION_REQUEST:\n"
            "NONE\n\n"
            "FINAL:\n"
            "Outcome: Created hello.sh and verified it by running the script.\n"
            "Verification Evidence: `test -f hello.sh` succeeded and `./hello.sh` printed `Hello, world!`.\n"
            "Risks: Residual risk is low because the change is isolated to one shell script.\n"
            "Next Improvement: Add a focused shell test if this script becomes part of a larger tool.\n"
        )

    if (
        "hello.sh" in prompt
        and (
            "Current mode: INVESTIGATE" in prompt
            or "Current mode: DESIGN" in prompt
        )
        and (
            "./hello.sh" in prompt
            or "Top files (max depth 2):\nhello.sh" in prompt
            or "find . -maxdepth 2 -type f" in prompt
        )
    ):
        return (
            "MODE_UPDATE:\n"
            "target=hello.sh\n"
            "blocking=none\n"
            "confidence=0.92\n\n"
            "COMMANDS:\n"
            "test -f hello.sh\n"
            "./hello.sh\n\n"
            "CONTRACT:\n"
            "NONE\n\n"
            "PATCH:\n"
            "NONE\n\n"
            "DONE_CLAIM:\n"
            "yes\n\n"
            "PLAN_UPDATE:\n"
            "Goal:\n"
            "- finish the requested shell script slice\n"
            "Subgoals:\n"
            "- confirm the file exists\n"
            "- run the script and capture output\n"
            "Constraints:\n"
            "- stay inside the workspace root\n"
            "Unknowns:\n"
            "- none\n"
            "Next Action:\n"
            "- finalize the response\n"
            "Completion Criteria:\n"
            "- script output is verified in this run\n\n"
            "CHECKPOINT:\n"
            "- verification commands are ready\n\n"
            "DECISION_REQUEST:\n"
            "NONE\n\n"
            "FINAL:\n"
            "Outcome: Created hello.sh and verified it by running the script.\n"
            "Verification Evidence: `test -f hello.sh` succeeded and `./hello.sh` printed `Hello, world!`.\n"
            "Risks: Residual risk is low because the change is isolated to one shell script.\n"
            "Next Improvement: Add a focused shell test if this script becomes part of a larger tool.\n"
        )

    if "Current mode: VERIFY" in prompt:
        return (
            "MODE_UPDATE:\n"
            "target=hello.sh\n"
            "blocking=none\n"
            "confidence=0.92\n\n"
            "COMMANDS:\n"
            "test -f hello.sh\n"
            "./hello.sh\n\n"
            "CONTRACT:\n"
            "NONE\n\n"
            "PATCH:\n"
            "NONE\n\n"
            "DONE_CLAIM:\n"
            "yes\n\n"
            "PLAN_UPDATE:\n"
            "Goal:\n"
            "- finish the requested shell script slice\n"
            "Subgoals:\n"
            "- confirm the file exists\n"
            "- run the script and capture output\n"
            "Constraints:\n"
            "- stay inside the workspace root\n"
            "Unknowns:\n"
            "- none\n"
            "Next Action:\n"
            "- finalize the response\n"
            "Completion Criteria:\n"
            "- script output is verified in this run\n\n"
            "CHECKPOINT:\n"
            "- verification commands are ready\n\n"
            "DECISION_REQUEST:\n"
            "NONE\n\n"
            "FINAL:\n"
            "Outcome: Created hello.sh and verified it by running the script.\n"
            "Verification Evidence: `test -f hello.sh` succeeded and `./hello.sh` printed `Hello, world!`.\n"
            "Risks: Residual risk is low because the change is isolated to one shell script.\n"
            "Next Improvement: Add a focused shell test if this script becomes part of a larger tool.\n"
        )

    if "Current mode: IMPLEMENT" in prompt:
        return (
            "MODE_UPDATE:\n"
            "target=hello.sh\n"
            "blocking=none\n"
            "confidence=0.78\n\n"
            "COMMANDS:\n"
            "NONE\n\n"
            "CONTRACT:\n"
            "NONE\n\n"
            "PATCH:\n"
            "```diff\n"
            "--- /dev/null\n"
            "+++ b/hello.sh\n"
            "@@ -0,0 +1,2 @@\n"
            "+#!/bin/sh\n"
            "+printf '%s\\n' 'Hello, world!'\n"
            "```\n\n"
            "DONE_CLAIM:\n"
            "no\n\n"
            "PLAN_UPDATE:\n"
            "Goal:\n"
            "- create the requested script\n"
            "Subgoals:\n"
            "- add a POSIX shell entrypoint\n"
            "- print the requested text\n"
            "Constraints:\n"
            "- touch only the requested file\n"
            "Unknowns:\n"
            "- none\n"
            "Next Action:\n"
            "- verify the script with a direct command\n"
            "Completion Criteria:\n"
            "- script exists and passes runtime verification\n\n"
            "CHECKPOINT:\n"
            "- patch ready for application\n\n"
            "DECISION_REQUEST:\n"
            "NONE\n\n"
            "FINAL:\n"
            "NONE\n"
        )

    if "Current mode: DESIGN" in prompt:
        return (
            "MODE_UPDATE:\n"
            "target=hello.sh\n"
            "blocking=none\n"
            "confidence=0.63\n\n"
            "COMMANDS:\n"
            "NONE\n\n"
            "CONTRACT:\n"
            "- create hello.sh in the workspace root as a POSIX shell script\n"
            "- keep the change to one file\n"
            "- verify by executing the script in the workspace\n\n"
            "PATCH:\n"
            "NONE\n\n"
            "DONE_CLAIM:\n"
            "no\n\n"
            "PLAN_UPDATE:\n"
            "Goal:\n"
            "- implement the requested shell script\n"
            "Subgoals:\n"
            "- define the target file\n"
            "- constrain the patch to one file\n"
            "- reserve verification for the next phase\n"
            "Constraints:\n"
            "- use POSIX sh\n"
            "Unknowns:\n"
            "- none\n"
            "Next Action:\n"
            "- emit the patch for hello.sh\n"
            "Completion Criteria:\n"
            "- a valid unified diff is ready for application\n\n"
            "CHECKPOINT:\n"
            "- contract established for one-file shell script change\n\n"
            "DECISION_REQUEST:\n"
            "NONE\n\n"
            "FINAL:\n"
            "NONE\n"
        )

    if "Current mode: INVESTIGATE" in prompt:
        return (
            "MODE_UPDATE:\n"
            "target=workspace layout\n"
            "blocking=none\n"
            "confidence=0.51\n\n"
            "COMMANDS:\n"
            "pwd\n"
            "ls\n"
            "git status --short\n\n"
            "CONTRACT:\n"
            "NONE\n\n"
            "PATCH:\n"
            "NONE\n\n"
            "DONE_CLAIM:\n"
            "no\n\n"
            "PLAN_UPDATE:\n"
            "Goal:\n"
            "- inspect the workspace before editing\n"
            "Subgoals:\n"
            "- confirm the working directory\n"
            "- list top-level files\n"
            "- inspect git status\n"
            "Constraints:\n"
            "- do not edit files during investigation\n"
            "Unknowns:\n"
            "- whether target files already exist\n"
            "Next Action:\n"
            "- switch to design once discovery is complete\n"
            "Completion Criteria:\n"
            "- enough workspace context exists to design the patch\n\n"
            "CHECKPOINT:\n"
            "- discovery commands selected\n\n"
            "DECISION_REQUEST:\n"
            "NONE\n\n"
            "FINAL:\n"
            "NONE\n"
        )

    return (
        "MODE_UPDATE:\n"
        "target=none\n"
        "blocking=none\n"
        "confidence=0.50\n\n"
        "COMMANDS:\n"
        "NONE\n\n"
        "CONTRACT:\n"
        "NONE\n\n"
        "PATCH:\n"
        "NONE\n\n"
        "DONE_CLAIM:\n"
        "no\n\n"
        "PLAN_UPDATE:\n"
        "Goal:\n"
        "- await a supported prompt\n"
        "Subgoals:\n"
        "- none\n"
        "Constraints:\n"
        "- none\n"
        "Unknowns:\n"
        "- none\n"
        "Next Action:\n"
        "- none\n"
        "Completion Criteria:\n"
        "- none\n\n"
        "CHECKPOINT:\n"
        "- fallback output emitted\n\n"
        "DECISION_REQUEST:\n"
        "NONE\n\n"
        "FINAL:\n"
        "NONE\n"
    )


class Handler(BaseHTTPRequestHandler):
    def _read_json(self):
      length = int(self.headers.get("Content-Length", "0"))
      raw = self.rfile.read(length) if length else b"{}"
      return json.loads(raw.decode("utf-8"))

    def do_GET(self):
        if self.path == "/api/tags":
            payload = {"models": [{"name": MODEL_NAME}]}
            encoded = json.dumps(payload).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(encoded)))
            self.end_headers()
            self.wfile.write(encoded)
            return
        self.send_error(404)

    def do_POST(self):
        if self.path != "/api/generate":
            self.send_error(404)
            return

        payload = self._read_json()
        prompt = payload.get("prompt", "")
        stream = bool(payload.get("stream"))
        text = controller_output(prompt)

        if stream:
            encoded = (json.dumps({"response": text, "done": True}) + "\n").encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/x-ndjson")
            self.send_header("Content-Length", str(len(encoded)))
            self.end_headers()
            self.wfile.write(encoded)
            return

        encoded = json.dumps({"response": text, "done": True}).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def log_message(self, fmt, *args):
        return


def main() -> int:
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 11434
    server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    server.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
