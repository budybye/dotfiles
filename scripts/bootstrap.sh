#!/usr/bin/env bash
# mise 本体を揃え、package、OS の設定、tool、skill を適用する。何度実行してもよい。引数は mise bootstrap に渡す。
# マシンの役割は、初回に MISE_ENV=gui,docker,rdp のように選ぶ。miserc.local.toml に保存され、以後は要らない。
set -euo pipefail
"$(dirname -- "$0")/install-mise.sh"
export PATH="$HOME/.local/bin:$PATH"

# 設定ファイルは chezmoi が置き、tool は final hook で入れる (1 つの失敗で全体を止めないため)
args=(bootstrap -y --skip tools --skip dotfiles)
if [ -n "${MISE_ENV:-}" ]; then args+=(--save-env); else unset MISE_ENV; fi
# 作業場所の mise.toml を混ぜない。mise は package manager の英語の表示を読む
cd "$HOME"
export LC_ALL=C.UTF-8
exec mise "${args[@]}" "$@"
