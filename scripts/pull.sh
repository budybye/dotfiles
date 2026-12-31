#!/usr/bin/env bash
# main の最新まで進める。手元の変更や commit を外しそうなら、何もせずに止まる。使い方: make update
set -euo pipefail
cd "$(dirname "$0")/.."

# jj は HEAD を branch に付けないので、git pull は使えない
if [ ! -d .jj ] || ! command -v jj >/dev/null; then exec git pull --ff-only; fi

jj git fetch
count() { jj log --no-graph -r "$1" -T '"x"' | wc -c | tr -d ' '; }
if [ "$(count 'main@origin & ::@')" -eq 1 ]; then
  echo "すでに main の最新を含む"
elif [ "$(count '(main@origin..@) ~ (@ & empty())')" -eq 0 ]; then
  jj new main@origin
else
  echo "main に無い変更があるので、進めていない。jj log -r 'main@origin..@' で見て、jj rebase -d main@origin で載せ直す" >&2
  exit 1
fi
