#!/usr/bin/env bash
set -eu

# zsh の init / 補完スクリプトのキャッシュ（.zshrc の _zsh_cached_eval）を、apply のたびに消す。
# 次のシェル起動で作り直される（約 1 回分の起動が遅くなるだけ）
rm -rf "${XDG_CACHE_HOME:-${HOME}/.cache}/zsh/init"
