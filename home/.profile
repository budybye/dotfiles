# bash でも zsh でも読み込むので UNIX 互換性を保つ
# 例 command -v curl >/dev/null 2>&1; or [ -f "${HOME}/.ssh/id_rsa" ];
# $VAR, ${VAR}, "${VAR}" は変数
# 変数展開するのに "${VAR}" で統一する
# "${VAR:-var}" は VAR が未設定・空のときの予備設定
# 全体的にXDG BASED_DIRECTORYに設定する
# export は環境変数

# AI エージェントはコマンドのたびにこの file を読む。外部コマンドは 1 回 1〜5 ms かかるので、無い時だけ動かす
_dir() {
  for _path in "$@"; do
    [ -d "${_path}" ] || mkdir -p "${_path}"
  done
}
_file() {
  for _path in "$@"; do
    [ -e "${_path}" ] || touch "${_path}"
  done
}

# OS ホスト名 CPU の順
_uname="$(uname -snm)"
_os="${_uname%% *}"
ARCH="${_uname##* }"
_uname="${_uname#* }"
export HOSTNAME="${_uname%% *}"
if command -v dpkg >/dev/null 2>&1; then
  ARCH="$(dpkg --print-architecture)"
fi
export ARCH

# 非 XDG標準だがよく使われるし 使ってる PATH
_dir "${HOME}/.local/bin" "${HOME}/Public"
chmod 755 "${HOME}/.local/bin" "${HOME}/Public"
export XDG_BIN_HOME="${HOME}/.local/bin"

# パスを再設定 — mise shims 等を足し、非インタラクティブシェル（AI エージェント含む）でもツールを使えるようにする
# 後段で bun / go / cargo / java を先頭に前置するので shims は先頭にならない（zsh は zprofile で並べ直す）
export PATH="${HOME}/.local/share/mise/shims:${HOME}/.local/bin:${HOME}/.local/share/cargo/bin:${HOME}/.local/share/go/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:${PATH}"

# XDG DIRECTORY を作成して権限を700に設定
_dir \
  "${HOME}/.config" \
  "${HOME}/.local/share" \
  "${HOME}/.local/state" \
  "${HOME}/.cache"
_private="${HOME}/.config"
if [ -d "${HOME}/.ssh" ]; then
  _private="${HOME}/.ssh"
fi
chmod 700 \
  "${_private}" \
  "${HOME}/.config" \
  "${HOME}/.local/share" \
  "${HOME}/.local/state" \
  "${HOME}/.cache"
unset _private

_file "${HOME}/.config/user-dirs.dirs"

# XDG DIRECTORY
export XDG_CONFIG_HOME="${HOME}/.config"
export XDG_DATA_HOME="${HOME}/.local/share"
export XDG_STATE_HOME="${HOME}/.local/state"
export XDG_CACHE_HOME="${HOME}/.cache"

export XDG_DATA_DIRS="${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
export XDG_CONFIG_DIRS="${XDG_CONFIG_DIRS:-/etc/xdg}"

if [ -d /run/user ]; then
  XDG_RUNTIME_DIR_CANDIDATE="/run/user/$(id -u)"
  if [ -d "${XDG_RUNTIME_DIR_CANDIDATE}" ]; then
    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR_CANDIDATE}"
  fi
  unset XDG_RUNTIME_DIR_CANDIDATE
fi

_dir \
  "${HOME}/Desktop" \
  "${HOME}/Downloads" \
  "${HOME}/Documents" \
  "${HOME}/Music" \
  "${HOME}/Movies" \
  "${HOME}/Pictures" \
  "${HOME}/Projects" \
  "${HOME}/Templates"

