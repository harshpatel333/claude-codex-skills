---
description: Race codex on a planning or debugging task; compare independent takes.
argument-hint: "[plan|debug] [optional brief]"
---

Invoke the `codex-parallel` skill with the user's arguments (`plan`, `debug`, or an inline brief).

Follow the skill's protocol exactly — **independence is load-bearing**:

- Do not include your own thinking in the codex brief.
- Do not read codex's output until your own draft is complete.
- Always surface the comparison to the user; let them pick which path to take.

If arguments are ambiguous, ask the user whether they want `plan` or `debug` mode before dispatching codex.
