#!/usr/bin/env bash
# LXD の container で cloud-init が終わるのを待ち、結果を調べる
#   ci-cloud-init.sh <container> <SSH で入る利用者>
set -euo pipefail
name="$1"
user="$2"
run() { lxc exec "$name" -- "$@"; }

# 終了コードは 0 が成功、1 が失敗、2 が警告あり。警告も、無視された設定や入らなかった package なので失敗にする
rc=0
run timeout 1800 cloud-init status --wait || rc=$?
echo
if [ "$rc" -ne 0 ]; then
  run cloud-init status --long || true
  run tail -60 /var/log/cloud-init-output.log || true
  echo "::error::cloud-init が正常に終わらなかった (exit $rc)"
  exit 1
fi

for tool in curl git make; do
  run sh -c "command -v $tool" || { echo "::error::make init に要る $tool が無い"; exit 1; }
done
run ssh-keygen -l -f "/home/$user/.ssh/authorized_keys" || { echo "::error::$user に SSH の公開鍵がない"; exit 1; }
