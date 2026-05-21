---
name: codex-review
description: Use when you want pushback or a second opinion on your own specs, code, or reasoning. Triggers — "have codex review/critique/push back on this", "spar with codex", "what does codex think", "second opinion on this", "/codex-review", "contend with codex", "stress-test this with codex".
---

# codex-review

Orchestrate the `codex` CLI as an adversarial reviewer of your own work. Codex critiques; Claude triages (steelman → concede → contest); the user sees codex's raw words *before* Claude has organized them. The whole value depends on raw-first surfacing — otherwise codex's critique is laundered through the original author's defense.

The codex CLI runs an OpenAI-backed agent non-interactively via `codex exec`, with session resume so the dialogue retains context. Verify with `which codex` (typical: `/opt/homebrew/bin/codex`).

## When to use

- You've written a spec, design, or significant code change and want it stress-tested.
- You're committed to a position on a contested point and want adversarial pressure.
- The user explicitly asks for codex's read or pushback.
- You catch yourself sliding past a hard trade-off without examining it.

## When NOT to use

- Trivial changes (typo, one-liner). No substance to challenge.
- You haven't formed a position yet — brainstorm first, spar after.
- The user said "stop with codex" or similar.
- The artifact contains credentials, keyboxes, signing keys, or `.env` content. Codex sees what you send it.

## Modes

| Mode | Behavior | Triggered by |
|---|---|---|
| **`quick`** | 1 round; inline raw codex critique surfaced first. No triage, no response. | "quick", "first take", `/codex-review quick` |
| **default** | 1 round; surface raw codex critique first, then verification log, then Claude's triage (steelman → concede → contest, no rebuttal). User steers next round. | default; no qualifier |
| **`deep`** | 2 auto-rounds (codex critique → Claude full response → codex reply); surface raw replies inline first, then synthesis. User steers any further rounds. | "deep", `/codex-review deep` |

The default deliberately stops short of rebuttal. `deep` is opt-in for when the user wants codex to test Claude's rebuttal before they see a synthesis — not for "clearing cosmetic objections."

## Steps

### 1. Identify the artifact

Ask the user if ambiguous. Four packagings:

| Artifact | What you send |
|---|---|
| **Spec** (incl. ADRs, runbooks, design docs) | Read the file, include full contents, plus 1–3 sentences on which choices you most want challenged. |
| **Code** | `git diff` (uncommitted), `git diff <base>...HEAD`, `git show <sha>`, or named file contents. Add a brief note on what changed and why. |
| **Reasoning** | Self-contained summary of your position: claim, premises, trade-offs you weighed, what you ruled out. Codex must engage without the rest of the conversation. |
| **Mixed** (PR with code + spec, design + migration plan, etc.) | Include both bodies, and tell codex explicitly which axes to review separately ("review code correctness, spec coherence, and rollout risk as three distinct passes"). |

### 2. Set up the log directory

```sh
set -euo pipefail
command -v codex >/dev/null || { echo "codex not on PATH"; exit 1; }
command -v jq >/dev/null    || { echo "jq required for session-ID extraction"; exit 1; }

STAMP=$(date +%Y%m%d-%H%M%S)
SLUG=<short-artifact-slug>      # e.g., "phase1-spec" or "patch-boot-script"
mkdir -p ".claude/codex-review"
LOG=$(mktemp -d ".claude/codex-review/${STAMP}-${SLUG}.XXXXXX")
```

`mktemp -d` (not raw `mkdir`) so two spars launched in the same second don't collide. `.claude/codex-review/` lives at the working repo's root; mention `.gitignore` once per repo if the user doesn't want transcripts in git.

### 3. Capture CLI provenance (first run per spar)

```sh
codex --version              > "$LOG/codex-version.txt"
codex exec --help            > "$LOG/codex-exec-help.txt"
codex exec resume --help     > "$LOG/codex-resume-help.txt"
```

These freeze what codex CLI looked like at the time of the spar. The flag-syntax assumptions in steps 4 and 8 (e.g., "resume doesn't take `-C`/`-s`", "JSONL emits `thread.started`") are load-bearing; the help captures are how you (or future Claude) detect when those assumptions break.

### 4. Build the round-1 prompt

Write to `$LOG/prompt-round1.md` with this structure (lead with the preamble verbatim):

