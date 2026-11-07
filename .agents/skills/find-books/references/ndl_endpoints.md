# NDL API エンドポイント一覧

このファイルは `find-books` スキルの参考情報をまとめたものです。
実際の動作を仮定するのではなく、レスポンスの例と注意点を記載します。

## 1. NDLサーチ書誌API（ndlsearch.ndl.go.jp）

| プロトコル | タイプ | URL（ベース） | 出力形式 | 備考 |
|----------|------|-------------|----------|------|
| SRU | 検索・取得 | `https://ndlsearch.ndl.go.jp/api/sru` | XML | 構造化された書誌メタデータ |
| OpenSearch | 検索 | `https://ndlsearch.ndl.go.jp/api/opensearch` | XML/RSS | Webページで確認しやすい形式 |
| OpenURL | リンク付きURL | `https://ndlsearch.ndl.go.jp/api/openurl` | HTML | ブラウザで開く |
| OAI-PMH | ハーベスト（保存） | `https://ndlsearch.ndl.go.jp/api/oaipmh` | XML | クローラーや機械学習用 |

### SRUリクエスト例

```bash
# タイトル「論語」を完全一致で検索、最大3件
https://ndlsearch.ndl.go.jp/api/sru?operation=searchRetrieve&maximumRecords=3&query=title%3d%22%E8%AC%A0%E8%AC%A0%E8%9C%9C%22
```

- `title="..."` はタイトル完全一致で、NDLサーチのCQLとして正しく動作する。
- `dc.title="..."` は **illegal query syntax** を返す（NDLサーチのCQLは `dc.title` ではない）。
- 他の項目: `dc.creator="..."`（著者）、`dc.publisher="..."`（出版社）。
- 出力はXML。`<dc:title>`, `<dc:creator>`, `<dc:identifier>` を抽出する。
- `<srw:numberOfRecords>` がヒット数。

**注意点:**
- SRW / Z39.50 は 2020年3月2日で終了している（SRUを使う）。
- 一部のAPIでは申請が必要。
- APIで提供されるデータは許諾が得られたもののみ。
- メタデータ形式は DC-NDL（国立国会図書館ダブリンコアメタデータ記述）に従う。

## 2. NDLデジタルコレクション（dl.ndl.go.jp）

### IIIF マニフェスト

```
https://dl.ndl.go.jp/api/iiif/{pid}/manifest.json
```

- `pid` は `info:ndljp/pid/xxxxxxx` の `xxxxxxx` 部分。
- 成功時: IIIF マニフェスト JSON。`sequences[0].canvases[]` にページごとの画像・テキスト情報。
- `checkResult: "NG"` の場合は著作権保護期間中で閲覧不可。

### テキスト取得API

| 形式 | URL（ベース） |
|------|-------------|
| TEI形式全文テキスト | `https://dl.ndl.go.jp/api/item/{pid}/?op=tei` |
| 単純テキスト | `https://dl.ndl.go.jp/api/item/{pid}/?op=text` |

`checkResult: "NG"` のアイテムはテキストを返さない。

## 3. 次世代デジタルライブラリー（Lab NDL API）

一部の資料（28万点の出版可能資料 + 8万点の古典籍）のAPI。

| API名 | 提供データ | URL（ベース） |
|-------|--------------|-------------|
| Book API | 書誌データ（タイトル、著者、出版者、言語） | `https://lab.ndl.go.jp/api/book` |
| Illustration API | 挿絵、写真、図表（領域座標 + 画像） | `https://lab.ndl.go.jp/api/illustration` |
| Page API | OCR全文テキスト（文字列ごとの座標情報） | `https://lab.ndl.go.jp/api/page` |

## 4. レート制限と認証

| リソース | レート | 認証 |
|---|---|---|
| NDLサーチ API | 同時アクセス数制限。429が返ったら `sleep 5` する | 不要 |
| IIIF manifest | 明確な制限なし | 不要（`checkResult` で公開可否を判定） |
| 全文テキスト API | 同時アクセス数制限 | 不要 |
| 画像ダウンロード | IPあたり 1分あたり10リクエスト程度が目安 | 同意（利用規約）が必要 |

## 5. 出典・参考

- NDLサーチAPIの使用方法: https://www.ndl.go.jp/jp/use/api/index.html
- 次世代デジタルライブラリーAPIドキュメント: https://lab.ndl.go.jp/service/tsugidigi/apiinfo/
- IIIFマニフェスト: https://iiif.io/api/image/2.1/
- NDL APIとサービスの契約: https://www.ndl.go.jp/jp/use/service/index.html
