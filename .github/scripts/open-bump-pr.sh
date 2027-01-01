#!/usr/bin/env bash
# bump.yaml の patch を branch にし、PR を作って検査を起動する。使い方: open-bump-pr.sh <patch> <本文に足す file>
set -euo pipefail
patch="$1"
[ -s "$patch" ] || { echo "上げる版はない"; exit 0; }

git apply --index "$patch"
# 版のファイル以外が変わっていたら、何かがおかしいので止める
unexpected="$(git diff --cached --name-only | grep -vE '^(config/(mise(\.gui)?\.lock|skills\.lock|config\.toml|locks/.+)|scripts/mise\.sha256|\.devcontainer/(Dockerfile|slim\.Dockerfile|debian-image))$' || true)"
[ -z "$unexpected" ] || { echo "想定外の変更: $unexpected" >&2; exit 1; }

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git commit -qm "⬆️ tool、mise、base image の版を上げる"
gh auth setup-git
git push --force origin "HEAD:refs/heads/$BRANCH"

body="bump.yaml が作った PR です。公開から 3 日たった版だけを含みます。Lint、Scan secrets、Run Test install dotfiles の成功を見てから merge してください。

$(cat "$2")"
pr="$(gh pr list --head "$BRANCH" --state open --json number --jq '.[].number')"
if [ -z "$pr" ]; then
  gh pr create --base main --head "$BRANCH" --title "⬆️ 週次の版の更新" --body "$body"
else
  gh pr edit "$pr" --body "$body"
fi
for workflow in lint.yaml secrets.yaml test.yaml; do
  gh workflow run "$workflow" --ref "$BRANCH"
done
