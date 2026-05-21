---
name: codex-parallel
description: Use at the start of a planning or debugging task when you want codex to work on the same problem independently and concurrently, so you can compare two unbiased takes. Reduces echo-chamber risk on non-obvious design or root-cause questions. Triggers — "race codex on this", "have codex plan in parallel", "concurrent plan with codex", "compare plans with codex", "/codex-parallel", "double up with codex", "let codex investigate too", "have codex independently debug this".
---

# codex-parallel

Run codex on the same task you're about to tackle, concurrently and independently, then compare results. The whole value is in the divergence — places where codex saw something you missed (or vice versa) tell you the design space is wider than either of you explored alone.

Two modes: **plan** (concurrent plan generation; you invoke `superpowers:writing-plans`) and **debug** (concurrent investigation; you invoke `superpowers:systematic-debugging`).

## When to use

- Starting a planning task with non-obvious design space (multiple plausible architectures, contested trade-offs).
- Starting a debug session where the root cause isn't yet clear.
- The user explicitly asks: "race codex", "have codex plan in parallel", "let codex investigate too".
- You suspect your first instinct is biased by recent context — get an independent baseline.

## When NOT to use

- Mechanical tasks (rename, known migration, cosmetic refactor). No design space.
- UX / aesthetic decisions that depend on user taste — codex doesn't see that.
- The artifact would expose credentials, keyboxes, or proprietary content.
- The user already has a clear preferred approach and just wants execution. Use that approach; don't waste a codex call.

## The core discipline: independence

The skill's value collapses if the two outputs influence each other before they're complete. Two rules:

1. **Do not tell codex about your thinking** in the brief. Brief states the *problem*, not your approach.
2. **Do not read codex's output until your own draft is complete.** Reading mid-draft biases you. Finish yours, then read theirs.

Violate either and you get one biased take dressed up as two — worse than no comparison.

## Modes

| Mode | What you (Claude) do | What codex does |
|---|---|---|
| **plan** | Invoke `superpowers:writing-plans` skill on the brief | Investigates the codebase, then writes a plan in markdown |
| **debug** | Invoke `superpowers:systematic-debugging` skill on the brief | Investigates, then writes ranked hypotheses with evidence |

## Steps

1. **Write the brief.** Self-contained, problem-only — no hints about your approach. Save to `$LOG/brief.md` where:
   ```sh
   STAMP=$(date +%Y%m%d-%H%M%S); SLUG=<short-task-slug>
   LOG=".claude/codex-parallel/$STAMP-<mode>-$SLUG"
   mkdir -p "$LOG"
   ```
   The brief includes:
   - The problem in full sentences
   - Relevant file paths and entry points
   - Constraints already stated by the user (e.g., "must not change schema")
   - For `debug`: observed symptom, reproduction steps, what you've already ruled out
   - For `plan`: success criteria

2. **Build codex's prompt.** Write `$LOG/codex-prompt.md` containing the mode preamble (verbatim, see below) followed by the brief.

3. **Dispatch codex in the background** with `run_in_background: true`:
   ```sh
   codex exec -C "$PWD" -s read-only \
     --output-last-message "$LOG/codex-output.md" \
     - < "$LOG/codex-prompt.md"
   ```
   - `-s read-only` — codex investigates, doesn't edit. Mandatory.
   - `run_in_background: true` is essential; without it, the Bash call blocks and you can't work concurrently.
   - Note the shell ID returned for later status checks.

4. **Do your own work concurrently.** While codex runs, invoke the matching skill on the same brief:
   - `plan` mode → `superpowers:writing-plans`
   - `debug` mode → `superpowers:systematic-debugging`

   Save your output to `$LOG/claude-output.md`. Do **not** peek at `$LOG/codex-output.md` during this step.

5. **Wait for codex.** When your draft is complete, check the background job. If still running, you'll be notified on completion — don't poll. If done, read `$LOG/codex-output.md`.

6. **Compare.** Write `$LOG/comparison.md`:
   ```
   codex-parallel comparison — <mode> — <slug>

   Where we agreed:
     - <claim or step>: both saw it. (High confidence — independent convergence.)

   Where we diverged:
     - Claude's approach: <summary>; rationale: …
     - Codex's approach: <summary>; rationale: …
     - The trade-off between them: …

   What codex saw that I missed:
     - <point with file:line if applicable>

   What I saw that codex missed:
     - <point>

   Recommendation: <one-line read on which to take, hybrid, or push further>
   ```