```
You are reviewing my work as an adversarial peer. I want pushback, not agreement.

Your job:
- Surface real problems: hidden assumptions, missing cases, weaker claims, unexamined trade-offs.
- Propose concrete alternatives where you disagree, not just objections.
- Skip cosmetic critique (tone, phrasing, naming bikesheds). Go for substance.
- If you genuinely don't see anything wrong, say so — don't manufacture issues.
- Be specific. "This is risky" is useless; "this races on X when Y happens" is useful.
- Cite line numbers / section headings when pointing at something.

Evidence discipline:
- List the files and sections you actually read while preparing this critique.
- Do not claim behavior from files or code paths you did not actually inspect — mark inferences as inference.
- If your point depends on running tests, typechecking, static analysis, or other runtime behavior, propose the EXACT command. Claude will execute it before synthesis or mark the claim unverified.

Artifact type: [spec | code | reasoning | mixed]
What I most want challenged: [1–3 sentences]

---
[ARTIFACT BODY]
```

### 5. Run round 1 and capture session ID defensively

The codex invocation and the jq extraction must NOT exit-on-failure under `set -euo pipefail`, or step 12's recovery becomes unreachable. Use explicit `set +e` / `set -e` capture blocks and check return codes inline:

```sh
# Codex invocation — wrap so failure routes to step 12 rather than aborting the shell.
set +e
codex exec --json -C "$PWD" -s read-only \
  --output-last-message "$LOG/reply-round1.md" \
  - < "$LOG/prompt-round1.md" \
  2> "$LOG/round1-stderr.txt" \
  | tee "$LOG/round1-events.jsonl" >/dev/null
round_rc=$?
set -e

if [ "$round_rc" -ne 0 ] || [ ! -s "$LOG/reply-round1.md" ]; then
  echo "round 1 failed (rc=$round_rc) or empty reply — apply step 12 recovery"
  # Caller branches into step 12; do NOT proceed to extraction or verification.
  exit 1
fi

# Capture session/thread ID. Stdout JSONL emits a `thread.started` event with a `thread_id` field.
# Use jq's slurp + nullable selector so an empty/missing event yields empty rather than aborting.
# (The on-disk session file under ~/.codex/sessions/ uses a DIFFERENT schema with `session_meta.payload.id` —
#  do NOT use that selector against the stdout stream.)
set +e
SESSION_ID=$(jq -ser 'map(select(.type == "thread.started") | .thread_id)[0] // empty' \
             "$LOG/round1-events.jsonl")
extract_rc=$?
set -e

if [ "$extract_rc" -ne 0 ] || [ -z "${SESSION_ID:-}" ]; then
  echo "session ID extraction failed (rc=$extract_rc); inspect round1-events.jsonl. The codex JSONL schema may have changed — re-verify with: printf 'Say ok only.\n' | codex exec --json -s read-only -C \"\$PWD\" -"
  exit 1
fi
printf '%s\n' "$SESSION_ID" > "$LOG/session-id.txt"
```

- `-s read-only` — codex reviews, never edits. Mandatory.
- `-C "$PWD"` — codex can read files referenced in the artifact.
- `--json | tee` — captures the JSONL stream so you can extract `thread_id`.
- Stdin form (`- < file`) — handles long prompts safely.
- Do NOT pass `--ephemeral` (kills resume).
- Do NOT pass `-m <model>` unless the user requested it.

### 6. Verification phase (evidence discipline)

Read `reply-round1.md` and write a complete claim inventory to `$LOG/verification-round1.md` as a table. Every distinct codex criticism — regardless of formatting (numbered, bulleted, paragraph, parenthetical) — gets one row. Every row needs a non-empty `Status` before triage/synthesis proceeds. The matrix is harder to game than the v3 version because there's no `Runtime-dependent: no` escape hatch — every claim type has its own evidence requirement.

```md
| # | Codex point (one-line summary) | Claim type | Evidence required | Action | Status | Output file |
|---|---|---|---|---|---|---|
| 1 | <summary> | runtime  | command      | executed: `npm test -- foo.spec.ts`     | confirmed   | round1-cmd1.txt |
| 2 | <summary> | textual  | artifact §3.2 | inspected                               | refuted     | — |
| 3 | <summary> | runtime  | command      | Claude-selected: `tsc --noEmit`          | confirmed   | round1-cmd3.txt |
| 4 | <summary> | runtime  | command      | declined: hits prod                      | unverified-because-prod | — |
| 5 | <summary> | judgment | none         | weighed                                 | contested   | — |
| 6 | <summary> | CLI      | command      | executed: `codex exec --help`           | confirmed   | round1-cmd6.txt |
| 7 | <summary> | external | doc lookup   | declined: out-of-scope                  | unverified-because-out-of-scope | — |
```

