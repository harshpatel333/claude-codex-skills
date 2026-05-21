# claude-codex-skills

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)
[![Claude Code Plugin](https://img.shields.io/badge/Claude%20Code-plugin-blue)](https://docs.claude.com/en/docs/claude-code)

> Two Claude Code skills that orchestrate the OpenAI `codex` CLI: race it on plans and debugging, or spar with it adversarially on your specs and code.

---

## What this is

A single Claude Code plugin containing two skills:

- **`codex-parallel`** — when you're starting a planning or debugging task with non-obvious design space, dispatch `codex` to work on it independently and concurrently. Compare the two takes afterward. The whole value is the divergence: places where codex saw something you missed (or vice versa) tell you the design space is wider than either of you explored alone.
- **`codex-review`** — when you've written a spec, design, or significant code change and want it stress-tested, have `codex` review it as an adversarial peer. Codex's raw critique is surfaced *before* Claude organizes it, so you read the pushback unfiltered. Includes an evidence-discipline matrix for runtime-dependent claims and session-resumed multi-round sparring.

The skills compose: `codex-parallel` surfaces divergences; `codex-review` resolves them. When a `codex-parallel` comparison ends with a non-trivial contested point, you can hand that point to `codex-review` for sparring.

---

## Requirements

| Dependency | Why | Install |
|---|---|---|
| [Claude Code](https://docs.claude.com/en/docs/claude-code) | Host environment for the skills. | Per Anthropic docs. |
| [`codex` CLI](https://github.com/openai/codex) | The skills shell out to this. Tested with recent versions. | `brew install codex` or per OpenAI docs. |
| [`jq`](https://jqlang.github.io/jq/) | Used by `codex-review` to extract session IDs from codex's JSONL stream. | `brew install jq` / `apt install jq`. |
| OpenAI API key | `codex` calls OpenAI on your account. | Configure per `codex` docs. |

Verify before installing:

```bash
which codex && which jq
```

---

## Install

### Option A — Plugin (recommended)

In Claude Code, run:

```
/plugin marketplace add harshpatel333/claude-codex-skills
/plugin install claude-codex-skills@claude-codex-skills
```

That's it. The two skills and their slash commands become available immediately. Future updates: `/plugin update claude-codex-skills`.

### Option B — Manual

```bash
git clone https://github.com/harshpatel333/claude-codex-skills.git
cd claude-codex-skills

# Skills
mkdir -p ~/.claude/skills
cp -r skills/codex-parallel ~/.claude/skills/
cp -r skills/codex-review   ~/.claude/skills/

# Slash command shims (optional but recommended)
mkdir -p ~/.claude/commands
cp commands/codex-parallel.md ~/.claude/commands/
cp commands/codex-review.md   ~/.claude/commands/
```

Restart Claude Code (or start a new session) and the skills will be picked up.

---

## Usage

### `/codex-parallel`

```
/codex-parallel plan            # plan mode, infers task from context
/codex-parallel plan <brief>    # plan mode, explicit brief
/codex-parallel debug           # debug mode, infers task
/codex-parallel debug <brief>   # debug mode, explicit brief
```

Example interaction:

> **You:** I want to refactor the auth middleware. `/codex-parallel plan`
>
> **Claude:** Writing the brief, dispatching codex in the background. I'll start my own plan now without peeking at codex's output… [later] both plans done. Here's the comparison: we agreed on the migration path; we diverged on whether to keep the legacy adapter for one release. Codex caught a subtle race in `Session.refresh()` I missed. Want to take mine, take codex's, merge, or push on the legacy-adapter question?

### `/codex-review`

```
/codex-review                       # default mode, infers artifact
/codex-review quick                 # 1 round, no triage
/codex-review deep                  # 2 auto-rounds with synthesis
/codex-review <path-or-descriptor>  # explicit artifact
```

Example interaction:

> **You:** I just finished the spec at `docs/specs/2026-05-21-rollout.md`. `/codex-review deep`
>
> **Claude:** Round 1 codex critique (raw): [inlined]. Verification matrix: 3 runtime claims, 2 confirmed via `npm test`, 1 contested. Round 2 codex reply after my response (raw): [inlined]. Synthesis: we agreed on the rate-limit ceiling; still contested on the backfill ordering. Drop, push, accept and update, or reframe?

---

## How the two skills compose

- **`codex-parallel` surfaces divergence.** Two independent takes on the same task. The output is a `comparison.md` listing agreements and disagreements.
- **`codex-review` resolves divergence.** Targeted adversarial sparring on a specific position, with session-resumed multi-round dialogue.

When a `codex-parallel` divergence is non-trivial and the user says "push on it," invoke `codex-review` with the contested point packaged as the artifact. The two skills are designed to compose.

---

## Troubleshooting

**`codex: command not found`** — install the codex CLI. The skills do not auto-install it.

**`jq: command not found`** — install `jq`. Used for session ID extraction.

**`SESSION_ID came back empty` during `codex-review`** — codex's JSONL schema may have changed. Inspect `round1-events.jsonl` in the spar log directory under `.claude/codex-review/`. The current selector expects `thread.started` events with a `thread_id` field. If the schema has changed, file an issue with a sample event.

**`read-only sandbox failed`** — the skills pass `-s read-only` to `codex exec`; codex should never edit files. If you're seeing sandbox errors, ensure your codex version supports the `-s` flag (`codex exec --help`).

**Costs** — each codex round is one OpenAI API call against your account. `codex-review` quick = 1 call, default = 1 call, deep = 2 calls, plus any user-steered rounds. `codex-parallel` is 1 call per dispatch.

---

## License

MIT — see [LICENSE](./LICENSE).

The skills do not phone home. All logs (`.claude/codex-parallel/`, `.claude/codex-review/`) stay local.

---

## Credits

Built by [Harsh Patel](https://github.com/harshpatel333).

The skills compose with — but do not depend on — [`obra/superpowers`](https://github.com/obra/superpowers), particularly its `writing-plans` and `systematic-debugging` skills, which `codex-parallel` invokes for the Claude-side workflow.

Contributions welcome. See [CONTRIBUTING.md](./CONTRIBUTING.md).
