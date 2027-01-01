#!/usr/bin/env bash
# 使い捨ての Multipass VM を作り、tests/server.sh を動かす。KEEP=1 なら、調べるために VM を残す
set -euo pipefail
cd "$(dirname "$0")/.."
command -v multipass >/dev/null || { echo "multipass が要る" >&2; exit 1; }

vm="dotfiles-test-$$"
cleanup() {
  if [ "${KEEP:-}" = 1 ]; then echo "残した VM: $vm (消す: multipass delete --purge $vm)"; return; fi
  multipass delete --purge "$vm" || true
}
trap cleanup EXIT

# cloud-init が終わるまで待つ。全 package の更新は、役割の試験には要らず、遅い回線では時間切れになる
sed 's/^package_upgrade: true$/package_upgrade: false/' cloud-init/multipass.yaml |
  multipass launch 26.04 --name "$vm" --cpus 2 --memory 4G --disk 15G --timeout 1800 --cloud-init -
VM=multipass bash tests/server.sh "$vm" budybye
