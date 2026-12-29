#!/usr/bin/env bash

set -eu

# chezmoi がインストールされていない場合はインストール
if [ ! "$(command -v chezmoi)" ]; then
  BIN="${HOME}/.local/bin"
  CHEZMOI="${BIN}/chezmoi"
  # 最小構成の Debian / Ubuntu には curl も wget も無い。root なら apt で補う
  if [ ! "$(command -v curl)" ] && [ ! "$(command -v wget)" ] && [ "$(id -u)" -eq 0 ] && command -v apt-get >/dev/null 2>&1; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq curl ca-certificates
  fi
  # curl か wget がインストールされている場合は chezmoi をインストール
  if [ "$(command -v curl)" ]; then
    sh -c "$(curl -fsLS https://get.chezmoi.io)" -- -b "${BIN}"
  elif [ "$(command -v wget)" ]; then
    sh -c "$(wget -qO- https://get.chezmoi.io)" -- -b "${BIN}"
  else
    echo "To install chezmoi, you must have curl or wget installed (or run as root on Debian/Ubuntu)." >&2
    exit 1
  fi
  # $PATH に ~/.local/bin がなければ追加
  if ! echo "${PATH}" | grep -q "${BIN}"; then
    export PATH="${BIN}:${PATH}"
  fi
else
  CHEZMOI=chezmoi
fi

# POSIX way to get script's dir: https://stackoverflow.com/a/29834779/12156188
SCRIPT_DIR="$(cd -P -- "$(dirname -- "$(command -v -- "$0")")" && pwd -P)"
DOTFILES_DIR="${HOME}/dotfiles"

# 古い chezmoi は .chezmoiversion を読む前に未知のフラグで止まるため、先に版を比べる（番号の無い dev build は比べない）
MIN_VERSION="$(cat "${SCRIPT_DIR}/home/.chezmoiversion")"
CHEZMOI_VERSION="$("${CHEZMOI}" --version | sed -n 's/^chezmoi version v\{0,1\}\([0-9][0-9.]*\).*/\1/p')"
if [ -n "${CHEZMOI_VERSION}" ] && [ "$(printf '%s\n' "${MIN_VERSION}" "${CHEZMOI_VERSION}" | sort -V | head -n 1)" != "${MIN_VERSION}" ]; then
  echo "chezmoi ${CHEZMOI_VERSION} is too old; ${MIN_VERSION} or later is required. Update it (e.g. 'chezmoi upgrade', or the package manager that installed it) and run again." >&2
  exit 1
fi

if [ -e "${DOTFILES_DIR}" ]; then
  EXISTING_DIR="$(cd -P -- "${DOTFILES_DIR}" && pwd -P)" || {
    echo "${DOTFILES_DIR} is not a directory or valid symlink." >&2
    exit 1
  }
  if [ "${EXISTING_DIR}" != "${SCRIPT_DIR}" ]; then
    echo "${DOTFILES_DIR} points to ${EXISTING_DIR}; expected ${SCRIPT_DIR}." >&2
    exit 1
  fi
elif [ -L "${DOTFILES_DIR}" ]; then
  echo "${DOTFILES_DIR} is a broken symlink." >&2
  exit 1
else
  ln -s "${SCRIPT_DIR}" "${DOTFILES_DIR}"
fi

# mise が無いか min_version より古いと、全ての mise が止まるので、ここで入れる
MIN_MISE="$(sed -n 's/^min_version = "\(.*\)"$/\1/p' "${SCRIPT_DIR}/home/private_dot_config/mise/config.toml")"
[ -n "${MIN_MISE}" ] || { echo "min_version is missing in home/private_dot_config/mise/config.toml." >&2; exit 1; }
export PATH="${HOME}/.local/bin:${PATH}"
mise_is_new_enough() {
  local have
  have="$(cd / && mise --version 2>/dev/null | awk '{ print $1; exit }')"
  [ -n "${have}" ] && [ "$(printf '%s\n' "${MIN_MISE}" "${have}" | sort -V | head -n 1)" = "${MIN_MISE}" ]
}
if ! mise_is_new_enough; then
  # pipe で sh に渡さない。途中で切れた script を実行しないため
  MISE_INSTALLER="$(mktemp)"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --proto '=https' --tlsv1.2 https://mise.run -o "${MISE_INSTALLER}"
  else
    wget -qO "${MISE_INSTALLER}" https://mise.run
  fi
  MISE_VERSION="v${MIN_MISE}" sh "${MISE_INSTALLER}"
  rm -f "${MISE_INSTALLER}"
  hash -r
  mise_is_new_enough || { echo "mise ${MIN_MISE} or later could not be installed (another older mise may come first in PATH: $(command -v mise || echo none))." >&2; exit 1; }
fi

echo "SCRIPT_DIR: ${SCRIPT_DIR}"
"${CHEZMOI}" --version

# CI / コンテナ / sandbox / 非 TTY では対話を避ける
CHEZMOI_INIT_FLAGS=()
if [ -n "${GITHUB_ACTIONS:-}" ] || [ -n "${DOCKER:-}" ] || [ -n "${SANDBOX:-}" ] || [ ! -t 0 ]; then
  CHEZMOI_INIT_FLAGS+=(--error-on-conflict)
fi

echo "chezmoi init --apply ${CHEZMOI_INIT_FLAGS[*]-} --source=${DOTFILES_DIR}"

# exec で新たなプロセスを起動して、現在のプロセスを置き換える
exec "${CHEZMOI}" init --apply ${CHEZMOI_INIT_FLAGS[@]+"${CHEZMOI_INIT_FLAGS[@]}"} "--source=${DOTFILES_DIR}"
