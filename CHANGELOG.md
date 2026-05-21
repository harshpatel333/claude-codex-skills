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
