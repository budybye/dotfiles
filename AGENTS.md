# Agent guidelines

Mise-managed dotfiles (macOS / Ubuntu, XDG-aligned).

## Rules

- Propose changes that were not requested or that affect appearance only, then get approval.
- Keep dependencies minimal.
- Put formatting and lint changes in separate commits.
- Shell scripts: `#!/usr/bin/env bash`, `set -eu`, check tool availability with `command -v`.
- Use `ssh` / `age` for encryption, Bitwarden for passwords, mise for env management.
- Keep zsh, Rust CLI tooling, and Docker setups aligned across macOS and Ubuntu.
- Tools and packages live only in `mise-config/`; do not copy their lists into docs. To remove one, comment out its line with the reason.

## Workflow

1. **Before editing** — Check the layout rules in [docs/architecture.md](docs/architecture.md); reuse a similar existing implementation.
2. **Verify** — Run `make test`, then review with `jj diff`.

Docs index: [README.md](README.md). Milestones: [ROADMAP.md](ROADMAP.md).