export XDG_DESKTOP_DIR="${HOME}/Desktop"
export XDG_DOWNLOAD_DIR="${HOME}/Downloads"
export XDG_DOCUMENTS_DIR="${HOME}/Documents"
export XDG_MUSIC_DIR="${HOME}/Music"
export XDG_VIDEOS_DIR="${HOME}/Movies"
export XDG_PUBLICSHARE_DIR="${HOME}/Public"
export XDG_PICTURES_DIR="${HOME}/Pictures"
export XDG_PROJECTS_DIR="${HOME}/Projects"
export XDG_TEMPLATES_DIR="${HOME}/Templates"

# 地域設定
export TZ="Asia/Tokyo"
# LC_ALL は書かない。locale が無いマシンで毎回警告が出て、コマンドごとに LANG を変えることもできなくなる
export LANG="ja_JP.UTF-8"

# TERMINFO は端末が渡すので上書きしない。TERM は、このマシンが知らない端末 (SSH 先など) の時だけ替える
_dir "${XDG_DATA_HOME}/terminfo"
export TERMINFO_DIRS="${XDG_DATA_HOME}/terminfo:${TERMINFO_DIRS:-/usr/share/terminfo}"
case "${TERM:-}" in
  "" | dumb | xterm-256color) ;;
  *) infocmp "${TERM}" > /dev/null 2>&1 || export TERM="xterm-256color" ;;
esac

_dir "${XDG_STATE_HOME}/less" "${XDG_STATE_HOME}/zsh"
_file "${XDG_STATE_HOME}/less/history"
export LESSHISTFILE="${XDG_STATE_HOME}/less/history"

# if [ -d "/tmp" ]; then
  # export TMPDIR="/tmp"
  # chmod 1777 "/tmp"
# fi

if [ -f "${XDG_RUNTIME_DIR}/Xauthority" ]; then
  export XAUTHORITY="${XDG_RUNTIME_DIR}/Xauthority"
fi

if [ "${_os}" = "Linux" ]; then
  _dir \
    "${XDG_DATA_HOME}/Trash" \
    "${XDG_DATA_HOME}/fonts" \
    "${XDG_DATA_HOME}/backgrounds" \
    "${XDG_DATA_HOME}/themes" \
    "${XDG_DATA_HOME}/icons"
fi

if [ "${_os}" = "Darwin" ]; then
  _dir "${XDG_DATA_HOME}/trash"
fi

# よく使うディレクトリを作成
_dir \
  "${HOME}/Applications" \
  "${HOME}/Developer/docs"

# デフォルトのエディタを設定
if command -v zed >/dev/null 2>&1; then
  export EDITOR="zed --wait"
elif command -v micro >/dev/null 2>&1; then
  export EDITOR="micro"
else
  export EDITOR="${EDITOR:-vi}"
fi

if command -v brave-browser >/dev/null 2>&1; then
  export BROWSER="brave-browser"
elif command -v zen >/dev/null 2>&1; then
  export BROWSER="zen"
elif command -v w3m >/dev/null 2>&1; then
  export BROWSER="w3m"
elif command -v chromium >/dev/null 2>&1; then
  export BROWSER="chromium"
fi

if command -v brew >/dev/null 2>&1; then
  export HOMEBREW_PREFIX="/opt/homebrew"
  export HOMEBREW_NO_AUTO_UPDATE=1
  export HOMEBREW_NO_INSTALL_CLEANUP=1
  export HOMEBREW_NO_ENV_HINTS=1
  export HOMEBREW_REQUIRE_TAP_TRUST=0
  export HOMEBREW_FORBIDDEN_FORMULAE="npm pnpm bun python python3 pip uv rust cargo go"
fi

if command -v mise >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/mise"
  export MISE_INSTALL_PATH="${HOME}/.local/bin/mise"
  export MISE_CONFIG_DIR="${XDG_CONFIG_HOME}/mise"
  export MISE_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/mise"
  # touch "${MISE_CONFIG_DIR}/shorthands.toml"
  # export MISE_SHORTHANDS_FILE="${MISE_CONFIG_DIR}/shorthands.toml"
