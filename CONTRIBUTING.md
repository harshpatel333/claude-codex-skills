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
