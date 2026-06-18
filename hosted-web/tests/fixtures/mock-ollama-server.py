#!/usr/bin/env python3
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


MODEL_NAME = "stub-model:latest"


def controller_output(prompt: str) -> str:
    if "previous answer failed the requested chained-transform story constraints" in prompt.lower():
        return (
            "Part 1: The Bone-White Compass\n"
            "Mara found the bone-white compass locked inside an empty birdcage at the edge of the salt marsh. "
            "When she breathed on its glass, the needle softened into a silver fish that leapt from her hand and flashed toward the cliffs.\n\n"
            "Part 2: The Silver Fish\n"
            "The silver fish swam through the air ahead of Mara, leaving wet sparks over the black stones. "
            "At the cliff wall it struck the rock, and its scales transformed into glowing windows that opened one by one.\n\n"
            "Part 3: The Glowing Windows\n"
            "Mara looked through the brightest glowing window and saw a room where rain fell upward into a waiting bowl. "
            "The window folded into itself, became a rainwater clock, and began ticking backward toward midnight.\n\n"
            "Part 4: The Rainwater Clock\n"
            "The rainwater clock counted down in droplets, each one carrying a forgotten name from Mara's childhood. "
            "When the last drop rose, the clock hardened into a blue key cold enough to frost her fingers.\n\n"
            "Part 5: The Blue Key\n"
            "Mara carried the blue key into the next storm, where a door-shaped sheet of rain appeared on the marsh path. "
            "She turned the key, and it dissolved into dawn light, leaving the birdcage open and the compass alive again in her pocket.\n"
        )

    if "You are Code Reviewer mode" in prompt:
        return (
            "REVIEW_DECISION:\n"
            "done\n\n"
            "REVIEW_FEEDBACK:\n"
            "No actionable findings.\n"
        )

    if "You are a high-quality conversational assistant." in prompt:
        prompt_lower = prompt.lower()
        if "five-part story" in prompt_lower and "make it stranger" in prompt_lower:
            return (
                "Part I: The Glass Key\n"
                "A locksmith finds a glass key humming inside a loaf of black bread; when she turns it in moonlight, it opens a drawer in the sky.\n\n"
                "Part II: The Drawer in the Sky\n"
                "Inside the drawer lies a folded map made of moth wings, and every time she unfolds it, a new street appears beneath the city.\n\n"
                "Part III: The Street That Wasn't There\n"
                "At the end of the impossible street waits a brass orchard whose fruit whisper tomorrow's names before dropping into the dark.\n\n"
                "Part IV: The Brass Orchard\n"
                "One fallen fruit cracks open into a tiny velvet theater where her own shadow performs a warning in a voice older than hers.\n\n"
                "Part V: The Velvet Theater\n"
                "When the curtain burns away, the warning hardens into a seed of cold blue fire, and by dawn that seed has become the next key in her palm.\n"
            )
        if "five-part story" in prompt_lower:
            return (
                "Part 1: Mara found a bone-white compass inside an empty birdcage at the edge of the salt marsh.\n\n"
                "Part 2: When she opened the compass, its needle softened into a silver fish that swam through the air toward the cliffs.\n\n"
                "Part 3: Under the cliffs the silver fish shed its scales, and each scale became a glowing window set into the rock.\n\n"
                "Part 4: Behind the brightest window waited a clock made of rainwater, ticking backward toward a locked name.\n\n"
                "Part 5: At midnight the rainwater clock froze into a blue key, and Mara knew it belonged to the door waiting in the next storm.\n"
            )
        if "explain why tides happen" in prompt_lower:
            return (
                "Tides happen mostly because the Moon's gravity pulls unevenly on Earth's oceans, drawing water into bulges on the near and far sides of the planet. "
                "As Earth rotates, coastlines move through those bulges, so sea level rises and falls in a steady rhythm. "
                "The Sun also affects tides, making them stronger or weaker depending on how it lines up with the Moon.\n"
            )
        if "moonlit bookstore" in prompt_lower or "bookstore names" in prompt_lower:
            return (
                "Moonleaf Books\n"
                "Lantern Shelf\n"
                "The Silver Margins\n"
                "Nocturne & Paper\n"
                "Starlit Spine\n"
            )
        if "lighthouse" in prompt_lower and "poem" in prompt_lower:
            return (
                "The lighthouse keeps one late gold eye on the bay.\n"
                "Summer thins to salt and copper at its feet.\n"
                "Gulls fold the daylight into pale torn ribbons.\n"
                "The rocks remember heat, then slowly let it go.\n"
                "Out past the jetty, evening turns the water blue-black.\n"
                "One lamp stays lit for whoever is still coming home.\n"
            )
        if "lower-risk reversible step" in prompt_lower:
            return (
                "Start with the lower-risk reversible step first, because it buys information without locking you into the higher-cost path. "
                "If the first signals are good, you can widen safely; if not, you can stop with little damage.\n"
            )
        if "moon vanished overnight" in prompt_lower:
            return (
                "Without the Moon, ocean tides would become much weaker and many coastlines would quickly behave differently. "
                "Nights would be darker, and over longer timescales Earth's axial stability would get worse, making climate swings more erratic. "
                "You would not see an instant atmospheric collapse, but you would lose a major stabilizing force in the Earth-Moon system.\n"
            )
        return (
            "Here is the direct answer: keep the reply natural, concise, and anchored to the user's actual request rather than to internal runtime structure.\n"
        )

    if (
        "hello.sh" in prompt
        and "previously approved command:" in prompt
        and "Current mode: VERIFY" not in prompt
        and "Top files (max depth 2):\nhello.sh" not in prompt
    ):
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
            "- create the requested shell script after command approval\n"
            "Subgoals:\n"
            "- add a POSIX shell entrypoint\n"
            "- print the requested text\n"
            "Constraints:\n"
            "- touch only the requested file\n"
            "Unknowns:\n"
            "- none\n"
            "Next Action:\n"
            "- verify the script with the approved command\n"
            "Completion Criteria:\n"
            "- script output is verified in this run\n\n"
            "CHECKPOINT:\n"
            "- patch ready for application\n\n"
            "DECISION_REQUEST:\n"
            "NONE\n\n"
            "FINAL:\n"
            "NONE\n"
        )

    if (
        "hello.sh" in prompt
        and (
            "approval_required" in prompt
            or "Command approval required before execution." in prompt
            or "awaiting command approval" in prompt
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
