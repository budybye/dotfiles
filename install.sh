#!/usr/bin/env bash

set -eu

# 最小構成の Debian / Ubuntu には curl も無い。root なら apt で補う
if ! command -v curl >/dev/null 2>&1 && [ "$(id -u)" -eq 0 ] && command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq curl ca-certificates
fi
command -v curl >/dev/null 2>&1 || { echo "curl is required (or run as root on Debian/Ubuntu)." >&2; exit 1; }

# POSIX way to get script's dir: https://stackoverflow.com/a/29834779/12156188
SCRIPT_DIR="$(cd -P -- "$(dirname -- "$(command -v -- "$0")")" && pwd -P)"
DOTFILES_DIR="${HOME}/dotfiles"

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

"${SCRIPT_DIR}/scripts/install-mise.sh"
export PATH="${HOME}/.local/bin:${PATH}"

# chezmoi と、暗号化した file の復号に使う age は、mise.lock の版と checksum で入れる。
# 設定がまだ ~/.config に無いので、この checkout のものを使う。作業場所の mise.toml は混ぜない
repo_mise() { (cd / && MISE_CONFIG_DIR="${SCRIPT_DIR}/home/private_dot_config/mise" MISE_TRUSTED_CONFIG_PATHS="${SCRIPT_DIR}" mise "$@"); }
repo_mise install -y --locked chezmoi age
for tool in chezmoi age; do
  PATH="$(repo_mise bin-paths "${tool}" | head -n 1):${PATH}"
done

echo "SCRIPT_DIR: ${SCRIPT_DIR}"
chezmoi --version

# CI / コンテナ / sandbox / 非 TTY では対話を避ける
CHEZMOI_INIT_FLAGS=()
if [ -n "${GITHUB_ACTIONS:-}" ] || [ -n "${DOCKER:-}" ] || [ -n "${SANDBOX:-}" ] || [ ! -t 0 ]; then
  CHEZMOI_INIT_FLAGS+=(--error-on-conflict)
fi

echo "chezmoi init --apply ${CHEZMOI_INIT_FLAGS[*]-} --source=${DOTFILES_DIR}"

chezmoi init --apply ${CHEZMOI_INIT_FLAGS[@]+"${CHEZMOI_INIT_FLAGS[@]}"} "--source=${DOTFILES_DIR}"
exec "${SCRIPT_DIR}/scripts/bootstrap.sh" "$@"
