# 対話シェル専用。非対話シェル（zsh -lc cmd 等）には alias・関数・hook を入れない
# 非対話 login の PATH 初期化は .zprofile が行う（.zshrc は読まない。mise は .profile の shims）
# 万一非対話で読まれても何も定義しないよう guard を置く
[[ -o interactive ]] || return

# ${ZDOTDIR}/.zshrc は .zprofile の後に対話シェルで読み込まれる
# ${ZDOTDIR}/.functions を最後に読み込む

# .zprofile が読まれない non_login シェル用に
# 必要な環境変数を .profile から取得する
if [ -z "$XDG_CONFIG_HOME" ] && [ -f "${HOME}/.profile" ]; then
  emulate sh -c "source ${HOME}/.profile"
fi

# history 履歴ファイルのパスを設定
if [ -d "${HOME}/.local/state/zsh" ]; then
  HISTFILE="${HOME}/.local/state/zsh/zsh_history"
else
  HISTFILE="${HOME}/.zsh_history"
fi

HISTSIZE=123456
SAVEHIST=123456
export HIST_STAMPS="yyyy-mm-dd"
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="#123"
export ZSH_DISABLE_COMPFIX=true
export ZLE_REMOVE_SUFFIX_CHARS=$''

setopt share_history        # 履歴を他のシェルとリアルタイム共有する
setopt inc_append_history   # 実行時に履歴をファイルにに追加していく
setopt hist_verify          # ヒストリを呼び出してから実行する間に一旦編集可能
setopt hist_expand          # 補完時にヒストリを自動的に展開
setopt hist_ignore_space    # スペースで始まるコマンドは履歴に記録しない
setopt hist_ignore_all_dups # 重複を記録しない
setopt auto_param_keys      # 環境変数を補完
setopt auto_cd              # パスを直接入力してもcdする
setopt auto_pushd           # cd - [tab]で過去のディレクトリに飛べる
setopt auto_param_slash     # 自動スラッシュ補完
setopt no_beep              # ビープ音を鳴らさない
setopt no_flow_control      # ctrl+s, ctrl+q を無効にする
setopt no_nomatch           # glob にマッチしなくてもエラーにしない（curl の URL の ? など）
setopt correct              # 入力間違えしていたら、候補を出す。yで選択
setopt mark_dirs            # match directory as append slash
setopt list_types           # autocomplete list is render file mark
setopt print_eight_bit      # enable utf-8
setopt pushd_ignore_dups    # 重複したディレクトリを無視
setopt prompt_subst         # prompt内で変数を参照する
setopt extended_glob        # 拡張 glob（^ ~ #）を有効にする

# 色
autoload -Uz colors && colors

# キャッシュディレクトリの安全な作成
[ ! -d "${HOME}/.cache/zsh" ] && install -d -m 755 "${HOME}/.cache/zsh"
zstyle ':completion:*' cache-path "${HOME}/.cache/zsh/zcompcache"
zstyle ':completion:*' use-cache on

## 小文字の入力が大文字にもマッチする（片方向）
zstyle ':completion:*' matcher-list 'm:{:a-z:}={:A-Z:}'

## 補完方法毎にグループ化する。
zstyle ':completion:*' format '%B%F{blue}%d%f%b'
zstyle ':completion:*' group-name ''

# 補完侯補をメニューから選択する
# select=2: 補完候補を一覧から選択する。補完候補が2つ以上なければすぐに補完する
zstyle ':completion:*:default' menu select=2

# 補完時にコマンドのハッシュを毎回更新する
zstyle ':completion:*' rehash 1

# compdef を使う eval（sheldon 等）より前に compinit を読み込む
# uv / omp などの補完ファイル（_zsh_refresh_completion が作る）。compinit より前に fpath へ入れる
fpath=("${XDG_CACHE_HOME:-$HOME/.cache}/zsh/completions" $fpath)
autoload -Uz compinit
compinit -C -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-${ZSH_VERSION}"

# cdした後に自動でlsする
chpwd() {
  ls -la
}

# tar.gz 圧縮時に .DS_Store を除外する
tgz() {
  env COPYFILE_DISABLE=1 tar zcvf "$1" --exclude=".DS_Store" "${@:2}"
}

