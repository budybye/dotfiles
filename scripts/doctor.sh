#!/usr/bin/env bash
# ずれの原因と直し方を 1 行ずつ出す。何も変えない。ずれがあれば失敗する。使い方: make doctor
set -uo pipefail
export LC_ALL=C.UTF-8
repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HOME" || exit 1

bad=0
ng() { bad=$((bad + 1)); echo "NG   $1 → $2"; }
ok() { echo "ok   $1"; }
section() { [ "$bad" -ne "$1" ] || ok "$2"; } # section <見る前の bad> <見たもの>
# JSON を読めないときは「ずれなし」にしない
rows() { # rows <jq の式> <コマンド...>
  local filter="$1" out
  shift
  if out="$("$@" 2>/dev/null)" && out="$(jq -r "$filter" <<<"$out" 2>/dev/null)"; then
    printf '%s' "${out:+$out$'\n'}"
  else
    echo "調べられない"
  fi
}

command -v mise >/dev/null || { ng "mise が無い" "make init"; exit 1; }
command -v jq >/dev/null || { ng "jq が無い" "mise install"; exit 1; }

n=$bad
out="$(mise doctor 2>&1)"; rc=$?
while read -r x; do ng "$x" "mise doctor の説明を読む"; done < <(sed -nE '/problems? found:$/,$ s/^ *[0-9]+\. //p' <<<"$out")
[ "$rc" -eq 0 ] || [ "$bad" -ne "$n" ] || ng "mise doctor が失敗した (終了コード $rc)" "mise doctor の出力を読む"
section "$n" "mise"

n=$bad
while read -r x; do ng "未導入の tool: $x" "mise install"; done < <(rows 'keys[]' mise ls --missing --json)
section "$n" "tool"

n=$bad
while read -r x; do ng "配置: $x" "make apply (詳細は mise dot status --missing)"; done < <(
  rows '(.files + .edits)[] | select(.state != "applied") | "\(.target) が \(.state)"' mise dot status --json)
section "$n" "配置"

n=$bad
while read -r x; do ng "OS の設定: $x" "make apply (詳細は make verify)"; done < <(
  rows '.resources[] | select(.action != "noop" and .action != "run") | "\(.id.kind) \(.id.name) が \(.current)"' mise bootstrap plan --json)
section "$n" "package と OS の設定"

# rev を変えても、sheldon lock をするまで前の版が動き続ける
n=$bad
plugins="${XDG_CONFIG_HOME:-$HOME/.config}/sheldon/plugins.toml"
data="${XDG_DATA_HOME:-$HOME/.local/share}/sheldon"
if command -v sheldon >/dev/null && [ -e "$plugins" ]; then
  [ -s "$data/plugins.lock" ] || ng "sheldon の lock が無い" "sheldon lock"
  while read -r name rev; do
    have="$(git -C "$data/repos/github.com/$name" rev-parse HEAD 2>/dev/null)" || have="無い"
    [ "$have" = "$rev" ] || ng "zsh の plugin $name が ${have:0:8} (指定は ${rev:0:8})" "sheldon lock"
  done < <(awk -F'"' '/^\[/ { g = "" } /^github *=/ { g = $2 } /^rev *=/ && g { print g, $2 }' "$plugins")
  section "$n" "zsh の plugin"
fi

roles="${MISE_ENV:-}" saved="$repo/mise-config/miserc.local.toml"
if [ -z "$roles" ] && [ -e "$saved" ]; then
  if ! roles="$(mise config get env -f "$saved" 2>/dev/null)" || ! roles="$(jq -er 'join(",")' <<<"$roles" 2>/dev/null)"; then
    roles=""; ng "マシンの役割を読めないので、server と rdp を調べていない" "$saved を直す"
  fi
fi
echo "     マシンの役割: ${roles:-なし}"
roles=" ${roles//,/ } "
sudo=""; [ "$(id -u)" -eq 0 ] || sudo="sudo"

if [ "$(uname)" = Linux ] && [[ $roles == *" server "* ]]; then
  n=$bad
  if ! $sudo true; then
    ng "sudo を使えないので、sshd と firewall を調べられない" "sudo を使える利用者で make doctor"
  else
    out="$("$repo/mise-config/tasks/setup/sshd-keys-only" 2>&1)" || ng "${out##*$'\n'}" "直した後に sudo systemctl restart ssh"
    # ufw は LC_ALL より LANGUAGE を優先し、日本語で答える
    if ! out="$($sudo env LC_ALL=C LANGUAGE=C ufw status 2>&1)"; then
      ng "firewall を調べられない: ${out%%$'\n'*}" "make apply (ufw が無ければ入る)"
    elif ! grep -q '^Status: active' <<<"$out"; then
      ng "firewall が動いていない" "make apply"
    fi
  fi
  section "$n" "sshd と firewall"
fi

if [ "$(uname)" = Linux ] && [[ $roles == *" rdp "* ]]; then
  n=$bad
  xrdp=/etc/xrdp/xrdp.ini sesman=/etc/xrdp/sesman.ini
  grep -qx 'security_layer=tls' "$xrdp" 2>/dev/null || ng "xrdp が TLS だけになっていない" "make apply"
  grep -qx 'AllowRootLogin=false' "$sesman" 2>/dev/null || ng "xrdp が root のログインを許す" "make apply"
  if grep -qxE '\[(vnc|neutrinordp)-any\]' "$xrdp" 2>/dev/null; then ng "xrdp に汎用の転送 session がある" "make apply"; fi
  if [ -d /run/systemd/system ]; then
    systemctl is-active -q xrdp || ng "xrdp が動いていない" "sudo systemctl restart xrdp-sesman xrdp"
    stamp="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/xrdp-restart"
    if [ ! -e "$stamp" ] || [ "$xrdp" -nt "$stamp" ] || [ "$sesman" -nt "$stamp" ]; then
      ng "xrdp が前の設定で動いている" "RDP からログアウトして make apply"
    fi
  fi
  section "$n" "xrdp"
fi

[ "$bad" -eq 0 ] || { echo "$bad 件のずれがある" >&2; exit 1; }
