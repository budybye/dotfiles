---
name: impact-video
description: 動画（Reels・リール・TikTok・Shorts・YouTube・広告・画面録画・プレゼン動画・デモ動画）の台本・企画・絵コンテ・出だし（hook）・伸びない／離脱・編集指示（どこを切るか・字幕・無音）・縦型 9:16 の依頼では、自分で答える前に必ずこのスキルを読む。video script / product demo / hook ideas / views not growing / retention / drop-off / safe zone。変換・圧縮・トリムだけなら ffmpeg、文字起こしだけなら transcribe。
---

# impact-video

**下の「2」のファイルだけ**を `references/` から `read` で最後まで読む。検索の案内が返ったら `ctx_search` で読む。読み込みの都合は返答に書かない。

## 1. 分類（上から。最初に合ったもの）

0. サムネ画像だけ（`canvas-design`）、運用質問（投稿時間・収益化など。担当なし）、切る位置が決まったトリム・圧縮・変換の実行だけ（`ffmpeg`。画角の切り抜き・書き出し設定は縦型）、文字起こしだけ（`transcribe`）、撮影、編集ソフト操作、AI 映像の生成操作（その台本は「作る」） → **範囲外**。`core.md` は読まず、2 行だけ返す: 「分類: 範囲外」（訳さない）と、断り（担当があれば添える。ユーザーの言語）。一部だけ範囲外なら、除いて 1〜5 で分類し、分類行の次に「範囲外: <除いた部分>は <担当> へ」（担当がなければ「は扱いません」）と 1 行足す
1. 既存の動画の反応・数字（伸びない、離脱、維持率、drop-off） → **診断**
2. 出だし・最初の 2 秒・掴みの案だけ（hook ideas） → **冒頭**
3. 台本・企画を含まない、編集のやり方・どこを切るか決める作業（無音検出を含む） → **編集**
4. 台本・企画を含まない、縦型の画面設計・書き出し・画角の切り抜き → **縦型**
5. それ以外（作る、台本、構成、企画） → **作る**

**意図** = ユーザーが求めた成果物 1 つ（媒体名だけでは意図にしない）。主分類は上から最初、2 つ目は次に合うもの。3 つ目以降は扱わず、確認したい点で聞く。

## 2. 読むファイル

**範囲外以外は、まず `core.md`。** 続けて:

- 冒頭: `hooks.md` `hook-systems.md`
- 診断: `diagnosis.md` `diagnosis-form.md` `hooks.md` `hook-systems.md` `pacing-audio.md`。維持率のグラフがなく動画ファイルがあれば `tooling.md` も
- 作る: `structure.md` `hooks.md` `hook-systems.md` `deliverables.md`
- 編集: `pacing-audio.md` `deliverables.md`。無音検出・カット位置の算出を含むなら `tooling.md` も
- 縦型: `platforms.md`。コマンドを求められたら `tooling.md` も

**追加:** 縦型・縦動画・vertical・9:16・Shorts・Reels・リール・ショート・TikTok があれば `platforms.md` も（縦型の意図があるときだけ、その形を使う。ほかは数値だけ）。作る・冒頭で媒体が不明で、既定が縦型になるなら `platforms.md` も（数値だけ）。2 つ目の意図の分類のファイルも。

**読まない**（追加を除く）: 診断で `structure.md` `deliverables.md`、編集で `hooks.md` `structure.md`。

## 3. 答える

返答の 1 行目は「分類: <範囲外|診断|冒頭|編集|縦型|作る>」の 1 行だけ。**雛形に分類行があっても、主分類以外では消す。** 主分類の形で答え、2 つ目の意図の形は、分類行・確認したい点・注記を省いて続ける（主分類の欄にまとめる）。