fi

# mise 経由などで PATH に無くても、移行済みデータがあれば設定する
if command -v codex >/dev/null 2>&1 || [ -f "${XDG_CONFIG_HOME}/codex/config.toml" ]; then
  _dir "${XDG_CONFIG_HOME}/codex"
  export CODEX_HOME="${XDG_CONFIG_HOME}/codex"
  export CODEX_CONFIG_DIR="${XDG_CONFIG_HOME}/codex"
fi

if command -v pi >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/pi/agent"
  export PI_CODING_AGENT_DIR="${XDG_CONFIG_HOME}/pi/agent"
  export PI_TELEMETRY=false
fi

if command -v omp >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/omp/profiles/god/agent"
  export PI_CONFIG_DIR=".config/omp" #default は ~/.omp XDGに ~/.config/omp 
  export OMP_PROFILE="god" # PI_CODING_AGENT_DIR を無視する為に
  export PI_NATIVES_DIR="${XDG_CONFIG_HOME}/omp/profiles/god/natives" # ネイティブアドオンの置き場 (default は ~/.omp/natives 固定)
fi

if command -v docker >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/docker"
  export DOCKER_CONFIG="${XDG_CONFIG_HOME}/docker"

  _dir "${XDG_DATA_HOME}/docker/machine"
  export MACHINE_STORAGE_PATH="${XDG_DATA_HOME}/docker/machine"

  if [ -S "${HOME}/.orbstack/run/docker.sock" ]; then
    export DOCKER_HOST="unix://${HOME}/.orbstack/run/docker.sock"
    export DOCKER_CONTEXT="orbstack"

  elif [ -S /var/run/docker.sock ]; then
    export DOCKER_HOST="unix:///var/run/docker.sock"
    export DOCKER_CONTEXT="default"

  elif [ -S "${HOME}/.docker/run/docker.sock" ]; then
    export DOCKER_HOST="unix://${HOME}/.docker/run/docker.sock"
    export DOCKER_CONTEXT="desktop-linux"
  fi

elif command -v podman >/dev/null 2>&1; then
  PODMAN_SOCKET="$(podman machine inspect --format '{{ .ConnectionInfo.SocketPath }}')"
  export DOCKER_HOST="unix://${PODMAN_SOCKET}"
  export DOCKER_CONTEXT="podman-machine-default"
  export DOCKER_BUILDKIT=0
fi

if command -v orb >/dev/null 2>&1; then
  # macOS 側 OrbStack の init。Linux machine には無く、zsh は存在しない file の source で shell ごと終了する(zsh -lc が exit 1)ため存在確認する
  if [ -f "${HOME}/.orbstack/shell/init.zsh" ]; then
    . "${HOME}/.orbstack/shell/init.zsh" 2>/dev/null || :
  fi
  # docker context use orbstack >/dev/null 2>&1
fi

if command -v kubectl >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/kube" "${XDG_CACHE_HOME}/kube"
  export KUBECONFIG="${XDG_CONFIG_HOME}/kube/config"
  # OrbStack(GUI) は環境変数を継承せず ~/.kube/config へ書くため併記する
  if [ -f "${HOME}/.kube/config" ]; then
    export KUBECONFIG="${KUBECONFIG}:${HOME}/.kube/config"
  fi
  export KUBECACHEDIR="${XDG_CACHE_HOME}/kube"
fi

if command -v minikube >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/minikube"
  export MINIKUBE_HOME="${XDG_DATA_HOME}/minikube"
fi

if command -v npm >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/npm/config"
  _file "${XDG_CONFIG_HOME}/npm/config/npm-init.js"
  _file "${XDG_CONFIG_HOME}/npm/npmrc"
  export NPM_CONFIG_USERCONFIG="${XDG_CONFIG_HOME}/npm/npmrc"
  _dir \
    "${XDG_CACHE_HOME}/npm" \
    "${XDG_DATA_HOME}/npm" \
    "${XDG_DATA_HOME}/node"
  _file "${XDG_DATA_HOME}/node/node_repl_history"
  export NODE_REPL_HISTORY="${XDG_DATA_HOME}/node/node_repl_history"
