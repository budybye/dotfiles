# 対話シェルと、非対話の login シェル（bash -lc。.bash_profile 経由）の両方で読み込まれる
# 非対話シェル（AI エージェント等）には alias・関数（curl ラッパー等）・プロンプト・hook を入れず、
# 本物のコマンドを見せる。mise は .profile が PATH に入れた shims で足りる
# （`mise activate` は config.toml の enter hook が stdout にバナーを出すので非対話では呼ばない）
case $- in
  *i*) ;;
  *) return 0 ;;
esac

# Source global definitions
if [ -f /etc/bashrc ]; then
  . /etc/bashrc
fi

# プロンプトの設定
PS1='\[\e[32m\]\u@\h\[\e[m\]:\[\e[34m\]\w\[\e[m\] \$ '

# # cdコマンド実行後に自動でlsを実行する
# cd() {
#     builtin cd "${@}" && ls -la
# }

# # bash 5.2 以上で autocd を有効にする
# if [ "${BASH_VERSINFO[0]}" -gt 5 ] || \
#    { [ "${BASH_VERSINFO[0]}" -eq 5 ] && [ "${BASH_VERSINFO[1]}" -ge 2 ]; }; then
#     shopt -s autocd
# fi

# homebrew
if command -v brew > /dev/null 2>&1; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# direnv
if command -v direnv > /dev/null 2>&1; then
    eval "$(direnv hook bash)"
fi

# sheldon は plugins.toml が zsh 専用のため bash では呼ばない
# bash 用プラグインが必要になった場合は plugins.bash.toml を作成して
# if command -v sheldon > /dev/null 2>&1; then
#     eval "$(sheldon --profile bash source)"
# fi

if command -v fzf > /dev/null 2>&1; then
    eval "$(fzf --bash)"
fi

# starship
if command -v starship > /dev/null 2>&1; then
    eval "$(starship init bash)"
fi

if command -v zoxide > /dev/null 2>&1; then
    eval "$(zoxide init bash --hook prompt)"
fi

# thefuck
if command -v thefuck > /dev/null 2>&1; then
    eval "$(thefuck --alias)"
fi

# if command -v taskctl > /dev/null 2>&1; then
#     . <(taskctl completion bash)
# fi

if command -v omp > /dev/null 2>&1; then
    eval "$(omp completions bash)"
fi

# mise
if command -v mise > /dev/null 2>&1; then
    eval "$(mise activate bash)"
fi

# 補完の設定。macOS は Homebrew の bash-completion
for _path in /etc/bash_completion /opt/homebrew/etc/bash_completion; do
    # shellcheck disable=SC1090
    if [ -f "${_path}" ]; then . "${_path}"; break; fi
done
unset _path

# aliasファイルの読み込み
if [ -f "${HOME}/.aliases" ]; then
    . "${HOME}/.aliases"
fi
