---
name: find-books
description: >
  Retrieves bibliographic records and full text from the National Diet
  Library (NDL) digital collection and NDL Search API, for Japanese books.
  Use when the user asks about NDL / dl.ndl.go.jp / 国立国会図書館 / デジタル
  コレクション, or wants to find a book and read its full text end to end.
  Works for short books via SRU bibliographic search, IIIF manifest, and text
  retrieval APIs; converts PDFs to Markdown when needed.
  Triggers: "NDL", "国会図書館", "dl.ndl.go.jp", "デジタルコレクション",
  "国立国会図書館で探して", "全文まで読みたい", "poetry collection NDL".
---

# Find Books (NDL Digital Collection)

NDLサーチ（ndlsearch.ndl.go.jp）の書誌APIとNDLデジタルコレクション
（dl.ndl.go.jp）を使い、以下の流れを一貫して実行する。

1. ユーザーのクエリからNDLの書誌レコードを検索する
2. デジタル化されたアイテムを特定する
3. 全文テキストまたは画像を取得する
4. 必要ならPDFをMarkdownに変換する

## 前提条件

- `ax` がインストール済み（Web fetch / JSON/XML解析用）
- `python3` がインストール済み（XML/JSONパース用）
- `markitdown` がインストール済み（PDF→Markdown変換が必要な場合）

いずれかが欠けていても致命的ではないが、missing が何かをユーザーに伝える。

## ワークフロー

### Step 1: NDLサーチで書誌検索

検索スクリプトの使用:

```bash
bash .agents/skills/find-books/scripts/search-ndl.sh 一握の砂 5
```

直接SRU APIを使う場合:

```bash
# NDLサーチのCQLは title="..." で正しく動作する（dc.title="..." は illegal query syntax）
ax "https://ndlsearch.ndl.go.jp/api/sru?operation=searchRetrieve&maximumRecords=5&query=title%3d%22<URLエンコードしたキーワード>%22" --body
```

スクリプトは以下の処理を行う。

1. クエリを `title="<キーワード>"` でSRU検索する
2. `<numberOfRecords>` をヒット件数として出力
3. 各 `<recordData>` から `<dc:title>`, `<dc:creator>`, `<dc:identifier>` を抽出
4. `info:ndljp/pid/xxxxxxx` 形式のIDを出力
5. 429エラーを検出して、混雑時にメッセージを返す

### Step 2: デジタルコレクションのアイテムを特定

書誌レコードの `dc:identifier` に `info:ndljp/pid/xxxxxxx` の形式で
デジタルコレクションIDが含まれることが多い。

アイテムページのURLは以下の形式である。

```
https://dl.ndl.go.jp/contents/ops/{pid}
https://dl.ndl.go.jp/api/iiif/{pid}/manifest.json
```

IIIF manifestを取得して、画像とテキスト（OCR）のURLを得る。

```bash
# 例: pid = info:ndljp/pid/3372686
pid="info:ndljp/pid/3372686"
item_id="${pid##*/}"   # 3372686

# IIIFマニフェストの取得
ax "https://dl.ndl.go.jp/api/iiif/${item_id}/manifest.json" --body > manifest_${item_id}.json
```

返り値が `{"itemId": "...", "checkResult": "NG"}` の場合は、
著作権保護期間中の資料で、オンラインでは閲覧不可である。
その旨をユーザーに伝え、国立国会図書館への来館・複写申請を提案する。

### Step 3: 全文テキストの取得

IIIF manifestの `sequences[0].canvases[]` を見て、
各ページの ` seeAlso` または `metadata` から OCRテキストのURLを得る。

主要なテキスト取得API（認証不要）:

```
https://dl.ndl.go.jp/api/item/{pid}/?op=tei   # TEI形式の全文テキスト
https://dl.ndl.go.jp/api/item/{pid}/?op=text  # 単純なテキスト
```

実際のレスポンス例（成功時）:

```xml
<TEI.2 xmlns="http://www.tei-c.org/ns/1.0">
  <teiHeader>
    <fileDesc>
      <titleStmt>
        <title>著作物のタイトル</title>
      </titleStmt>
      <publicationStmt>
        <p>国立国会図書館</p>
      </publicationStmt>
    </fileDesc>
</TEI.2>
```

`checkResult: "NG"` のアイテムはテキストを返さないので、その場合は
国立国会図書館への来館・複写申請を提案する。