fi

if command -v pnpm >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/pnpm"
  export PNPM_HOME="${XDG_DATA_HOME}/pnpm"
  _dir "${XDG_DATA_HOME}/pnpm-store"
fi

if command -v bun >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/bun"
  export BUN_INSTALL="${XDG_DATA_HOME}/bun"
  export PATH="${BUN_INSTALL}/bin:${PATH}"
fi

if command -v mkcert >/dev/null 2>&1; then
  # mkcert -CAROOT は起動に 0.1 秒かかるので呼ばない。mkcert も XDG_DATA_HOME から同じ場所を決める
  _mkcert_root="${CAROOT:-${XDG_DATA_HOME}/mkcert}"
  if [ -f "${_mkcert_root}/rootCA.pem" ]; then
    NODE_EXTRA_CA_CERTS="${_mkcert_root}/rootCA.pem"
    export NODE_EXTRA_CA_CERTS
  fi
  unset _mkcert_root
fi

if command -v gpg >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/gnupg"
  # gpg は homedir が 700 でないと警告する（既存ディレクトリにも適用する）
  chmod 700 "${XDG_DATA_HOME}/gnupg"
  export GNUPGHOME="${XDG_DATA_HOME}/gnupg"
fi

if command -v go >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/go" "${XDG_CACHE_HOME}/go/mod"
  export GOPATH="${XDG_DATA_HOME}/go"
  export GOMODCACHE="${XDG_CACHE_HOME}/go/mod"
  export GOCACHE="${XDG_CACHE_HOME}/go/go-build"
  export PATH="${GOPATH}/bin:${PATH}"
fi

# Rust toolchain は mise (core:rust) が管理。ホームは XDG に固定して
# ~/.cargo / ~/.rustup と混ぜない（mise settings rust.cargo_home / rust.rustup_home と一致）。
_dir "${XDG_DATA_HOME}/cargo" "${XDG_DATA_HOME}/rustup"
export CARGO_HOME="${XDG_DATA_HOME}/cargo"
export RUSTUP_HOME="${XDG_DATA_HOME}/rustup"
# cargo install / cargo-binstall のバイナリ用（rustc 本体は mise activate/shims）
export PATH="${CARGO_HOME}/bin:${PATH}"

if command -v gem >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/gem" "${XDG_CACHE_HOME}/gem"
  export GEM_HOME="${XDG_DATA_HOME}/gem"
  export GEM_SPEC_CACHE="${XDG_CACHE_HOME}/gem"
fi

if command -v python3 >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/python" "${XDG_CACHE_HOME}/python" "${XDG_CONFIG_HOME}/python" "${XDG_STATE_HOME}/python"
  export PYTHONUSERBASE="${XDG_DATA_HOME}/python"
  export PYTHON_HISTORY="${XDG_STATE_HOME}/python/history"
  export PYTHONPYCACHEPREFIX="${XDG_CACHE_HOME}/python"
fi

if command -v pipx >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/pipx/venvs"
  export PIPX_HOME="${XDG_DATA_HOME}/pipx"
  export PIPX_HOME_ALLOW_SPACE=true
fi

if command -v poetry >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/poetry" "${XDG_CACHE_HOME}/poetry"
  export POETRY_HOME="${XDG_CONFIG_HOME}/poetry"
  export POETRY_CACHE="${XDG_CACHE_HOME}/poetry"
  export POETRY_VIRTUALENVS_IN_PROJECT=true
fi

if command -v jupyter >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/jupyter"
  export JUPYTER_CONFIG_DIR="${XDG_CONFIG_HOME}/jupyter"
  export IPYTHONDIR="${XDG_CONFIG_HOME}/jupyter"
