---
name: scouter
description: Web 調査の入口（fetch URL / read page / summarize link / YouTube transcript / PDF to markdown）。URL の中身は `bin/scouter <url>` で取得し、動画（yt-dlp で字幕）、PDF・Office 文書（markitdown）、ログインが要るサイト（opencli で手元の Chrome）、静的ページ（defuddle）、JS で描画するページ（agent-browser）へ自動で振り分けて Markdown で返す。URL を貼って「読んで」「要約して」「中身を見て」と頼まれたとき、記事・論文 PDF・YouTube・X のポスト・Notion のページを読むとき、read や curl で本文が取れなかったときに使う。クリック・フォーム入力・スクリーンショットなどページの操作には使わない（agent-browser を使う）。
---

# Scouter

`bin/` と `config/` は、この SKILL.md のあるディレクトリからの相対パス。

## 取得する前に決める

- **欲しいのが 1〜2 項目で、取得先に公開 API がある**なら API を直接叩く。scouter はブラウザ起動や待機を挟むので、本文全体が要らない場面では遅い。例: Bluesky のプロフィールは `public.api.bsky.app/xrpc/app.bsky.actor.getProfile?actor=<handle>`、X のポストは `cdn.syndication.twimg.com/tweet-result?id=<id>&token=a`、arXiv のメタデータは `export.arxiv.org/api/query?id_list=<id>`
- **HTML の一部（一覧、表、価格など）だけを抜く**なら、本文全体を取らずに `ax` スキルを使う
- **本文・字幕・文書全体を読む**なら `bin/scouter <url>`

## scouter の使い方

本文は stdout、経路とエラーは `[scouter:*]` 行として stderr に出る。

| 判定（上から順） | ルート | 中身 |
|---|---|---|
| `config/domains.conf` の `[video]` | `yt-dlp` | タイトル・説明・字幕（ja 優先、なければ en） |
| `config/domains.conf` の `[auth]` | `opencli` | ログイン済みの手元の Chrome で開いた本文 |
| 拡張子 pdf/docx/pptx/xlsx、または Content-Type が文書 | `markitdown` | 文書の Markdown |
| Content-Type が `text/plain`・`text/markdown` | `raw` | 中身をそのまま（`llms.txt` など） |
| それ以外 | `static` | defuddle の本文。200 文字未満や JS 必須ページなら `browser` に切り替える |

- 長い文書は `bin/scouter <url> > /tmp/<name>.md` に保存し、grep で該当箇所を探してから読む
- 振り分けが合わないときは `--force <route>`（`yt-dlp|opencli|markitdown|raw|browser|static`）。`--force` を付けるとキャッシュは読まない
- 新しいドメインを振り分けたいときは `config/domains.conf` に 1 行足す

## やってはいけないこと

- 公開ページに `--force opencli` を使わない（例外は、下の YouTube のボット確認でユーザーが了承したとき）。opencli はユーザーがログインしている実際の Chrome でタブを開くため、閲覧履歴やおすすめ表示に残り、操作中のユーザーの邪魔にもなる。JS 描画が必要なだけなら `--force browser`（隔離されたブラウザ）を使う
- `[scouter:fallback]` や `opencli` ルートの結果を、中身を確かめずに本文として扱わない。ログイン画面・Cookie 同意・ボット確認のページは 200 文字を超えて判定をすり抜ける
- `[scouter:cache] hit` の結果を「最新」と報告しない。最大 10 分前の内容。更新直後のページや価格・件数などは `--no-cache` で取り直す
- 取得できなかった部分を推測で補わない。取れなかった事実と、そのとき出た `[scouter:*]` 行を報告する

## 失敗したとき

- `[scouter:error] X is not installed`: 別ルートを `--force` で試し、無いツールの名前をユーザーに伝える
- `[scouter:error] empty result`: 文書を Web ページとして開いた可能性が高い。PDF なら `--force markitdown`、それ以外は `--force browser` を試す
- `opencli` ルートの失敗: Chrome 拡張が未接続のことが多い。`opencli doctor` の `extensionConnected` を確認する
- 中身がログイン画面: そのサイトで手元の Chrome にログインしてもらい、`--no-cache` で取り直す
- YouTube の `Sign in to confirm you’re not a bot`: 動画によって出る。`--force opencli` は手元の Chrome を使うので、ユーザーに聞いてから試す
- プレイリストやチャンネルの URL: 先頭の 1 本しか読まない。動画ごとの URL で取り直す
- 字幕が `(字幕なし)`: 動画の内容は説明欄からしか分からない。その旨を回答に書く
