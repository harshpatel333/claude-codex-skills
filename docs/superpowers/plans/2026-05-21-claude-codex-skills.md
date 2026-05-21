# claude-codex-skills Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Package the existing `codex-parallel` and `codex-review` Claude Code skills as a single open-source, MIT-licensed GitHub repo (`harshpatel333/claude-codex-skills`) that installs via the Claude Code plugin marketplace or by manual copy.

**Architecture:** One repo, one plugin, two skills. Skills ship verbatim from `~/.claude/skills/codex-{parallel,review}/SKILL.md`. The repo doubles as a single-plugin marketplace via `.claude-plugin/marketplace.json` so users can `/plugin marketplace add` it directly. Slash command shims under `commands/` give explicit `/codex-parallel` and `/codex-review` triggers in addition to the description-based skill auto-loading.

**Tech Stack:** Markdown, JSON, GitHub Actions, `jq` (for CI validation). No runtime code.

**Working directory for this plan:** `/Users/harshpatel/code/open-source/claude-codex-skills/`. The repo is already initialized with `main` branch and one commit (the design spec).

**Source SKILL.md files (canonical):**
- `/Users/harshpatel/.claude/skills/codex-parallel/SKILL.md`
- `/Users/harshpatel/.claude/skills/codex-review/SKILL.md`

These are copied verbatim — no content edits during this packaging effort.

---

## Task 1: Foundation files (`.gitignore`, `LICENSE`, `CHANGELOG.md`)

**Files:**
- Create: `.gitignore`
- Create: `LICENSE`
- Create: `CHANGELOG.md`

- [ ] **Step 1: Write `.gitignore`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/.gitignore`:

```
# macOS
.DS_Store

# Editors
.vscode/
.idea/
*.swp
*.swo
*~

# Local Claude state
.claude/codex-parallel/
.claude/codex-review/

# Dependencies (none today, but reserve)
node_modules/
__pycache__/
*.pyc
```

- [ ] **Step 2: Write `LICENSE` (MIT)**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/LICENSE`:

```
MIT License

Copyright (c) 2026 Harsh Patel

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

- [ ] **Step 3: Write `CHANGELOG.md`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/CHANGELOG.md`:

```markdown
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] — 2026-05-21

### Added
- Initial release.
- `codex-parallel` skill — race the OpenAI codex CLI on the same planning or debugging task, then compare independent takes.
- `codex-review` skill — adversarial review of specs, code, or reasoning via the codex CLI with session resume and evidence discipline.
- `/codex-parallel` and `/codex-review` slash command shims.
- Plugin manifest and single-plugin marketplace listing for one-line install via `/plugin marketplace add`.
- CI workflow validating manifest JSON and skill/command frontmatter.
```

- [ ] **Step 4: Verify all three files parse / look right**

Run:
```bash
test -f /Users/harshpatel/code/open-source/claude-codex-skills/.gitignore && \
test -f /Users/harshpatel/code/open-source/claude-codex-skills/LICENSE && \
test -f /Users/harshpatel/code/open-source/claude-codex-skills/CHANGELOG.md && \
echo "OK"
```

Expected: `OK`.

- [ ] **Step 5: Commit**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git add .gitignore LICENSE CHANGELOG.md && \
git commit -m "chore: add MIT license, gitignore, and initial changelog"
```

---

## Task 2: Copy the two SKILL.md files into `skills/`

**Files:**
- Create: `skills/codex-parallel/SKILL.md` (copy from `~/.claude/skills/codex-parallel/SKILL.md`)
- Create: `skills/codex-review/SKILL.md` (copy from `~/.claude/skills/codex-review/SKILL.md`)

- [ ] **Step 1: Create skill directories and copy files verbatim**

```bash
mkdir -p /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-parallel && \
mkdir -p /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-review && \
cp /Users/harshpatel/.claude/skills/codex-parallel/SKILL.md \
   /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-parallel/SKILL.md && \
cp /Users/harshpatel/.claude/skills/codex-review/SKILL.md \
   /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-review/SKILL.md