fi

if command -v java >/dev/null 2>&1; then
  # macOSの場合
  if [ -z "${JAVA_HOME}" ] && [ "${_os}" = "Darwin" ]; then
    # JAVA_HOMEが未設定の場合のみ実行
    _JAVA_HOME_CANDIDATE="$(/usr/libexec/java_home 2>/dev/null)"
    if [ -n "${_JAVA_HOME_CANDIDATE}" ]; then
      export JAVA_HOME="${_JAVA_HOME_CANDIDATE}"
    fi
  # Linuxの場合
  elif [ -z "${JAVA_HOME}" ] && [ -d "/usr/lib/jvm" ]; then
    # JAVA_HOMEが未設定の場合のみ実行
    _JAVA_HOME_CANDIDATE="$(readlink -f /usr/lib/jvm/java-*-openjdk-* 2>/dev/null)"
    if [ -n "${_JAVA_HOME_CANDIDATE}" ]; then
      export JAVA_HOME="${_JAVA_HOME_CANDIDATE}"
    fi
  fi

  # PATHへの追加もJAVA_HOMEが設定されている場合のみ行う
  if [ -n "${JAVA_HOME}" ]; then
    export PATH="${JAVA_HOME}/bin:${PATH}"
  fi
  _dir "${XDG_CONFIG_HOME}/java"
  # _JAVA_OPTIONS もJAVA_HOMEが有効な場合のみ設定する
  if [ -n "${JAVA_HOME}" ]; then
    export _JAVA_OPTIONS="-Djava.util.prefs.userRoot=${XDG_CONFIG_HOME}/java"
  fi
fi

if command -v mvn >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/maven"
  export MAVEN_CONFIG="${XDG_CONFIG_HOME}/maven"
  _dir "${XDG_DATA_HOME}/maven/repository"
  export MAVEN_OPTS="-Dmaven.repo.local=${XDG_DATA_HOME}/maven/repository"
  # 設定ファイルが存在する場合はMVN引数に設定（mvn は起動しない）
  if [ -f "${MAVEN_CONFIG}/settings.xml" ]; then
    export MAVEN_ARGS="--settings ${XDG_CONFIG_HOME}/maven/settings.xml"
  fi
fi

if command -v psql >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/pg" "${XDG_CACHE_HOME}/pg"
  export PSQLRC="${XDG_CONFIG_HOME}/pg/psqlrc"
  export PGPASSFILE="${XDG_CONFIG_HOME}/pg/pgpass"
  export PGSERVICEFILE="${XDG_CONFIG_HOME}/pg/pg_service.conf"
  export PSQL_HISTORY="${XDG_CACHE_HOME}/pg/psql_history"
fi

if command -v redis-cli >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/redis" "${XDG_DATA_HOME}/redis"
  export REDISCLI_HISTFILE="${XDG_DATA_HOME}/redis/rediscli_history"
  export REDISCLI_RCFILE="${XDG_CONFIG_HOME}/redis/redisclirc"
fi

if command -v wine >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/wineprefixes"
  export WINEPREFIX="${XDG_DATA_HOME}/wineprefixes/default"
fi

# if command -v android >/dev/null 2>&1; then
#     export ANDROID_HOME="${HOME}/Library/Android/sdk"
#     mkdir -p "${XDG_CONFIG_HOME}/android"
#     export ANDROID_USER_HOME="${XDG_CONFIG_HOME}/android"
#     export PATH="${ANDROID_HOME}/bin:${PATH}"
# fi

if command -v spacemacs >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/spacemacs"
  export SPACEMACSDIR="${XDG_CONFIG_HOME}/spacemacs"
  if [ -f "${HOME}/.spacemacs" ]; then
    mv "${HOME}/.spacemacs" "${SPACEMACSDIR}/init.el"
  fi
fi

