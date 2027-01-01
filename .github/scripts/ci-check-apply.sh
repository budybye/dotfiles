#!/usr/bin/env bash
# make init の後で動かす。警告で済ませた失敗と、2 回目に変わるものを見つける。
set -uo pipefail
export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$PATH"
rc=0
bad() { echo "::error::$*"; rc=1; }

echo "=== 2 回目の make init"
# ログインすると .profile が directory の権限を変える。次の適用が止まらないか見る
bash -lc true
make init >/tmp/second.log 2>&1 || { tail -40 /tmp/second.log; bad "2 回目の make init が失敗した"; }

cd "$HOME" || exit 1
missing="$(mise ls --missing)" || bad "mise ls が失敗した"
[ -z "$missing" ] || { echo "$missing"; bad "導入できていない tool がある"; }
LC_ALL=C.UTF-8 mise bootstrap plan --detailed-exitcode >/tmp/plan.log 2>&1 || { cat /tmp/plan.log; bad "適用したのに変更が残っている"; }
LC_ALL=C.UTF-8 mise dot status --missing || { LC_ALL=C.UTF-8 mise dot status; bad "配置した file がずれている"; }
exit "$rc"
