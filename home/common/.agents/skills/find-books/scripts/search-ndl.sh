#!/usr/bin/env bash
# NDLサーチで書誌を検索し、タイトル・著者・NDL IDを出力する。
# 使い方: search-ndl.sh <検索キーワード> [最大件数]

set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <検索キーワード> [最大件数]" >&2
  exit 1
fi

QUERY="$1"
MAX="${2:-5}"

RESPONSE=$(python3 - "$QUERY" "$MAX" <<'PY'
import sys, urllib.parse, urllib.request, re

query, maxrec = sys.argv[1], sys.argv[2]
url = "https://ndlsearch.ndl.go.jp/api/sru?" + urllib.parse.urlencode({
    "operation": "searchRetrieve",
    "maximumRecords": maxrec,
    # 既定の dc には、デジタルコレクションの ID が入らない
    "recordSchema": "dcndl",
    # NDLサーチのCQLは dc.title= ではなく title= を使う
    "query": f'title="{query}"',
})
req = urllib.request.Request(url, headers={"User-Agent": "find-books-skill/1.0"})
try:
    with urllib.request.urlopen(req, timeout=30) as r:
        sys.stdout.write(r.read().decode("utf-8", "replace"))
except urllib.error.HTTPError as e:
    sys.stdout.write(f'<?xml version="1.0"?><error><code>{e.code}</code></error>')
PY
)

if grep -q '<code>429</code>' <<<"$RESPONSE"; then
  echo "NDLサーチAPIが混雑しています（429）。数分待って再実行してください。" >&2
  exit 2
fi

echo "$RESPONSE" | python3 -c '
import html, sys, re
d = sys.stdin.read()
n = re.search(r"<numberOfRecords>(\d+)</numberOfRecords>", d)
print(f"ヒット件数: {n.group(1) if n else 0}")
records = re.findall(r"<recordData>(.*?)</recordData>", d, re.S)
for i, rec in enumerate(records, 1):
    rec = html.unescape(rec)  # recordData の中の XML は、文字列として入っている
    title = re.search(r"<dcterms:title>(.*?)</dcterms:title>", rec, re.S)
    creator = re.search(r"<dc:creator>(.*?)</dc:creator>", rec, re.S)
    pid = re.search(r"(?:info:ndljp|dl\.ndl\.go\.jp)/pid/(\d+)", rec)
    name = title.group(1).strip() if title else "(no title)"
    print(f"{i}. {name}")
    if creator: print(f"   著者: {creator.group(1).strip()}")
    if pid: print(f"   ID: info:ndljp/pid/{pid.group(1)}")
'