7. **Surface to user.** Show `comparison.md` plus pointers to the two raw outputs. Ask: **"Take mine, take codex's, merge, or push on a specific divergence?"**

8. **Resolve.** Per user's choice:
   - **Take mine** / **take codex's** → proceed with that artifact. Log decision.
   - **Merge** → invoke writing-plans (or systematic-debugging) again with both outputs as context to produce a hand-merged artifact. Don't try to mechanically interleave.
   - **Push on divergence** → invoke `codex-review` skill, treating the contested point as the artifact to spar over. The two skills compose — parallel surfaces divergences, review sparring resolves them.

9. **Log the decision.** Write `$LOG/decision.md`: which path was taken, what was carried over from each output, what was dropped, why.

## Codex prompts (verbatim)

### Plan mode preamble

```
You are working independently on a planning task that another planner (a separate agent) is also working on. We will compare plans afterward. Do not try to coordinate; produce your best plan as if you were the only one assigned.

Your output:
- A numbered list of concrete steps. Each step states what to change, in which files, and why.
- Identify uncertainties as explicit "Open questions" with the trade-offs you saw.
- Call out anything that surprised you in the codebase — the other planner may have missed it.
- Don't hedge. Take a clear position where you have one.
- Plan only — do not write code, do not edit files.

Working directory: the repo root. Read-only sandbox; you may read freely.

The task brief follows.

---
[BRIEF]
```

### Debug mode preamble

```
You are debugging a problem that another investigator (a separate agent) is also looking at, independently. We will compare findings afterward. Do not try to coordinate; produce your best diagnosis as if you were the only one assigned.

Your output:
- Top 3 hypotheses, ranked by likelihood. For each: mechanism, evidence supporting it, evidence against, and the cheapest experiment to confirm or refute.
- A "what would surprise me" section listing behaviors worth verifying experimentally before committing.
- Cite file paths and line numbers as you go.
- If you find the root cause with high confidence, state it directly.
- Diagnose only — do not fix, do not edit files.

Working directory: the repo root. Read-only sandbox; you may read freely.

The bug brief follows.

---
[BRIEF]
```

## /codex-parallel args

- `plan` → plan mode; infer task from conversation; ask if ambiguous.
- `plan <brief>` → plan mode, explicit brief (path or inline).
- `debug` → debug mode; infer task; ask if ambiguous.
- `debug <brief>` → debug mode, explicit brief.
- (no args) → ask which mode.

## Common mistakes

| Mistake | Fix |
|---|---|
| Including your thinking in the brief | Defeats independence. Brief states the problem, nothing about your approach. |
| Reading `codex-output.md` mid-draft | Biases your work. Finish your draft first. |
| Treating codex's output as authoritative on divergence | Both are drafts. Compare with open mind; don't auto-defer. |
| Treating your output as authoritative on divergence | Opposite trap; same problem. |
| Skipping the comparison file | The value is in surfacing divergences explicitly. Always write `comparison.md`. |
| Skipping the user-surface step | User loses agency. Always surface; let them pick the path. |
| Forgetting `run_in_background: true` | Bash blocks, you can't work in parallel. Always background. |
| Forgetting `-s read-only` | Codex may edit files. Always read-only. |
| Polling the background job | You'll be notified on completion. Continue your draft instead. |
| Running on mechanical tasks | Wastes a codex call. Use only when there's design space or unclear root cause. |

## Red flags — STOP and recheck

- About to peek at codex's output before your draft is done → don't. Independence first.
- About to mention your approach in the brief ("I'm thinking we should…") → strip it. Problem only.
- Both outputs agree on everything → surface that as a finding, not a non-event. Independent convergence is real evidence.
- Both outputs disagree on everything → the design space is wider than either explored. Surface to user; consider a third pass with sharpened constraints.

## Composition with codex-review

Parallel surfaces divergence; review resolves divergence. When a divergence on `comparison.md` is non-trivial and the user says "push on it," invoke `codex-review` with that contested point packaged as the artifact. The review skill will spar codex on that point in particular, with full session-resume context.
