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
# HOME の外に書く設定を残すと、役割を外す試験が本物の /etc を消す
perl -0pi -e 's/^\[bootstrap\.files\."\/.*?(?=^\[)//msg' "$repo/config/config.ssh.toml"
if grep -q '^\[bootstrap\.files\."/' "$repo/config/config.ssh.toml"; then fail "写しに HOME の外へ書く設定が残っている"; fi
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
  ln -s "$repo/config" "$home_dir/.config/mise"
  ln -s "$repo" "$home_dir/dotfiles"
  apply "$home_dir" "${2:-}" dot apply
}

echo "== 1. MISE_ENV なし（最小構成）"
min_home="$tmp_root/min"
run_apply "$min_home"

apply "$min_home" "" dot status --missing || fail "最小構成でずれがある"

broken="$(find "$min_home" -maxdepth 6 -type l ! -exec test -e {} \; -print)"
if [ -n "$broken" ]; then
  echo "$broken" >&2
  fail "最小構成に切れたリンクがある"
fi

[ -x "$min_home/.local/bin/jjj" ] || fail ".local/bin/jjj を実行できない"
[ -x "$min_home/.agents/skills/scouter/bin/scouter" ] || fail ".agents/skills/scouter/bin/scouter を実行できない"
[ ! -e "$min_home/.ssh" ] || fail "MISE_ENV なしなのに .ssh がある"
echo "ok   最小構成"

echo "== 2. MISE_ENV=ssh（実ファイルは決めたものだけ）"
ssh_home="$tmp_root/ssh"
run_apply "$ssh_home" "ssh"

apply "$ssh_home" ssh dot status --missing || fail "ssh 構成でずれがある"

broken_ssh="$(find "$ssh_home" -maxdepth 6 -type l ! -exec test -e {} \; -print)"
if [ -n "$broken_ssh" ]; then
  echo "$broken_ssh" >&2
  fail "ssh 構成に切れたリンクがある"
fi

[ -f "$ssh_home/.config/npm/npmrc" ] && [ ! -L "$ssh_home/.config/npm/npmrc" ] || fail "npmrc が実ファイルでない"
[ -f "$ssh_home/.ssh/authorized_keys" ] && [ ! -L "$ssh_home/.ssh/authorized_keys" ] || fail "authorized_keys が実ファイルでない"

[ "$(readlink -f "$ssh_home/.ssh/config")" = "$(readlink -f "$repo/home/ssh/.ssh/config")" ] || fail ".ssh/config が repo へのリンクでない"

# 鍵を失効させても古い鍵が残ると、手放した端末がログインできるままになる
echo "ssh-ed25519 AAAAOLDKEY revoked" >> "$ssh_home/.ssh/authorized_keys"
if apply "$ssh_home" ssh dot status --missing >/dev/null 2>&1; then fail "古い鍵が残っているのに、ずれと判定しない"; fi
apply "$ssh_home" ssh dot apply
cmp "$repo/home/ssh/.ssh/authorized_keys" "$ssh_home/.ssh/authorized_keys" || fail "再適用で authorized_keys が repo と同じにならない"

extra_files="$(find "$ssh_home" -maxdepth 6 -type f \
  ! -path "$ssh_home/.config/npm/npmrc" \
  ! -path "$ssh_home/.ssh/authorized_keys" \
  ! -path "$ssh_home/.config/gh/hosts.yml" \
  ! -path "$ssh_home/.config/pi/agent/settings.json" \
  ! -path "$ssh_home/.local/share/mise/*" \
  ! -path "$ssh_home/.local/state/mise/*" \
  ! -path "$ssh_home/.cache/*" \
  -print)"
if [ -n "$extra_files" ]; then
  echo "$extra_files" >&2
  fail "決めたもの以外に実ファイルがある"
fi

# リンクのままだと、gh が平文の token を repo に書く
hosts="$ssh_home/.config/gh/hosts.yml"
[ ! -L "$hosts" ] || fail "gh の hosts.yml がリンクになっている"
printf 'github.com:\n    git_protocol: ssh\n    user: someone\n    oauth_token: fake\n' >"$hosts"
apply "$ssh_home" ssh dot status --missing >/dev/null || fail "gh が書いた項目をずれと言う"
apply "$ssh_home" ssh dot apply >/dev/null 2>&1
grep -q 'oauth_token: fake' "$hosts" || fail "適用すると、gh が書いた項目が消える"
if grep -rq 'oauth_token' "$repo/home"; then fail "gh の token が repo に入った"; fi
echo "ok   ssh 構成"

echo "== 3. Finder が checkout に .DS_Store を作っても、ずれにならない"
ds_home="$tmp_root/ds"
run_apply "$ds_home" ssh
for d in "$repo"/home/*/; do
  find "$d" -type d -print | while read -r dir; do echo finder > "$dir/.DS_Store"; done
