#!/usr/bin/env bash
# mise が無いか、config.toml の min_version の soft より古ければ、その版を入れる。
# 公式の導入 script は使わず、binary を mise.sha256 と照らして入れる (どちらの版も mise run bump が上げる)
set -euo pipefail
here="$(cd -P -- "$(dirname -- "$0")" && pwd -P)"
config="$here/../home/private_dot_config/mise/config.toml"
want="$(sed -n 's/^min_version = .*soft = "\([^"]*\)".*/\1/p' "$config")"
[ -n "$want" ] || { echo "min_version (soft) is missing in $config." >&2; exit 1; }
export PATH="${HOME}/.local/bin:${PATH}"

mise_is_new_enough() {
  local have
  have="$(cd / && mise --version 2>/dev/null | awk '{ print $1; exit }')"
  [ -n "$have" ] && [ "$(printf '%s\n' "$want" "$have" | sort -V | head -n 1)" = "$want" ]
}
mise_is_new_enough && exit 0

case "$(uname -s)" in Linux) os=linux ;; Darwin) os=macos ;; *) echo "unsupported OS: $(uname -s)" >&2; exit 1 ;; esac
if [ "$(uname -sm)" = "Darwin x86_64" ]; then echo "Intel の Mac には対応していない" >&2; exit 1; fi
case "$(uname -m)" in x86_64) arch=x64 ;; arm64 | aarch64) arch=arm64 ;; *) echo "unsupported CPU: $(uname -m)" >&2; exit 1 ;; esac
name="mise-v$want-$os-$arch"
sum="$(awk -v n="$name" '$2 == n { print $1 }' "$here/mise.sha256")"
[ -n "$sum" ] || { echo "$name is missing in scripts/mise.sha256 (run 'mise run bump')." >&2; exit 1; }

mkdir -p "$HOME/.local/bin"
tmp="$(mktemp "$HOME/.local/bin/.mise.XXXXXX")" # 同じ directory に置き、途中の file を mise として見せない
trap 'rm -f "$tmp"' EXIT
curl -fsSL --proto '=https' --tlsv1.2 --retry 3 "https://github.com/jdx/mise/releases/download/v$want/$name" -o "$tmp"
if command -v sha256sum >/dev/null 2>&1; then got="$(sha256sum "$tmp")"; else got="$(shasum -a 256 "$tmp")"; fi
[ "${got%% *}" = "$sum" ] || { echo "checksum mismatch: $name" >&2; exit 1; }
chmod 755 "$tmp"
mv -f "$tmp" "$HOME/.local/bin/mise"
hash -r
mise_is_new_enough || { echo "mise $want or later could not be installed (another older mise may come first in PATH: $(command -v mise || echo none))." >&2; exit 1; }