Column definitions:

- **Claim type:**
  - `runtime` — depends on test/typecheck/static analysis/generated artifact/runtime behavior
  - `textual` — claim about what the artifact (spec/code) says or does; verify by reading the artifact section
  - `CLI` — claim about external tool behavior (codex CLI flags, command output)
  - `external` — depends on third-party docs, web content, system state outside the repo
  - `judgment` — design opinion, value claim, no executable check
- **Evidence required:** `command` / `artifact section` / `doc lookup` / `none`
- **Action:** `executed: <cmd>` / `Claude-selected: <cmd>` / `inspected` / `weighed` / `declined: <reason>` / `unverified-no-command`
- **Status:** `confirmed` / `refuted` / `contested` / `unverified-because-X` (NEVER blank, NEVER `n/a` — every row gets a status)

Rules:

- **No synthesis or triage proceeds until every row has a non-empty Status.**
- **Verification commands themselves must not abort the spar.** A failing test is often the evidence (status: `refuted`), so wrap each command:

  ```sh
  set +e
  npm test -- foo.spec.ts > "$LOG/round1-cmd1.txt" 2>&1
  cmd_rc=$?
  set -e
  printf '\n[exit code: %s]\n' "$cmd_rc" >> "$LOG/round1-cmd1.txt"
  # Then classify the row's Status based on cmd_rc and captured output.
  ```

- **Decline allowed** when the check is unsafe, expensive (>10 min), hits production, costs money, or is out-of-scope. Status becomes `unverified-because-X`; synthesis must surface that.
- **Output files**: each executed command's stdout+stderr captured verbatim to `$LOG/round1-cmd<N>.txt` (don't paraphrase).

If codex made no criticisms at all, write `verification-round1.md` with a single line `(no claims this round)`.

### 7. Quick-mode branch

If quick mode: skip steps 8–9. Go to **step 10a**.

### 8. Triage (default) or full response (deep)

Structure your write-up:

1. **Steelman** — restate codex's strongest objection in 1–2 sentences in your own words, in the form most favorable to codex's position. This is mandatory; it forces understanding before defense.
2. **Concessions** — points where codex is right. State plainly. No hedging.
3. **Contested** — points where you genuinely disagree. State the disagreement clearly, with your reason. Reference verification status.
4. **(Deep mode only)** **Response** — for each contested point, write the substantive counter-argument: concrete reason, counter-example, or constraint codex missed.

In **default mode**: write through (3) only — `$LOG/triage-round1.md`. Skip (4). Do **not** produce `synthesis.md`. Go to **step 10b**.

In **deep mode**: write through (4) — `$LOG/response-round2.md`. Continue to step 9.

### 9. Round 2 (deep mode only)

Same `set +e`/`set -e` capture pattern as step 5 — resume failures must route to step 12, not exit the shell.

```sh
SESSION_ID=$(cat "$LOG/session-id.txt")

set +e
codex exec resume "$SESSION_ID" \
  --output-last-message "$LOG/reply-round2.md" \
  - < "$LOG/response-round2.md" \
  2> "$LOG/round2-stderr.txt"
round_rc=$?
set -e

if [ "$round_rc" -ne 0 ] || [ ! -s "$LOG/reply-round2.md" ]; then
  echo "round 2 failed (rc=$round_rc) or empty reply — apply step 12 recovery"
  exit 1
fi
```

Notes on the resume command:
- `codex exec resume` does NOT accept `-C` or `-s` — they're inherited from the original session. Don't pass them.
- Resume by **explicit session ID**, not `--last`. `--last` attaches to whatever the most recent codex session in this shell is.
- Run a verification phase for round 2's claims (write `verification-round2.md` with the same matrix shape as step 6).
- Then synthesize: write `$LOG/synthesis.md`:

```
Codex spar — synthesis after [N] rounds

Agreed (codex was right):
  - <point>: <what we'll change>

Still contested:
  - <point>: codex says X; I say Y; impasse on Z.

I changed my mind on:
  - <point>: <new position>

Codex changed its mind on:
  - <point>: <new position>

Verification results:
  - <claim>: verified by `<command>` → <outcome>
  - <claim>: refuted by `<command>` → <outcome>
  - <claim>: unverified because <reason>

Verdict: <one-line read on whether to incorporate, push further, or drop>
```