done
find "$ds_home" -type d -not -path '*/mise/*' -print | while read -r dir; do echo home > "$dir/.DS_Store"; done
apply "$ds_home" ssh dot status --missing >"$tmp_root/ds.log" 2>&1 || { cat "$tmp_root/ds.log"; fail ".DS_Store をずれと言う"; }
apply "$ds_home" ssh dot apply >"$tmp_root/ds.log" 2>&1 || { cat "$tmp_root/ds.log"; fail ".DS_Store があると適用が止まる"; }
echo "ok   .DS_Store"

echo "== 4. 役割を外すと、その役割の file だけが消える"
apply "$ssh_home" ssh bootstrap unapply ssh --yes >"$tmp_root/unapply.log" 2>&1 || { cat "$tmp_root/unapply.log"; fail "役割を外せない"; }
apply "$ssh_home" "" dot apply --prune >"$tmp_root/unapply.log" 2>&1 || { cat "$tmp_root/unapply.log"; fail "残ったリンクを消せない"; }
[ -z "$(find "$ssh_home/.ssh" ! -type d ! -name .DS_Store 2>/dev/null)" ] || fail "外した役割の file が .ssh に残っている"
apply "$ssh_home" "" dot status --missing || fail "役割を外すと、ほかの file がずれる"
echo "ok   役割を外す"

echo "== 5. 既にある file は、退避してから置き換える"
old_home="$tmp_root/old"
mkdir -p "$old_home/.config/git"
echo "元からある設定" | tee "$old_home/.bashrc" >"$old_home/.config/git/config"
if run_apply "$old_home" >/dev/null 2>&1; then fail "既にある file を、断らずに置き換えた"; fi
apply "$old_home" "" dot apply --force >/dev/null 2>&1 || fail "--force で適用できない"
[ -L "$old_home/.bashrc" ] || fail ".bashrc がリンクになっていない"
[ "$(grep -rl '元からある設定' "$old_home/.local/state/mise/dotfiles-backups" | wc -l)" -eq 2 ] || fail "元の file が退避されていない"
echo "ok   退避"

if zsh_bin="$(command -v zsh 2>/dev/null)"; then
  echo "== 6. 対話 zsh がエラーなしで起動する"
  mkdir -p "$min_home/.config/vite-plus/bin"
  zsh_err="$tmp_root/zsh.err"
  # ホストの sheldon / mise を拾って外部通信や hook 出力を混ぜないよう、最小 PATH で試す
  if ! env -i \
    PATH="/usr/bin:/bin" \
    HOME="$min_home" \
    ZDOTDIR="$min_home/.config/zsh" \
    XDG_CONFIG_HOME="$min_home/.config" \
    XDG_DATA_HOME="$min_home/.local/share" \
    XDG_CACHE_HOME="$min_home/.cache" \
    XDG_STATE_HOME="$min_home/.local/state" \
    TERM=xterm-256color \
    "$zsh_bin" --no-globalrcs -i -c '
      typeset -f _zsh_cached_eval >/dev/null || exit 11
      typeset -f vp >/dev/null || exit 12
      [[ ":$PATH:" == *":$HOME/.config/vite-plus/bin:"* ]] || exit 13
    ' >/dev/null 2>"$zsh_err"; then
    cat "$zsh_err" >&2
    fail "対話 zsh の起動または初期化に失敗した"
  fi
  if [ -s "$zsh_err" ]; then
    cat "$zsh_err" >&2
    fail "対話 zsh の起動で標準エラー出力が出た"
  fi
  echo "ok   対話 zsh"
fi