```

- [ ] **Step 2: Verify files copied and frontmatter is intact**

```bash
head -5 /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-parallel/SKILL.md
head -5 /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-review/SKILL.md
```

Expected: each starts with `---`, then `name:` and `description:` lines, then closing `---`.

- [ ] **Step 3: Verify content is byte-for-byte identical to source**

```bash
diff /Users/harshpatel/.claude/skills/codex-parallel/SKILL.md \
     /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-parallel/SKILL.md && \
diff /Users/harshpatel/.claude/skills/codex-review/SKILL.md \
     /Users/harshpatel/code/open-source/claude-codex-skills/skills/codex-review/SKILL.md && \
echo "OK identical"
```

Expected: `OK identical` with no diff output.

- [ ] **Step 4: Commit**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git add skills/ && \
git commit -m "feat: add codex-parallel and codex-review skill files

Copied verbatim from ~/.claude/skills/codex-{parallel,review}/SKILL.md.
No content edits in this packaging commit — the SKILL.md files are
the canonical, in-use versions."
```

---

## Task 3: Plugin and marketplace manifests

**Files:**
- Create: `.claude-plugin/plugin.json`
- Create: `.claude-plugin/marketplace.json`

- [ ] **Step 1: Create the `.claude-plugin/` directory**

```bash
mkdir -p /Users/harshpatel/code/open-source/claude-codex-skills/.claude-plugin
```

- [ ] **Step 2: Write `plugin.json`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/.claude-plugin/plugin.json`:

```json
{
  "name": "claude-codex-skills",
  "description": "Orchestrate the OpenAI codex CLI from Claude Code: race it on plans/debugging, or spar with it adversarially on your specs and code.",
  "version": "0.1.0",
  "author": {
    "name": "Harsh Patel"
  },
  "homepage": "https://github.com/harshpatel333/claude-codex-skills",
  "repository": "https://github.com/harshpatel333/claude-codex-skills",
  "license": "MIT",
  "keywords": [
    "claude-code",
    "skills",
    "codex",
    "openai",
    "review",
    "planning",
    "debugging"
  ]
}
```

- [ ] **Step 3: Write `marketplace.json`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/.claude-plugin/marketplace.json`:

```json
{
  "name": "claude-codex-skills",
  "description": "Single-plugin marketplace exposing the claude-codex-skills plugin.",
  "owner": {
    "name": "Harsh Patel"
  },
  "plugins": [
    {
      "name": "claude-codex-skills",
      "description": "Orchestrate the OpenAI codex CLI from Claude Code: race it on plans/debugging, or spar with it adversarially on your specs and code.",
      "version": "0.1.0",
      "source": "./",
      "author": {
        "name": "Harsh Patel"
      }
    }
  ]
}
```

- [ ] **Step 4: Validate both JSON files parse**

```bash
jq . /Users/harshpatel/code/open-source/claude-codex-skills/.claude-plugin/plugin.json > /dev/null && \
jq . /Users/harshpatel/code/open-source/claude-codex-skills/.claude-plugin/marketplace.json > /dev/null && \
echo "OK both parse"
```

Expected: `OK both parse`.

- [ ] **Step 5: Validate the plugin name in both files matches**

```bash
PNAME=$(jq -r .name /Users/harshpatel/code/open-source/claude-codex-skills/.claude-plugin/plugin.json)
MNAME=$(jq -r '.plugins[0].name' /Users/harshpatel/code/open-source/claude-codex-skills/.claude-plugin/marketplace.json)
test "$PNAME" = "$MNAME" && echo "OK names match: $PNAME"
```

Expected: `OK names match: claude-codex-skills`.

- [ ] **Step 6: Commit**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git add .claude-plugin/ && \
git commit -m "feat: add plugin and marketplace manifests

Repo doubles as a single-plugin marketplace so users can install via:
  /plugin marketplace add harshpatel333/claude-codex-skills
  /plugin install claude-codex-skills@claude-codex-skills"
