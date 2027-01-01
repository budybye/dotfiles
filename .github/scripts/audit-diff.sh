#!/usr/bin/env bash
# 2 つの mise audit --json を比べ、後で増えた脆弱性だけを Markdown で出す。使い方: audit-diff.sh <前> <後>
set -euo pipefail
for f in "$1" "$2"; do
  jq -e 'has("vulnerabilities")' "$f" >/dev/null 2>&1 || { echo "⚠️ 脆弱性を調べられなかった。\`make audit\` で確かめてください。"; exit 0; }
done
jq -rn --slurpfile a "$1" --slurpfile b "$2" '
  ($a[0].vulnerabilities | map([.tool, .id])) as $old
  | [$b[0].vulnerabilities[] | [.tool, .id] as $k | select(any($old[]; . == $k) | not)] as $new
  | if ($new | length) == 0 then "更新で増えた既知の脆弱性はありません。"
    else "⚠️ 更新で増えた脆弱性が \($new | length) 件あります。\n", ($new[] | "- `\(.tool)` \(.version): \(.id) (\(.severity // "不明")) \(.summary)") end'