# tool の init スクリプトを $XDG_CACHE_HOME/zsh/init/ にキャッシュして source する。
# `eval "$(tool init zsh)"` は 1 回 0.1〜0.2 秒の外部コマンドで、起動の大半を占めていた。
# 出力が PATH や設定ファイルを含むもの（mise activate / sheldon source）には使わない。
# mise dot apply の後は post-dotfiles hook が消す。失敗したら直接 eval に戻す
#
# 作り直す条件（_zsh_init_stale）: 実行ファイルが新しい、または mise の installs に新しい版が入った。
# （~/.local/bin の tool は mise へのリンクで、実行ファイルの mtime では版の更新を見分けられない）
_zsh_init_stale() {
  # 全 install の mtime の走査は、シェルごとに 1 回だけ（約 10 ミリ秒）
  if (( ! $+_zsh_init_newest )); then
    local -a newest=( ${MISE_DATA_DIR:-$HOME/.local/share/mise}/installs/*/*(Nom[1]) )
    typeset -g _zsh_init_newest=${newest[1]}
  fi
  [[ ! -s $1 || $2 -nt $1 || ( -n $_zsh_init_newest && $_zsh_init_newest -nt $1 ) ]]
}

_zsh_cached_eval() {
  local name=$1 bin=${commands[$2]:A}
  [[ -n $bin ]] || return 1
  local dir=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/init
  local file=$dir/$name.${bin//\//%}.zsh
  if _zsh_init_stale $file $bin; then
    mkdir -p "$dir"
    rm -f "$dir"/$name.*.zsh(N)
    if ! "${@:2}" > "$file.tmp" 2>/dev/null || [[ ! -s $file.tmp ]]; then
      rm -f "$file.tmp"
      eval "$("${@:2}")"
      return
    fi
    mv "$file.tmp" "$file"
  fi
  source "$file"
}

# 補完スクリプトを fpath のファイル（_<command>）として保存する。起動時には何も実行せず、
# 補完が必要になったときに compinit が読む。更新は最初のプロンプトの後（zsh-defer）に行い、
# 新しい版は次のシェルから効く。$1=ファイル名 $2=command 残り=生成コマンド
_zsh_refresh_completion() {
  local bin=${commands[$2]:A}
  [[ -n $bin ]] || return 0
  local dir=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/completions
  _zsh_init_stale $dir/$1 $bin || return 0
  mkdir -p "$dir"
  if "${@:3}" > "$dir/$1.tmp" 2>/dev/null && [[ -s $dir/$1.tmp ]]; then
    mv "$dir/$1.tmp" "$dir/$1"
  else
    rm -f "$dir/$1.tmp"
  fi
}

# homebrew（出力は ${PATH+:$PATH} 形式で現在の PATH を保つためキャッシュできる）
if command -v brew > /dev/null 2>&1; then
  _zsh_cached_eval brew brew shellenv
fi

# direnv
if command -v direnv > /dev/null 2>&1; then
  _zsh_cached_eval direnv direnv hook zsh
fi

# starship
if command -v starship > /dev/null 2>&1; then
  _zsh_cached_eval starship starship init zsh
fi

# zoxide の init は sheldon/plugins.toml で遅延評価する

# atuin
if command -v atuin > /dev/null 2>&1; then
  # atuin の init は sheldon/plugins.toml で遅延評価する（vim-mode・fzf より前に評価する順序を保つ）
  # fzf の key-bindings.zsh は FZF_CTRL_R_COMMAND が空なら Ctrl-R を張らない。Ctrl-R は atuin に任せる
  # （Ctrl-T / Alt-C は fzf のまま）。vim-mode 後の張り直しは sheldon/plugins.toml の atuin-keys
  export FZF_CTRL_R_COMMAND=
fi

# sheldon（PATH に git-open 等を追加）
if command -v sheldon > /dev/null 2>&1; then
  eval "$(sheldon source)"
fi

# 最初のプロンプトの後に実行する補助（zsh-defer が無ければその場で実行）
_zsh_later() { if (( $+functions[zsh-defer] )); then zsh-defer "$@"; else "$@"; fi }

# thefuck（Python 起動が毎回 0.2〜0.9 秒かかるため、キャッシュしつつ遅延評価する）
if command -v thefuck >/dev/null 2>&1; then
  _zsh_later _zsh_cached_eval thefuck thefuck --alias
fi

# mise / uv / omp / cf の補完は fpath のファイルにして、最初のプロンプトの後に更新する
_zsh_later _zsh_refresh_completion _mise mise mise completion zsh
_zsh_later _zsh_refresh_completion _uv uv uv generate-shell-completion zsh
_zsh_later _zsh_refresh_completion _omp omp omp completions zsh
_zsh_later _zsh_refresh_completion _cf cf cf complete zsh

# Vite+ bin (https://viteplus.dev) — PATH 先頭に prepend する。
# ~/.config/vite-plus/env の POSIX 文字列展開は、PATH が長い zsh で 2〜7 秒かかるため
# path 配列操作と vp() ラッパーを直接定義する
if [ -d "${HOME}/.config/vite-plus/bin" ]; then
  typeset -U path
  path=("${HOME}/.config/vite-plus/bin" $path)
  vp() {
    if [ "$1" = "env" ] && [ "$2" = "use" ]; then
      case " $* " in *" -h "*|*" --help "*) command vp "$@"; return ;; esac
      local __vp_out
      __vp_out="$(VITE_PLUS_ENV_USE_EVAL_ENABLE=1 command vp "$@")" || return $?
      eval "$__vp_out"
    else
      command vp "$@"
    fi
  }
fi

# mise — 他の PATH 変更より後に activate（doctor: tool paths first）
# --shims だと install path より shims が先になり doctor が警告するため通常 activate を使う
if command -v mise > /dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

# functionsファイルの読み込み
if [ -f "${ZDOTDIR}/.functions" ]; then
  . "${ZDOTDIR}/.functions"
fi