if command -v starship >/dev/null 2>&1; then
  _dir "${XDG_CACHE_HOME}/starship" "${XDG_CONFIG_HOME}/starship"
  export STARSHIP_CONFIG="${XDG_CONFIG_HOME}/starship/starship.toml"
  export STARSHIP_CACHE="${XDG_CACHE_HOME}/starship"
fi

# zsh-z は command -v では検出できない（alias を定義するプラグイン）ため無条件に設定する
_file "${XDG_DATA_HOME}/z"
export _Z_DATA="${XDG_DATA_HOME}/z"

# enhancd は sheldon プラグインで command -v に出ない
if [ -d "${XDG_DATA_HOME}/sheldon/repos/github.com/b4b4r07/enhancd" ]; then
  _dir "${XDG_STATE_HOME}/enhancd"
  export ENHANCD_DIR="${XDG_STATE_HOME}/enhancd"
fi

if command -v fzf >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/fzf"
fi

if command -v rg >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/ripgrep"
  export RIPGREP_CONFIG_PATH="${XDG_CONFIG_HOME}/ripgrep/config"
fi

if command -v tldr >/dev/null 2>&1; then
  _dir "${XDG_CACHE_HOME}/tldr"
  export TLDR_CACHE_DIR="${XDG_CACHE_HOME}/tldr"
fi

if command -v ffmpeg >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/ffmpeg"
  export FFMPEG_DATADIR="${XDG_DATA_HOME}/ffmpeg"
fi

if command -v conan >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/conan"
  export CONAN_HOME="${XDG_CONFIG_HOME}/conan"
fi

if command -v curl >/dev/null 2>&1; then
  if [ -f "${HOME}/.curlrc" ]; then
    mv "${HOME}/.curlrc" "${XDG_CONFIG_HOME}/.curlrc"
  fi
fi

if command -v ghq >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/ghq"
  export GHQ_ROOT="${XDG_DATA_HOME}/ghq"
fi

if command -v sampler >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/sampler"
  _file "${XDG_CONFIG_HOME}/sampler/config.yaml"
  alias sampler='sampler --config "${XDG_CONFIG_HOME}"/sampler/config.yaml'
fi

if command -v aws >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/aws"
  _file "${XDG_CONFIG_HOME}/aws/credentials"
  export AWS_SHARED_CREDENTIALS_FILE="${XDG_CONFIG_HOME}/aws/credentials"
  _file "${XDG_CONFIG_HOME}/aws/config"
  export AWS_CONFIG_FILE="${XDG_CONFIG_HOME}/aws/config"
fi

if command -v vp >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/vite-plus"
  export VITE_PLUS_HOME="${XDG_CONFIG_HOME}/vite-plus"
fi

if command -v discord >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/discord"
  export DISCORD_USER_DATA_DIR="${XDG_DATA_HOME}/discord"
fi

if command -v opensrc >/dev/null 2>&1; then
  _dir "${XDG_DATA_HOME}/opensrc"
  export OPENSRC_HOME="${XDG_DATA_HOME}/opensrc"
fi

if command -v w3m >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/w3m"
  export W3M_DIR="${XDG_CONFIG_HOME}/w3m"
fi

# agent-browser: config を XDG 配下に移動。target/session ファイルは ~/.agent-browser 固定
# skills は npm パッケージ同梱の skill-data/ を使う（AGENT_BROWSER_SKILLS_DIR で上書きしない）
if command -v agent-browser >/dev/null 2>&1; then
  _dir "${XDG_CONFIG_HOME}/agent-browser"
  # config.json が無いと agent-browser は全コマンドを exit 1 で終える
  if [ -f "${XDG_CONFIG_HOME}/agent-browser/config.json" ]; then
    export AGENT_BROWSER_CONFIG="${XDG_CONFIG_HOME}/agent-browser/config.json"
  fi
fi

unset _uname _os _path
unset -f _dir _file
