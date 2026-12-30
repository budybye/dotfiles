#!/usr/bin/env bash
# mise が無いか、config.toml の min_version の soft より古ければ、その版を入れる。
set -euo pipefail
config="$(cd -P -- "$(dirname -- "$0")/.." && pwd -P)/home/private_dot_config/mise/config.toml"
want="$(sed -n 's/^min_version = .*soft = "\([^"]*\)".*/\1/p' "$config")"
[ -n "$want" ] || { echo "min_version (soft) is missing in $config." >&2; exit 1; }
export PATH="${HOME}/.local/bin:${PATH}"

mise_is_new_enough() {
  local have
  have="$(cd / && mise --version 2>/dev/null | awk '{ print $1; exit }')"
  [ -n "$have" ] && [ "$(printf '%s\n' "$want" "$have" | sort -V | head -n 1)" = "$want" ]
}
mise_is_new_enough && exit 0

# pipe で sh に渡さない。途中で切れた script を実行しないため
installer="$(mktemp)"
trap 'rm -f "$installer"' EXIT
if command -v curl >/dev/null 2>&1; then
  curl -fsSL --proto '=https' --tlsv1.2 https://mise.run -o "$installer"
else
  wget -qO "$installer" https://mise.run
fi
# MISE_INSTALL_PATH が残っていると、別の場所に入る
env -u MISE_INSTALL_PATH MISE_VERSION="v$want" sh "$installer"
hash -r
mise_is_new_enough || { echo "mise $want or later could not be installed (another older mise may come first in PATH: $(command -v mise || echo none))." >&2; exit 1; }
