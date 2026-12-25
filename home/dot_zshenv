# 最初に読み込まれるので${HOME}/.zshenv には最小限の環境変数のみを記述

# SHELL="$(command -v zsh)"
# export SHELL
# chsh -s "${SHELL}" $"(whoami)"

# /bin/zsh へシンボリック作成 sudo 必須？
# if [ ! -f /bin/zsh ] && command -v zsh >/dev/null 2>&1; then
#     sudo ln -sf $(command -v zsh) /bin/zsh
# fi

# ZDOTDIR を設定
if [ -d "${HOME}/.config/zsh" ]; then
  export ZDOTDIR="${ZDOTDIR:-${HOME}/.config/zsh}"
else
  export ZDOTDIR="${HOME}"
fi

# Ubuntu の /etc/zsh/zshrc が compinit するのを止める。
# compinit は自前で2回: .zshrc の `compinit -C`（compdef を早く使えるようにする）と、
# sheldon の zsh-defer compinit（fpath が出そろった後に補完定義を取り込む）
skip_global_compinit=1

# ${HOME}/.zshenv は全ての zsh で読まれるので ${ZDOTDIR} を指定する
# 読み込み順（login + interactive の場合）:
# ${ZDOTDIR}/.zprofile -> .profile から環境変数と PATH を設定（非対話 login はここまで。mise は shims で足り、.zshrc は読まない）
# ${ZDOTDIR}/.zshrc -> 対話シェルの設定。対話シェル専用で、最後に .functions（alias・関数）を読み込む。.aliases は bash 用で zsh は読まない
# ${ZDOTDIR}/.zlogin -> 対話のログインシェルで、最後に表示（fortune / figlet）を出す
# ${ZDOTDIR}/.zlogout -> ログアウト時に読み込まれる

# PATHを設定
typeset -U PATH path
path=(
  ${path}
  ${HOME}/.local/bin(N-/)
  /opt/homebrew/bin(N-/)
  /opt/homebrew/sbin(N-/)
  /usr/bin
  /usr/sbin
  /bin
  /sbin
  /usr/local/bin(N-/)
  /usr/local/sbin(N-/)
  /Library/Apple/usr/bin(N-/)
)