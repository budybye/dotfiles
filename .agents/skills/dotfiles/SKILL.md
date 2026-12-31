---
name: dotfiles
description: "Single entry for mise-managed home layouts and XDG roles: bootstrap/sync, dotfile groups, and secret handling. macOS/Ubuntu. [Triggers: dotfiles, mise, XDG, new machine]"
---

# Dotfiles

**Separation of roles** (what belongs where) plus **mise (`mise dot` / `mise bootstrap`)** as the glue between a Git-managed tree and `$HOME`.

## Path roles

| Kind | Aim | Typical env |
|------|-----|-------------|
| Config | App settings | `XDG_CONFIG_HOME` (~/.config) |
| Data | Persistent user data | `XDG_DATA_HOME` (~/.local/share) |
| Cache | Regenerable scratch | `XDG_CACHE_HOME` (~/.cache) |
| State | Logs, machine-local state | `XDG_STATE_HOME` (~/.local/state) |

Prefer env vars in shell init; separate OS and role drift via `home/`, `home-macos/`, `home-linux/`, `home-ssh/`, `home-rdp/`, `home-secrets/`.

## Mise flow

```bash
make check          # mise dot status
make test           # tests/dotfiles.sh in temp HOME
make apply          # mise bootstrap -y --skip tools
make update         # git pull --ff-only + mise bootstrap
make verify         # mise dot status --missing + mise bootstrap plan
```

Edit files directly under `~/dotfiles` (symlinked into `$HOME`).

## Repo truth

Project docs under `docs/` (layout, design) override ad-hoc guesses. Do not store raw secrets in source; use `secrets/*.age` with `mise run secrets:unlock` / `secrets:seal`.
