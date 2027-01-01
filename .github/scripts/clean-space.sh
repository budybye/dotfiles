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
  # /opt/runner-cache への symlink で、消すと actions/checkout が起動できなくなる。
  # apt purge で 35 群を消すと dpkg 処理だけで 3〜5 分かかるため、まず巨大なディレクトリを直接消す
  sudo rm -rf \
    /opt/az /opt/ghc /opt/google /opt/microsoft /opt/pipx /opt/pipx_bin \
    /usr/local/.ghcup /usr/local/aws-cli /usr/local/aws-sam-cli \
    /usr/local/julia* /usr/local/lib/node_modules /usr/local/share/powershell \
    /usr/share/miniconda /usr/share/swift || true

  # それでも空きが 35 GB 未満のときだけ、特に大きい apt package を purge する
  avail_gb="$(df -BG --output=avail / | tail -1 | tr -dc '0-9')"
  if [ "${avail_gb:-0}" -lt 35 ]; then
    DEBIAN_FRONTEND=noninteractive sudo apt-get purge -y \
      "clang*" "llvm*" "google-cloud-cli*" "google-chrome-stable*" "firefox*" "temurin*" || true
    sudo apt-get autoremove -y >/dev/null 2>&1 || true
    sudo apt-get autoclean -y >/dev/null 2>&1 || true
  fi
fi

df -h
