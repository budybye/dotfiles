#!/usr/bin/env bash
# mise を入れ、~/dotfiles と ~/.config/mise を結び、mise bootstrap を呼ぶ。引数はそのまま渡す。
set -euo pipefail

here="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

# 最小構成の Debian / Ubuntu には curl も無い。root なら apt で補う
if ! command -v curl >/dev/null 2>&1 && [ "$(id -u)" -eq 0 ] && command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq curl ca-certificates git
fi
command -v curl >/dev/null 2>&1 || { echo "curl is required (or run as root on Debian/Ubuntu)." >&2; exit 1; }

"${here}/scripts/install-mise.sh"
export PATH="${HOME}/.local/bin:${PATH}"

link() { # link <実体> <リンク>
  if [ -L "$2" ] && [ ! -e "$2" ]; then rm "$2"; fi # checkout を動かした後に残る、切れたリンク
  if [ -e "$2" ] && [ "$(cd -P -- "$2" && pwd -P)" = "$1" ]; then return; fi
  if [ -e "$2" ]; then
    echo "$2 が既にあります。退避してからやり直してください。" >&2
    exit 1
  fi
  mkdir -p "$(dirname "$2")"
  ln -s "$1" "$2"
}
link "$here" "$HOME/dotfiles"
link "$here/config" "$HOME/.config/mise"

# 推測はしない。違うマシンに鍵の設定や画面を入れるより、足りないほうが直しやすい
if [ -z "${MISE_ENV:-}" ] && [ ! -e "$here/config/miserc.local.toml" ]; then
  roles="$(cd "$here/config" && printf '%s\n' config.*.toml | sed -E 's/^config\.(.*)\.toml$/\1/' | grep -vxE 'linux|macos|windows|local' | paste -sd' ' -)"
  echo "役割が選ばれていないので、CLI だけを入れる。足すときは MISE_ENV=<役割,役割> make init (役割: $roles)" >&2
fi

# リンク先が group 書き込み可だと、ssh が設定を拒否することがある
if [ -f "$here/home/ssh/.ssh/config" ]; then
  chmod go-w "$here/home/ssh/.ssh/config"
fi

# tool は final hook で入れる。初回導入では /etc/skel 由来の .bashrc / .profile 等を置き換える。元の file は mise が退避する
args=(bootstrap -y --force-dotfiles --skip tools)
echo "既にある設定ファイルを置き換えたときは、元の file が ~/.local/state/mise/dotfiles-backups/ に残る"
if [ -n "${MISE_ENV:-}" ]; then args+=(--save-env); fi
# 作業場所の mise.toml を混ぜない。mise は ufw の英語の表示を読むので、locale は C にする
cd "$HOME"
export LC_ALL=C.UTF-8
exec mise "${args[@]}" "$@"
