# Agent guidelines

Chezmoi-managed dotfiles (macOS / Ubuntu, XDG-aligned).

## Rules

- Propose changes that were not requested or that affect appearance only, then get approval.
- Keep dependencies minimal.
- Put formatting and lint changes in separate commits.
- Shell scripts: `#!/usr/bin/env bash`, `set -eu`, check tool availability with `command -v`.
- Use `ssh` / `age` for encryption, Bitwarden for passwords, mise for env management.
- Keep zsh, Rust CLI tooling, and Docker setups aligned across macOS and Ubuntu.
- When adding a tool, update `docs/tech.md` and the relevant config files together.

## Workflow

1. **Before editing** — Check stack in [docs/tech.md](docs/tech.md) and layout rules in [docs/directory.md](docs/directory.md); reuse a similar existing implementation.
2. **Verify** — Run `make test`, then review with `jj diff`.

Docs index: [README.md](README.md). Milestones: [ROADMAP.md](ROADMAP.md).
