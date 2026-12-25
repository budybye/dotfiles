# ${ZDOTDIR}/.zlogin はログインシェルで読み込まれる
# 対話シェルでは ${ZDOTDIR}/.zshrc の後、非対話では .zprofile の後に読まれる
# zsh -lc cmd では何も出力しない
[[ -o interactive ]] || return

# fortune cowsay
if command -v fortune > /dev/null 2>&1 && \
  command -v cowsay > /dev/null 2>&1; then
    fortune q | cowsay
fi

# figlet lolcat
if command -v lolcatjs > /dev/null 2>&1 && \
  command -v figlet > /dev/null 2>&1; then
    echo "${USER}" | figlet | lolcatjs
fi
