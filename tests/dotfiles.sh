#!/usr/bin/env bash
# 一時 HOME に mise dot で dotfiles を適用し、配置・リンク・権限・役割分離を確かめる。
# 使い方: tests/dotfiles.sh [repo の path]
set -euo pipefail

repo="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
fail() { echo "FAIL $*" >&2; exit 1; }

if ! command -v mise >/dev/null 2>&1; then
  fail "mise が見つからない"
fi

tmp_root="$(mktemp -d)"
trap 'rm -rf "$tmp_root"' EXIT

# このマシンの役割 (miserc.local.toml) を拾わないよう、写しで試す
mkdir "$tmp_root/repo"
tar -C "$repo" --exclude=.git --exclude=.jj --exclude='*.local.toml' -cf - . | tar -C "$tmp_root/repo" -xf -
repo="$tmp_root/repo"
# mise は、作業場所の上にある .config/mise も読む。HOME の下で動かすと、写しでなく本物の設定を試してしまう
cd "$tmp_root"

apply() { # apply <HOME> <MISE_ENV> <mise の引数...>
  local home_dir="$1" mise_env="$2"
  shift 2
  env -u MISE_ENV \
    HOME="$home_dir" \
    XDG_CONFIG_HOME="$home_dir/.config" \
    XDG_DATA_HOME="$home_dir/.local/share" \
    XDG_CACHE_HOME="$home_dir/.cache" \
    XDG_STATE_HOME="$home_dir/.local/state" \
    MISE_CONFIG_DIR="$home_dir/.config/mise" \
    MISE_YES=1 \
    ${mise_env:+MISE_ENV="$mise_env"} \
    mise "$@"
}

run_apply() {
  local home_dir="$1"
  mkdir -p "$home_dir/.config"
  ln -s "$repo/mise-config" "$home_dir/.config/mise"
  ln -s "$repo" "$home_dir/dotfiles"
  apply "$home_dir" "${2:-}" dot apply
}

echo "== 1. MISE_ENV なし（最小構成）"
min_home="$tmp_root/min"
run_apply "$min_home"

env -u MISE_ENV \
  HOME="$min_home" \
  XDG_CONFIG_HOME="$min_home/.config" \
  XDG_STATE_HOME="$min_home/.local/state" \
  MISE_CONFIG_DIR="$min_home/.config/mise" \
  mise dot status --missing || fail "最小構成でずれがある"

broken="$(find "$min_home" -maxdepth 6 -type l ! -exec test -e {} \; -print)"
if [ -n "$broken" ]; then
  echo "$broken" >&2
  fail "最小構成に切れたリンクがある"
fi

[ -x "$min_home/.local/bin/jjj" ] || fail ".local/bin/jjj を実行できない"
[ -x "$min_home/.agents/skills/scouter/bin/scouter" ] || fail ".agents/skills/scouter/bin/scouter を実行できない"
[ ! -e "$min_home/.ssh" ] || fail "MISE_ENV なしなのに .ssh がある"
[ ! -e "$min_home/.config/omp/profiles/god/agent/models.yml" ] || fail "MISE_ENV なしなのに omp の models.yml がある"
echo "ok   最小構成"

echo "== 2. MISE_ENV=ssh（実ファイルは npmrc と authorized_keys だけ）"
ssh_home="$tmp_root/ssh"
run_apply "$ssh_home" "ssh"

env -u MISE_ENV \
  HOME="$ssh_home" \
  XDG_CONFIG_HOME="$ssh_home/.config" \
  XDG_STATE_HOME="$ssh_home/.local/state" \
  MISE_CONFIG_DIR="$ssh_home/.config/mise" \
  MISE_ENV="ssh" \
  mise dot status --missing || fail "ssh 構成でずれがある"

broken_ssh="$(find "$ssh_home" -maxdepth 6 -type l ! -exec test -e {} \; -print)"
if [ -n "$broken_ssh" ]; then
  echo "$broken_ssh" >&2
  fail "ssh 構成に切れたリンクがある"
fi

[ -f "$ssh_home/.config/npm/npmrc" ] && [ ! -L "$ssh_home/.config/npm/npmrc" ] || fail "npmrc が実ファイルでない"
[ -f "$ssh_home/.ssh/authorized_keys" ] && [ ! -L "$ssh_home/.ssh/authorized_keys" ] || fail "authorized_keys が実ファイルでない"

[ "$(readlink -f "$ssh_home/.ssh/config")" = "$(readlink -f "$repo/home-ssh/.ssh/config")" ] || fail ".ssh/config が repo へのリンクでない"

# 鍵を失効させても古い鍵が残ると、手放した端末がログインできるままになる
echo "ssh-ed25519 AAAAOLDKEY revoked" >> "$ssh_home/.ssh/authorized_keys"
if apply "$ssh_home" ssh dot status --missing >/dev/null 2>&1; then fail "古い鍵が残っているのに、ずれと判定しない"; fi
apply "$ssh_home" ssh dot apply
cmp "$repo/home-ssh/.ssh/authorized_keys" "$ssh_home/.ssh/authorized_keys" || fail "再適用で authorized_keys が repo と同じにならない"

extra_files="$(find "$ssh_home" -maxdepth 6 -type f \
  ! -path "$ssh_home/.config/npm/npmrc" \
  ! -path "$ssh_home/.ssh/authorized_keys" \
  ! -path "$ssh_home/.local/share/mise/*" \
  ! -path "$ssh_home/.local/state/mise/*" \
  ! -path "$ssh_home/.cache/*" \
  -print)"
if [ -n "$extra_files" ]; then
  echo "$extra_files" >&2
  fail "npmrc と authorized_keys 以外に実ファイルがある"
fi
echo "ok   ssh 構成"

echo "== 3. Finder が checkout に .DS_Store を作っても、ずれにならない"
ds_home="$tmp_root/ds"
run_apply "$ds_home" "ssh,secrets"
for d in "$repo"/home*/; do
  find "$d" -type d -print | while read -r dir; do echo finder > "$dir/.DS_Store"; done
done
find "$ds_home" -type d -not -path '*/mise/*' -print | while read -r dir; do echo home > "$dir/.DS_Store"; done
apply "$ds_home" "ssh,secrets" dot status --missing >"$tmp_root/ds.log" 2>&1 || { cat "$tmp_root/ds.log"; fail ".DS_Store をずれと言う"; }
apply "$ds_home" "ssh,secrets" dot apply >"$tmp_root/ds.log" 2>&1 || { cat "$tmp_root/ds.log"; fail ".DS_Store があると適用が止まる"; }
echo "ok   .DS_Store"
