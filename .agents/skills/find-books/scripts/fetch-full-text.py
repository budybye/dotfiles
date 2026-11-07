#!/usr/bin/env python3
"""指定したNDLアイテムの全文テキストを取得する。

使い方:
    python3 fetch-full-text.py 3372686            # stdoutに出力
    python3 fetch-full-text.py 3372686 out.md     # ファイルに保存
    python3 fetch-full-text.py info:ndljp/pid/3372686

返すもの:
    - IIIFマニフェストが checkResult=NG の場合は、全文閲覧不可として終了コード2
    - テキストが取れない場合は終了コード3
"""

import json
import sys
import time
import urllib.error
import urllib.request
from xml.etree import ElementTree

UA = "find-books-skill/1.0 (NDL digital collection reader)"
BASE_IIIF = "https://dl.ndl.go.jp/api/iiif/{pid}/manifest.json"
BASE_TEXT = "https://dl.ndl.go.jp/api/item/{pid}/?op={op}"


def fetch(url, retries=3):
    for attempt in range(retries):
        req = urllib.request.Request(url, headers={"User-Agent": UA})
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            if e.code == 429 and attempt < retries - 1:
                time.sleep(5 * (attempt + 1))
                continue
            raise
        except urllib.error.URLError:
            if attempt < retries - 1:
                time.sleep(3)
                continue
            raise
    raise RuntimeError("unreachable")


def normalize_pid(raw):
    pid = raw.strip()
    if pid.startswith("info:ndljp/pid/"):
        pid = pid.split("/")[-1]
    return pid


def tei_to_text(xml_bytes):
    root = ElementTree.fromstring(xml_bytes)
    # TEI/XML: 本文は <text><body> 以下。名前空間は無視して集める。
    body = None
    for el in root.iter():
        if el.tag.endswith("body"):
            body = el
            break
    target = body if body is not None else root
    lines = []
    for el in target.iter():
        if el.text and el.text.strip():
            lines.append(el.text.strip())
        if el.tail and el.tail.strip():
            lines.append(el.tail.strip())
    return "\n".join(lines)


def main():
    if len(sys.argv) < 2:
        print(__doc__, file=sys.stderr)
        return 1
    pid = normalize_pid(sys.argv[1])
    out_path = sys.argv[2] if len(sys.argv) > 2 else None

    try:
        manifest = json.loads(fetch(BASE_IIIF.format(pid=pid)))
    except Exception as e:
        print(f"IIIFマニフェストを取得できませんでした: {e}", file=sys.stderr)
        return 1

    if manifest.get("checkResult") == "NG":
        print(f"項目 {pid}: 著作権保護期間中か、オンライン公開対象外です（全文閲覧不可）。")
        print("国立国会図書館への来館・複写申請を検討してください。", file=sys.stderr)
        return 2

    text = None
    for op in ("tei", "text"):
        try:
            raw = fetch(BASE_TEXT.format(pid=pid, op=op))
        except urllib.error.HTTPError as e:
            print(f"op={op}: HTTP {e.code}", file=sys.stderr)
            continue
        if not raw.strip():
            continue
        if op == "tei":
            try:
                text = tei_to_text(raw)
            except ElementTree.ParseError:
                text = raw.decode("utf-8", "replace")
        else:
            text = raw.decode("utf-8", "replace")
        if text.strip():
            break

    if not text or not text.strip():
        print(f"項目 {pid}: 全文テキストを取得できませんでした。", file=sys.stderr)
        return 3

    if out_path:
        with open(out_path, "w", encoding="utf-8") as f:
            f.write(text)
        print(f"{out_path} に {len(text)} 文字を書き出しました。")
    else:
        print(text)


if __name__ == "__main__":
    sys.exit(main())
