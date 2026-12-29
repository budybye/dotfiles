#!/usr/bin/env bash
set -eu

# zsh の init / 補完スクリプトのキャッシュ（.zshrc の _zsh_cached_eval）を、apply のたびに消す。
# 次のシェル起動で作り直される（約 1 回分の起動が遅くなるだけ）
rm -rf "${XDG_CACHE_HOME:-${HOME}/.cache}/zsh/init"

# 展開し終えた tool の archive を消す（cache_prune_age）。失敗しても apply の結果には関係しない
if command -v mise >/dev/null 2>&1; then
  mise cache prune >/dev/null 2>&1 || true
fi