### Step 4: PDF→Markdown 変換（必要な場合のみ）

NDLデジタルコレクションはPDFファイルを直接配布していない場合が多いが、
参考資料や仕様書などがPDFとして公開されている場合は、次のように変換する。

```bash
markitdown 仕様書.pdf > 仕様書.md
```

> **注意:** NDLのデジタルコレクションでは、著作権保護期間が満了した
> 資料のみが全文テキストを提供する。保護期間中の資料は閲覧不可でも
> 目録は検索できる。

## レート制限と認証

| リソース | レート | 認証 |
|---|---|---|
| NDLサーチ API | 同時アクセス数制限。429が返ったら `sleep 5` する | 不要 |
| IIIF manifest | 明確な制限なし | 不要（`checkResult` で公開可否を判定） |
| 全文テキスト API | 同時アクセス数制限 | 不要 |
| 画像ダウンロード | IPあたり 1分あたり10リクエスト程度が目安 | 同意（利用規約）が必要 |

## 期待する出力

スキルが返答するときは、以下の形式を推奨する。

```markdown
## 検索結果
- タイトル: ...
- 著者: ...
- 出版社/出版年: ...
- NDLアイテムID: info:ndljp/pid/xxxxxxx

## 本文
- デジタルコレクションで閲覧可能: Yes/No
- 全文テキスト: （取得できた部分を引用）
- マークダウン変換: （markitdownを使った場合）

## 著作権と利用条件
- 本の著作権保護期間: 満了/未満了
- 再配布の可否: ...
- クレジット表示: 必須（NDLサーチAPIを利用した場合）
```

## 既知の制約

- **IIIF非対応資料がある**: 古典籍や特定の公開対象外資料は `checkResult: NG` になる。
- **OCRが不完全**: 古い活字や縦書き資料では読み取り精度が低い。
- **レートリミット**: `429` が返ったら待つ。連続での大量アクセスは避ける。
- **全文は著作権保護期間満了資料のみ**: 保護期間中は館内限定閲覧もしくは複写申請。

## ユーザーに確認すべき点

- 取得したテキストをどこに置くか（`tmp/` や `.md` として保存するか）
- NDLのクレジット表示をどう出力に付けるか
- 全文が読めなかった場合、別の入手方法（図書館来館、出版社購入など）を提案するかどうか

## ツール

- **検索**: `ax`（`scripts/search-ndl.sh`経由）
- **全文抽出**: `python3`（`scripts/fetch-full-text.py`経由）
- **PDF→Markdown**: `markitdown`
- **大量クロール（任意）**: `katana`（標準では使わない）

## NEVER

- **NEVER** 連続リクエストを送る。NDL APIは 429 を返す。
  - **原因**: 同時アクセス数の上限。
  - **対策**: 1リクエストごとに `sleep 3`。429 が返ったら指数バックオフ（`sleep 5` → `sleep 10` → `sleep 30`）。
- **NEVER** 著作権保護期間中の資料の全文テキストを再配布する。
  - **原因**: 著作権法。
  - **対策**: `checkResult: "NG"` の場合は館内閲覧・複写申請を案内する。
- **NEVER** NDLのクレジット表示を省略する。
  - **原因**: NDLサーチAPI利用时の表示義務。
  - **対策**: 出力に「NDLサーチのAPIを用いていることを明記」を追加する。
- **NEVER** `dc.title="..."` で検索する。
  - **原因**: NDLサーチのCQLとして不正。`illegal query syntax` を返す。
  - **対策**: `title="..."` を使う。
- **NEVER** 大量のクロール（katana）を標準で使う。
  - **原因**: レート制限と著作権。
  - **対策**: 1件の検索・取得のみ。大量クロールが必要な場合は事前に合意を取る。

## References

**Reference loaded on demand**.

→ [`references/ndl_endpoints.md`](references/ndl_endpoints.md) (~78 lines) contains the full NDL API endpoint catalog.

**MANDATORY** — when the user asks about a specific API endpoint, protocol, or rate limit, you MUST read this file in full from start to finish.
**Do NOT Load** the full SKILL.md for just endpoint lookup; the trigger is embedded in the workflow steps above.

Read [`references/ndl_endpoints.md`](references/ndl_endpoints.md) completely before answering any question about NDL API endpoints, protocols, or rate limits.