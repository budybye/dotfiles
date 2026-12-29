#!/usr/bin/env bash
# GitHub-hosted の Ubuntu runner の容量を空ける(make init が容量を使い切るため)
#   clean-space.sh        docker image と、大きい不要 directory を消す
#   clean-space.sh full   さらに /opt の一部と、不要な apt package も消す(ubuntu-amd64 用)
# 手元の docker のイメージまで消えるので、GitHub の runner 以外（act、自前の runner、手動の実行）では何もしない
set -eu
if [ "${RUNNER_ENVIRONMENT:-}" != github-hosted ] || [ -n "${ACT:-}" ]; then
  echo "GitHub の runner ではないので、何もしない"
  exit 0
fi

df -h
docker image prune --all --force || true
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /usr/local/share/boost || true
sudo rm -rf "${AGENT_TOOLSDIRECTORY:-/opt/hostedtoolcache}" || true

if [ "${1:-}" = "full" ]; then
  # /opt/* は消さない。image 20261025 以降、runner の Node (externals/node24) が
  # /opt/runner-cache への symlink で、消すと actions/checkout が起動できなくなる
  sudo rm -rf /opt/az /opt/google /opt/microsoft /opt/pipx /opt/pipx_bin || true
  packages=(
    "ansible*" "aria2*" "aspnetcore*" "apache2*" "azure-cli*" "cabal*"
    "clang*" "dotnet-*" "firefox*" "gfortran-*" "ghc*" "google-chrome-stable*"
    "google-cloud-sdk*" "imagemagick*" "javascript*" "kubectl*" "llvm*" "mono*"
    "moby*" "mysql*" "nginx*" "node*" "npm*" "nuget*"
    "php*" "postgresql*" "powershell*" "rpm*" "ruby*" "sqlite3*"
    "subversion" "temurin*" "tmux*" "vim*" "yarn*"
  )
  sudo apt purge -y "${packages[@]}" || true
  sudo apt-get autoremove -y >/dev/null 2>&1 || true
  sudo apt-get autoclean -y >/dev/null 2>&1 || true
fi

df -h
