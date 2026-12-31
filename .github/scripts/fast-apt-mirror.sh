#!/usr/bin/env bash
# GitHub-hosted の Ubuntu runner は azure の mirror を使うが、数十 KB/s まで遅くなる日があり、make init が
# 時間切れになる。同じ file を取って速さを比べ、いちばん速い mirror に替える。測れなければ何も変えない
set -euo pipefail
if [ "${RUNNER_ENVIRONMENT:-}" != github-hosted ] || [ -n "${ACT:-}" ]; then
  echo "GitHub の runner ではないので、何もしない"
  exit 0
fi

current=azure.archive.ubuntu.com
# shellcheck disable=SC1091
path="ubuntu/dists/$(. /etc/os-release && echo "$VERSION_CODENAME")/universe/binary-$(dpkg --print-architecture)/Packages.xz"
best="" best_speed=0
for host in "$current" archive.ubuntu.com us.archive.ubuntu.com; do
  # 遅い mirror は 8 秒で打ち切り、そこまでの速さで比べる
  speed="$(curl -sSLo /dev/null --connect-timeout 3 --max-time 8 -w '%{http_code} %{speed_download}' "http://$host/$path" 2>/dev/null || true)"
  case "$speed" in "200 "*) speed="${speed#200 }"; speed="${speed%.*}" ;; *) speed=0 ;; esac
  echo "$host: $((speed / 1024)) KB/s"
  if [ "$speed" -gt "$best_speed" ]; then best="$host" best_speed="$speed"; fi
done
[ -n "$best" ] || { echo "どの mirror も測れなかった"; exit 0; }
echo "使う mirror: $best"
if [ "$best" != "$current" ]; then
  files="$(sudo grep -rlF "$current" /etc/apt || true)"
  # 元から azure を使わない runner もある。速くするためだけの処理なので、test は止めない
  [ -n "$files" ] || { echo "::warning::$current が /etc/apt に無いので、mirror を替えない"; exit 0; }
  while IFS= read -r f; do sudo sed -i "s/${current//./\\.}/$best/g" "$f"; done <<<"$files"
fi
