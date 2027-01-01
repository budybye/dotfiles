#!/usr/bin/env bash
# 役割の組み合わせごとに mise bootstrap plan を作り、読めることと、選んでいない役割の物が混ざらないことを確かめる。何も入れない
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
fail() { echo "FAIL $*" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# このマシンの役割 (miserc.local.toml) を拾わないよう、写しで試す
mkdir -p "$tmp/home/.config" "$tmp/repo"
tar -C "$repo" --exclude=.git --exclude=.jj --exclude='*.local.toml' -cf - . | tar -C "$tmp/repo" -xf -
ln -s "$tmp/repo" "$tmp/home/dotfiles"
ln -s "$tmp/repo/config" "$tmp/home/.config/mise"
cd "$tmp/home"

plan() { # plan <役割>。結果は plan.json
  env -u MISE_ENV -u MISE_CONFIG_DIR HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/home/.local/state" \
    MISE_TRUSTED_CONFIG_PATHS="$tmp" ${1:+MISE_ENV="$1"} LC_ALL=C.UTF-8 \
    mise bootstrap plan --json >"$tmp/plan.json" 2>"$tmp/plan.err" || { tail -5 "$tmp/plan.err" >&2; fail "役割「${1:-なし}」の plan を作れない"; }
  [ "$(jq '.resources | length' "$tmp/plan.json")" -gt 20 ] || fail "役割「${1:-なし}」の plan が空に近い"
}
has() { jq -e --arg n "$1" 'any(.resources[]; .id.name | contains($n))' "$tmp/plan.json" >/dev/null; }

# <役割> <その役割だけが持つ物>。root という group が無い Mac では、Linux の役割を読めない
if [ "$(uname)" = Darwin ]; then
  pairs=("ssh .ssh" "appstore multipass")
  sets=("" "ssh,appstore")
else
  pairs=("ssh .ssh" "docker docker/daemon.json" "server sshd_config.d" "rdp xrdp" "gui fcitx5")
  sets=("" "ssh" "gui,docker,rdp" "gui,docker,rdp,server" "ssh,gui,docker,rdp,server")
fi
for roles in "${sets[@]}"; do
  plan "$roles"
  for pair in "${pairs[@]}"; do
    role="${pair%% *}" thing="${pair#* }"
    case ",$roles," in
    *",$role,"*) has "$thing" || fail "役割「$roles」に $role の $thing が無い" ;;
    *) if has "$thing"; then fail "役割「${roles:-なし}」に、選んでいない $role の $thing がある"; fi ;;
    esac
  done
  echo "ok   役割: ${roles:-なし}"
done
