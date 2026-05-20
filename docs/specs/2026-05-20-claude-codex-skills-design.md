# Design — `claude-codex-skills`

**Status:** approved (2026-05-20)
**Author:** Harsh Patel
**Scope:** package the existing `codex-parallel` and `codex-review` Claude Code skills as a single open-source plugin repo with easy installation.

## Goal

Distribute two existing, working skills (`codex-parallel`, `codex-review`) as an open-source GitHub repo that:

- Installs in one or two lines via the Claude Code plugin system.
- Also supports a no-plugin manual install path.
- Is MIT-licensed, well-documented, and discoverable.
- Composes cleanly with the existing `superpowers` skills library (no fork, no dependency, just references).

## Non-goals

- Authoring new skills. The two SKILL.md files ship verbatim from `~/.claude/skills/codex-{parallel,review}/SKILL.md`.
- Cross-platform packaging beyond Claude Code (no separate Codex CLI plugin, no Gemini extension).
- Maintaining a multi-plugin marketplace. This repo is one plugin containing two skills.
- Auto-installing `codex`, `jq`, or any system dependency — surfaced as requirements only.

## Source material

The two skills already live at:

- `~/.claude/skills/codex-parallel/SKILL.md` (~9 KB)
- `~/.claude/skills/codex-review/SKILL.md` (~22 KB)

They have been used in practice and their content is the canonical version. Copy verbatim into the new repo; do not edit content during the packaging effort.

## Repo layout

```
claude-codex-skills/
├── .claude-plugin/
│   ├── plugin.json              # Plugin manifest
│   └── marketplace.json         # Marketplace listing (single-plugin)
├── .github/
│   └── workflows/
│       └── validate.yml         # CI: JSON schema + skill frontmatter validation
├── skills/
│   ├── codex-parallel/
│   │   └── SKILL.md
│   └── codex-review/
│       └── SKILL.md
├── commands/
│   ├── codex-parallel.md        # /codex-parallel slash command shim
│   └── codex-review.md          # /codex-review slash command shim
├── docs/
│   └── specs/
│       └── 2026-05-20-claude-codex-skills-design.md   # This file
├── README.md
├── LICENSE                      # MIT
├── CHANGELOG.md                 # Keep-a-changelog
├── CONTRIBUTING.md
└── .gitignore
```

## Plugin manifest

`.claude-plugin/plugin.json`:

```json
{
  "name": "claude-codex-skills",
  "description": "Orchestrate the OpenAI codex CLI from Claude Code: race it on plans/debugging, or spar with it adversarially on your specs and code.",
  "version": "0.1.0",
  "author": { "name": "Harsh Patel" },
  "homepage": "https://github.com/harshpatel333/claude-codex-skills",
  "repository": "https://github.com/harshpatel333/claude-codex-skills",
  "license": "MIT",
  "keywords": ["claude-code", "skills", "codex", "openai", "review", "planning", "debugging"]
}
```

## Marketplace manifest

`.claude-plugin/marketplace.json` exposes the repo as a single-plugin marketplace, enabling:

```
/plugin marketplace add harshpatel333/claude-codex-skills
/plugin install claude-codex-skills@claude-codex-skills
```

Shape:

```json
{
  "name": "claude-codex-skills",
  "owner": { "name": "Harsh Patel" },
  "plugins": [
    {
      "name": "claude-codex-skills",
      "source": ".",
      "description": "Race codex on plans/debugging, or spar with it adversarially on specs and code."
    }
  ]
}
```

## Slash command shims

Both shims are short markdown files with frontmatter. They route to the relevant skill so users get the same behavior whether they type the trigger phrase or the explicit slash command.

`commands/codex-parallel.md`:

```markdown
---
description: Race codex on a planning or debugging task; compare independent takes.
argument-hint: "[plan|debug] [brief]"
---

Invoke the `codex-parallel` skill with the user's arguments. Follow the skill's protocol exactly — independence is load-bearing.
```

`commands/codex-review.md`:

```markdown
---
description: Have codex adversarially review a spec, code change, or piece of reasoning.
argument-hint: "[quick|deep] [artifact path or descriptor]"
---

Invoke the `codex-review` skill with the user's arguments. Follow the skill's protocol exactly — raw-first surfacing is load-bearing.
```

## README structure

10 sections, in this order:

1. **Header** — name, one-line tagline, badges (MIT, plugin-ready), link to Claude Code.
2. **What this is** — two paragraphs introducing the two skills and the problems they solve.
3. **Requirements** — Claude Code, `codex` CLI on PATH, `jq`, OpenAI API key configured for codex.
4. **Install — Plugin (recommended)** — two-line marketplace add + install.
5. **Install — Manual** — `git clone` then `cp -r skills/codex-* ~/.claude/skills/ && cp commands/codex-* ~/.claude/commands/`.
6. **Usage** — concrete invocations for each skill plus one short example transcript per skill.
7. **How they compose** — short callout: `codex-parallel` surfaces divergences; `codex-review` resolves them.
8. **Troubleshooting** — `codex not on PATH`, JSONL schema drift on session ID extraction, sandbox failures.
9. **License** — MIT.
10. **Credits** — Harsh Patel; composes with `obra/superpowers`.

## CI / validation

`.github/workflows/validate.yml` runs on push and PR:

- JSON-validate `plugin.json` and `marketplace.json`.
- Assert the two SKILL.md files have required frontmatter keys (`name`, `description`).
- Assert the two command shims have a `description` frontmatter key.

Implementation: a single bash script with `jq` and `yq` (or pure-bash frontmatter check). No external CI services required.

## Versioning + changelog

- Semver. v0.1.0 for initial publish.
- `CHANGELOG.md` follows keep-a-changelog format with `[Unreleased]` and dated release sections.
- Version string lives in `plugin.json`; CI does not enforce changelog/version sync at v0.1.0 (defer to first patch).

## Open questions resolved during brainstorm

- **One repo or two?** One repo, both skills (single plugin).
- **Install method?** Both plugin and manual paths.
- **License?** MIT.
- **Repo name?** `claude-codex-skills`.
- **GitHub owner?** `harshpatel333`.
- **Slash command shims?** Yes, ship both.

## Out of scope (explicitly)

- Modifying skill content. The two SKILL.md files ship as-is. Any improvements to the skills themselves are a separate change after publish.
- Auto-installing `codex` or `jq`. Listed as prereqs; the README links to the canonical install instructions for each.
- Telemetry, analytics, or any phone-home behavior. The plugin is fully local.
- A separate Cursor / Codex CLI / Gemini variant. If those platforms gain interest, file an issue; today's scope is Claude Code only.