### 10. Surface to user — mode-specific

Raw codex output reaches the user before Claude's organizing layer in every mode. Inline (paste) the raw content; don't just point at file paths.

#### 10a. Quick mode

Show the user, in this order:

1. **Inline `reply-round1.md`** — paste the full content as the primary content. Do not summarize.
2. **Inline `verification-round1.md`** — show the verification matrix.
3. One-line lead: "Codex's first take. Tell me what to push back on, or accept points to update [artifact]."

End spar at step 13 unless the user pushes for more rounds (step 11).

#### 10b. Default mode

Show the user, in this order:

1. **Inline `reply-round1.md`** — paste the full content first. The user reads codex's raw words before any Claude organization.
2. **Inline `verification-round1.md`** — the matrix, with `Claude-selected` and `declined` rows visible.
3. **Inline `triage-round1.md`** — Claude's steelman + concessions + contested points. NO `synthesis.md` in default mode.
4. Ask: **"Drop, push on contested points, accept and update [artifact], or reframe?"**

#### 10c. Deep mode

Show the user, in this order:

1. **Inline `reply-round1.md`** — codex's first critique, raw, full content.
2. **Inline `reply-round2.md`** — codex's response after Claude's round-2 reply, raw, full content. The user reads both raw rounds before reading any synthesis.
3. **Inline `verification-round1.md` + `verification-round2.md`** — both matrices.
4. **Inline `synthesis.md`** — Claude's structured read.
5. Ask: **"Drop, push on contested points, accept and update [artifact], or reframe?"**

### 11. (User-steered) Subsequent rounds

Per the user's direction, write the next prompt to `$LOG/prompt-round-N.md` and run with the same capture pattern:

```sh
SESSION_ID=$(cat "$LOG/session-id.txt")

set +e
codex exec resume "$SESSION_ID" \
  --output-last-message "$LOG/reply-round-N.md" \
  - < "$LOG/prompt-round-N.md" \
  2> "$LOG/round-N-stderr.txt"
round_rc=$?
set -e

if [ "$round_rc" -ne 0 ] || [ ! -s "$LOG/reply-round-N.md" ]; then
  echo "round N failed (rc=$round_rc) or empty reply — apply step 12 recovery"
  exit 1
fi
```

Re-run the verification phase (step 6 with N substituted), re-synthesize (step 9 format), re-surface (step 10c format with all rounds inlined). Loop until the user says drop or accept.

After 4 rounds with no convergence, surface explicitly: "We've gone N rounds with no convergence. Push further, drop, or freeze positions and let the user decide?"

### 12. Recovery from interruption

Treat any round whose `reply-roundN.md` is missing, empty, or truncated as **a tainted session**. Codex CLI does not document persistence semantics for partial turns, so resume on a tainted session may carry the failed prompt and partial answer in subsequent context.

#### Round 1 interrupted

No user choice. Start a fresh session: new spar, new log dir (mktemp again), new session ID. Don't resume the tainted session ever. Archive the failed log dir to `<LOG>-failed-round1` for forensics. Log status `interrupted-round1-restarted` in the new spar's `verdict.md`.

#### Round N>1 interrupted

Surface to the user immediately: "Round N produced empty/partial output. We have two recovery paths — fresh-session reconstruction (safer, costs one round to rebuild context) or tainted-session resume (faster, risks codex carrying the failed prompt forward). Which?"

**Path A: fresh-session reconstruction (safer).** Start a new spar (new log dir, new session ID). The reconstruction prompt for the new round 1 must include, in this order, **before any Claude organization**:

1. The original artifact body (verbatim from the prior spar's prompt-round1.md).
2. Each prior round's full raw codex reply (`reply-round1.md`, ..., `reply-round-(N-1).md`) — **inlined verbatim**, not summarized.
3. Each prior round's full verification matrix (`verification-round1.md`, ..., `verification-round-(N-1).md`) — inlined verbatim.
4. (Optional, clearly labeled as "Claude's organizing summary") A 1–2-paragraph summary of where the prior rounds left off — only if useful, and only AFTER the raw content above.

The summary in (4) is allowed but optional; it must come after the raw material. Reconstruction without (1)-(3) is forbidden — paraphrasing prior raw codex output through Claude defeats the raw-first discipline that the rest of this skill enforces. Log status `interrupted-and-reconstructed` in the new spar's `verdict.md`, with a pointer to the failed-spar log dir.

**Path B: tainted-session resume (faster, riskier).** Re-run round N's prompt against the same `SESSION_ID`. In the next surface step (10b/10c), explicitly note in the user-facing output: "Round N was retried after interruption; codex's session may carry partial context from the failed turn. Treat the round-N reply as potentially context-leaked." Log status `interrupted-tainted-resume` in `verdict.md`.

Never auto-retry without the user choosing path A or path B.

### 13. End the spar

Write `$LOG/verdict.md`: artifact, mode, round count, contested-vs-resolved summary, user's decision (`drop` / `pushed-further` / `accepted-and-updated` / `interrupted-and-restarted` / `interrupted-tainted-resume`). If accepted, update the spec/code yourself — the skill never auto-edits.

## /codex-review args

- (no args) → infer artifact from recent significant work; ask if ambiguous; default mode. If multiple active spar logs exist under `.claude/codex-review/`, do NOT infer — ask for an explicit artifact or log path.
- `quick` → quick mode, infer artifact (with the same multi-active-log rule).
- `quick <path-or-descriptor>` → quick mode, explicit artifact.
- `deep` → deep mode, infer artifact (with the same multi-active-log rule).
- `deep <path-or-descriptor>` → deep mode, explicit artifact.
- `<path-or-descriptor>` → default mode, explicit artifact.

## Common mistakes

| Mistake | Fix |
|---|---|
| Skipping the adversarial preamble or evidence-discipline lines | Codex gives bland feedback or unfounded runtime claims. Use step 4's preamble verbatim. |
| Forgetting `-s read-only` | Codex may modify files. Always pass `-s read-only` on round 1. |
| Passing `-s` or `-C` to `codex exec resume` | The resume command rejects those flags. Sandbox/cwd are inherited. |
| Using `resume --last` instead of explicit session ID | Wrong-session attachment. Always capture `thread_id` from round-1 JSONL. |
| Using `--ephemeral` | Resume can't find the session. Never use it for sparring. |
| Skipping the verification matrix | Cherry-picking by omission. Every codex point goes in the matrix; every runtime-dependent point gets a status before synthesis. |
| Producing `synthesis.md` in default mode | Default mode stops at triage; only deep and user-steered rounds synthesize. |
| Surfacing only paths or filenames | The user must read codex's raw words. Inline the full reply contents in the surface step. |
| Surfacing synthesis or triage before raw reply | Violates raw-first. Order is always: raw → verification → Claude's organization. |
| Auto-conceding everything codex says | Defeats the purpose. Push back where you genuinely disagree. |
| Auto-rejecting everything codex says | Also defeats it. Concede plainly when codex is right. |
| Sending the whole conversation as context | Leaks unrelated framing. Reasoning artifacts: self-contained summary only. |
| Auto-retrying interrupted rounds via resume | Tainted-session risk. Use step 12's options with user confirmation. |
| Inferring artifact when multiple spar logs are active | Wrong-spar attachment. Require explicit artifact or log path. |
| Editing the spec/code on codex's verdict alone | Codex is a reviewer, not authoritative. Surface, get user buy-in, then edit. |

## Red flags — STOP and recheck

- About to start round 2 in default mode without surfacing → stop. Default mode surfaces after triage; only `deep` auto-runs round 2.
- Codex's reply contains a runtime-dependent claim and you didn't run verification → stop. Run the check, label `Claude-selected` or `declined`, fill the matrix.
- About to use `resume --last` "for convenience" → no. Use the captured session ID.
- About to use `-s workspace-write` "just this once" → no. Read-only, always. If codex needs a runtime check, codex requests, Claude executes.
- Artifact contains a credential, keybox, signing key, or `.env` content → abort.
- About to surface only `synthesis.md` or just file paths → no. Inline raw reply, raw first.
- `SESSION_ID` came back empty → STOP. The codex JSONL schema may have changed. Inspect `round1-events.jsonl`'s first line, fix the jq selector in step 5, and update the SKILL.md.
- About to retry an interrupted round via resume without user choice → no. Step 12's options, user confirms.

## Cost note

Each round is one codex API call against the user's OpenAI account. Quick = 1, default = 1, deep = 2; user-steered rounds add 1 each. If a spar is going long (>5 rounds), surface and ask whether to continue.