```

---

## Task 4: Slash command shims

**Files:**
- Create: `commands/codex-parallel.md`
- Create: `commands/codex-review.md`

- [ ] **Step 1: Create the `commands/` directory**

```bash
mkdir -p /Users/harshpatel/code/open-source/claude-codex-skills/commands
```

- [ ] **Step 2: Write `commands/codex-parallel.md`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/commands/codex-parallel.md`:

```markdown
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
```

- [ ] **Step 3: Write `commands/codex-review.md`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/commands/codex-review.md`:

```markdown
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
```

- [ ] **Step 4: Verify frontmatter parses on both shims**

```bash
for f in /Users/harshpatel/code/open-source/claude-codex-skills/commands/codex-parallel.md \
         /Users/harshpatel/code/open-source/claude-codex-skills/commands/codex-review.md; do
  awk 'NR==1 && /^---$/ {in_fm=1; next}
       in_fm && /^---$/ {in_fm=0; print "FRONTMATTER_OK"; exit}
       in_fm {next}' "$f"
done
```

Expected: `FRONTMATTER_OK` printed twice.

- [ ] **Step 5: Commit**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git add commands/ && \
git commit -m "feat: add /codex-parallel and /codex-review slash command shims

Explicit slash command entrypoints in addition to the description-based
skill auto-loading. Both shims delegate to the corresponding skill and
re-state the load-bearing invariants (independence; raw-first)."
```

---

## Task 5: `README.md`

**Files:**
- Create: `README.md`

- [ ] **Step 1: Write `README.md`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/README.md`:

````markdown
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
````

- [ ] **Step 2: Verify README rendered links / file references resolve**

```bash
grep -E '\]\(\.\/' /Users/harshpatel/code/open-source/claude-codex-skills/README.md | \
  while IFS= read -r line; do
    path=$(echo "$line" | sed -E 's|.*\]\(\./([^)]+)\).*|\1|')
    test -f "/Users/harshpatel/code/open-source/claude-codex-skills/$path" || \
      echo "MISSING: $path (referenced in README)"
  done; echo "checked relative links"
```

Expected: `checked relative links` with `MISSING:` lines only for files we'll create later (CONTRIBUTING.md is created in Task 6 — that one MISSING line is expected and will resolve after Task 6).

- [ ] **Step 3: Commit**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git add README.md && \
git commit -m "docs: add README with install paths, usage, and troubleshooting

Documents both plugin and manual install paths, shows concrete invocations
for both skills, and surfaces composition: parallel finds divergence,
review resolves it."
```

---

## Task 6: `CONTRIBUTING.md`

**Files:**
- Create: `CONTRIBUTING.md`

- [ ] **Step 1: Write `CONTRIBUTING.md`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/CONTRIBUTING.md`:

```markdown
# Contributing

Thanks for considering a contribution to `claude-codex-skills`.

## Scope

This repo packages two skills. Improvements that fit:

- Bug fixes in skill protocols (e.g., new codex CLI flag handling, schema drift fixes).
- Documentation improvements.
- Better troubleshooting guidance.
- New install paths if Claude Code's plugin system changes.

Out of scope here:

- Wholly new skills. Open a separate repo or contribute to [obra/superpowers](https://github.com/obra/superpowers).
- Changes that make the skills depend on additional CLIs beyond `codex` and `jq`.

## Workflow

1. Open an issue describing the change before significant work, so we can align on direction.
2. Fork, branch from `main`, make your change.
3. Run the validation script locally:

   ```bash
   ./scripts/validate.sh
   ```

   This is the same check CI runs.

4. Update `CHANGELOG.md` under `## [Unreleased]` with a one-line entry.
5. Open a PR with a description of the change and the motivation.

## Style

- Skill content edits: keep the existing structure (When to use / When NOT to use / Steps / Common mistakes / Red flags). Resist scope creep — each skill is deliberately focused.
- Manifest changes: bump `version` in both `plugin.json` and `marketplace.json` if user-visible behavior changes.
- Commit messages: [Conventional Commits](https://www.conventionalcommits.org/). Explain the *why*.

## License

By contributing, you agree your contributions will be licensed under the [MIT License](./LICENSE).
```

- [ ] **Step 2: Verify file exists**

```bash
test -f /Users/harshpatel/code/open-source/claude-codex-skills/CONTRIBUTING.md && echo "OK"
```

Expected: `OK`.

- [ ] **Step 3: Re-run the README link check from Task 5 Step 2 (should now be clean)**

```bash
grep -E '\]\(\.\/' /Users/harshpatel/code/open-source/claude-codex-skills/README.md | \
  while IFS= read -r line; do
    path=$(echo "$line" | sed -E 's|.*\]\(\./([^)]+)\).*|\1|')
    test -f "/Users/harshpatel/code/open-source/claude-codex-skills/$path" || \
      echo "MISSING: $path"
  done; echo "done"
```

Expected: `done` with NO `MISSING:` lines.

- [ ] **Step 4: Commit**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git add CONTRIBUTING.md && \
git commit -m "docs: add CONTRIBUTING.md with scope, workflow, and style guidance"
```

---

## Task 7: CI validation workflow + local validate script

**Files:**
- Create: `scripts/validate.sh`
- Create: `.github/workflows/validate.yml`

- [ ] **Step 1: Create directories**

```bash
mkdir -p /Users/harshpatel/code/open-source/claude-codex-skills/scripts && \
mkdir -p /Users/harshpatel/code/open-source/claude-codex-skills/.github/workflows
```

- [ ] **Step 2: Write `scripts/validate.sh`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/scripts/validate.sh`:

```bash
#!/usr/bin/env bash
# Validates plugin/marketplace manifests and skill/command frontmatter.
# Run locally: ./scripts/validate.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

errors=0

err() { echo "ERROR: $*" >&2; errors=$((errors+1)); }
ok()  { echo "OK: $*"; }

# 1. JSON manifests
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
  if [ ! -f "$f" ]; then
    err "missing $f"; continue
  fi
  if ! jq . "$f" >/dev/null 2>&1; then
    err "$f is not valid JSON"; continue
  fi
  ok "$f parses"
done

# 2. plugin.json required fields
for key in name description version license; do
  val=$(jq -r --arg k "$key" '.[$k] // empty' .claude-plugin/plugin.json)
  if [ -z "$val" ]; then
    err "plugin.json missing required field: $key"
  else
    ok "plugin.json.$key = $val"
  fi
done

# 3. marketplace.json plugin name matches plugin.json
pname=$(jq -r .name .claude-plugin/plugin.json)
mname=$(jq -r '.plugins[0].name' .claude-plugin/marketplace.json)
if [ "$pname" != "$mname" ]; then
  err "plugin.json.name ($pname) != marketplace.json.plugins[0].name ($mname)"
else
  ok "plugin/marketplace names match: $pname"
fi

# 4. Skill frontmatter (name + description required)
for skill_md in skills/*/SKILL.md; do
  if [ ! -f "$skill_md" ]; then continue; fi
  # Extract frontmatter block
  fm=$(awk 'NR==1 && /^---$/ {in_fm=1; next}
            in_fm && /^---$/ {exit}
            in_fm {print}' "$skill_md")
  if [ -z "$fm" ]; then
    err "$skill_md has no frontmatter"; continue
  fi
  for key in name description; do
    if ! printf '%s\n' "$fm" | grep -q "^${key}:"; then
      err "$skill_md frontmatter missing: $key"
    fi
  done
  ok "$skill_md frontmatter ok"
done

# 5. Command shim frontmatter (description required)
for cmd_md in commands/*.md; do
  if [ ! -f "$cmd_md" ]; then continue; fi
  fm=$(awk 'NR==1 && /^---$/ {in_fm=1; next}
            in_fm && /^---$/ {exit}
            in_fm {print}' "$cmd_md")
  if [ -z "$fm" ]; then
    err "$cmd_md has no frontmatter"; continue
  fi
  if ! printf '%s\n' "$fm" | grep -q "^description:"; then
    err "$cmd_md frontmatter missing: description"
  fi
  ok "$cmd_md frontmatter ok"
done

# 6. README mentions the install commands
if ! grep -q "/plugin marketplace add" README.md; then
  err "README.md missing plugin install command"
else
  ok "README.md has plugin install command"
fi

if [ "$errors" -gt 0 ]; then
  echo ""
  echo "FAILED with $errors error(s)"
  exit 1
fi
echo ""
echo "ALL CHECKS PASSED"
```

- [ ] **Step 3: Make the script executable**

```bash
chmod +x /Users/harshpatel/code/open-source/claude-codex-skills/scripts/validate.sh
```

- [ ] **Step 4: Run the validate script locally**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
./scripts/validate.sh
```

Expected: a series of `OK:` lines and a final `ALL CHECKS PASSED`. Exit code 0.

- [ ] **Step 5: Write `.github/workflows/validate.yml`**

Create `/Users/harshpatel/code/open-source/claude-codex-skills/.github/workflows/validate.yml`:

```yaml
name: validate

on:
  push:
    branches: [main]
  pull_request:

jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Ensure jq is available
        run: jq --version

      - name: Run validation script
        run: ./scripts/validate.sh
```

- [ ] **Step 6: Commit**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git add scripts/validate.sh .github/workflows/validate.yml && \
git commit -m "ci: add validate.sh and GitHub Actions workflow

Validates plugin/marketplace JSON, skill and command frontmatter, and
README content on every push and PR. Local devs can run the same check
via ./scripts/validate.sh before pushing."
```

---

## Task 8: Local end-to-end smoke test

**Files:** none created; this task verifies what already exists.

- [ ] **Step 1: Run the validate script one more time on the full tree**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
./scripts/validate.sh
```

Expected: `ALL CHECKS PASSED`.

- [ ] **Step 2: Confirm directory tree matches the spec layout**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
find . -type f -not -path './.git/*' | sort
```

Expected (order may vary):
```
./.claude-plugin/marketplace.json
./.claude-plugin/plugin.json
./.github/workflows/validate.yml
./.gitignore
./CHANGELOG.md
./CONTRIBUTING.md
./LICENSE
./README.md
./commands/codex-parallel.md
./commands/codex-review.md
./docs/specs/2026-05-20-claude-codex-skills-design.md
./docs/superpowers/plans/2026-05-21-claude-codex-skills.md
./scripts/validate.sh
./skills/codex-parallel/SKILL.md
./skills/codex-review/SKILL.md
```

- [ ] **Step 3: Confirm git log is clean and linear**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git log --oneline
```

Expected: a series of commits (one per task) in reverse chronological order, all on `main`. No uncommitted changes.

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git status
```

Expected: `nothing to commit, working tree clean`.

- [ ] **Step 4: (No commit — verification only)**

---

## Task 9: Publish to GitHub

**Files:** none. This task creates the remote repo and pushes.

- [ ] **Step 1: Confirm `gh` CLI is authenticated as the right user**

```bash
gh auth status
```

Expected: a line showing `Logged in to github.com as harshpatel333` (or that the active account is `harshpatel333`). If not, stop and ask the user to authenticate as `harshpatel333` (`gh auth login`).

- [ ] **Step 2: Surface the publish action to the user for confirmation**

This step creates a public GitHub repo and pushes to it. Before running, confirm with the user:

> "Ready to create `https://github.com/harshpatel333/claude-codex-skills` as a public repo and push `main`. Proceed?"

Wait for explicit confirmation.

- [ ] **Step 3: Create the remote repo and push**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
gh repo create harshpatel333/claude-codex-skills \
  --public \
  --source=. \
  --remote=origin \
  --description "Two Claude Code skills that orchestrate the OpenAI codex CLI: race it on plans/debugging, or spar with it adversarially on specs and code." \
  --push
```

Expected: `gh` prints the new repo URL and the push completes. No errors.

- [ ] **Step 4: Verify the remote is set and main is tracked**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git remote -v && \
git rev-parse --abbrev-ref --symbolic-full-name '@{u}'
```

Expected: `origin` pointing at `https://github.com/harshpatel333/claude-codex-skills.git` (fetch and push), and upstream `origin/main`.

- [ ] **Step 5: Trigger and verify the CI workflow**

```bash
gh run list --limit 3 --repo harshpatel333/claude-codex-skills
```

Expected: a `validate` workflow run, either in progress or completed successfully. If it's in progress, wait a few seconds and re-run; the validation is short.

If failed, inspect with:
```bash
gh run view --log-failed --repo harshpatel333/claude-codex-skills
```

Fix any failures locally, commit, push, re-verify.

- [ ] **Step 6: Tag v0.1.0**

```bash
cd /Users/harshpatel/code/open-source/claude-codex-skills && \
git tag -a v0.1.0 -m "v0.1.0 — initial release

- codex-parallel skill: race codex on plans/debugging
- codex-review skill: adversarial review with session resume
- Plugin marketplace install path
- Slash command shims
- CI validation" && \
git push origin v0.1.0
```

Expected: tag pushed, visible at `https://github.com/harshpatel333/claude-codex-skills/releases/tag/v0.1.0`.

---

## Task 10: Install smoke test

**Files:** none. Verifies the published plugin actually installs.

- [ ] **Step 1: Temporarily move the working-copy skills aside**

The user has live working copies of both skills at `~/.claude/skills/codex-{parallel,review}/`. To verify the plugin install path works cleanly, move them aside first:

```bash
mv /Users/harshpatel/.claude/skills/codex-parallel /Users/harshpatel/.claude/skills/codex-parallel.bak && \
mv /Users/harshpatel/.claude/skills/codex-review /Users/harshpatel/.claude/skills/codex-review.bak
```

- [ ] **Step 2: Surface install commands to the user for in-Claude-Code execution**

The plugin install must happen inside a Claude Code session, not from this implementation context. Surface the exact commands:

> "To smoke-test the install, in a fresh Claude Code session run:
> ```
> /plugin marketplace add harshpatel333/claude-codex-skills
> /plugin install claude-codex-skills@claude-codex-skills
> ```
> Then ask Claude: 'what codex-related skills do you have?' — both should be listed. Reply 'installed' when done, or paste any error."

Wait for user confirmation. If they report errors, debug:
- `marketplace add` failure → check `.claude-plugin/marketplace.json` is at repo root and parses.
- `install` failure → check `.claude-plugin/plugin.json` is at repo root and parses, and that the plugin name in both manifests matches.
- Skills not showing up → check `skills/` directory layout matches `skills/<name>/SKILL.md`.

- [ ] **Step 3: Restore the working-copy skills**

After the smoke test passes (or the plugin install path is otherwise verified), restore the original working copies. The plugin-installed versions live under `~/.claude/plugins/...` and won't conflict with `~/.claude/skills/...`, but the user may want to keep their own copies for edits.

```bash
mv /Users/harshpatel/.claude/skills/codex-parallel.bak /Users/harshpatel/.claude/skills/codex-parallel && \
mv /Users/harshpatel/.claude/skills/codex-review.bak /Users/harshpatel/.claude/skills/codex-review
```

- [ ] **Step 4: Announce completion to the user**

> "Published and verified. Repo: https://github.com/harshpatel333/claude-codex-skills, v0.1.0 tagged. Plugin install path tested end-to-end."

---

## Done criteria

All boxes above checked. Final state:

- `https://github.com/harshpatel333/claude-codex-skills` exists as a public repo.
- `main` branch contains spec, plan, skills, manifests, commands, README, LICENSE, CHANGELOG, CONTRIBUTING, CI workflow, validate script.
- v0.1.0 tag is pushed.
- CI workflow has run and passed on the main branch.
- A fresh Claude Code session can install via `/plugin marketplace add harshpatel333/claude-codex-skills` and use `/codex-parallel` and `/codex-review`.
