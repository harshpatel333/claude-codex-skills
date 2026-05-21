---
description: Have codex adversarially review a spec, code change, or piece of reasoning.
argument-hint: "[quick|deep] [artifact path or descriptor]"
---

Invoke the `codex-review` skill with the user's arguments.

Follow the skill's protocol exactly — **raw-first surfacing is load-bearing**:

- Surface codex's raw reply before any Claude-side organization (triage, synthesis).
- Run the verification matrix for every codex claim before triage proceeds.
- Use the captured session ID for resume; never `--last`, never `--ephemeral`.
- Never edit the spec/code on codex's verdict alone — surface, then let the user decide.

If the artifact is ambiguous (e.g., multiple active spar logs exist), ask the user to name it rather than inferring.
