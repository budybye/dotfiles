# 他のスキル・ツールとの接続

スライドの作成は `slidev` / `marp-slide` スキル。
素材: イラストは `irasutoya` スキル（いらすとや。利用規約の確認を含む）。Canva は、このスキルからは操作できない（連携スキルは未導入）。使うときは、画面構成・文言・秒数を指示書（`deliverables.md`）にして、ユーザーが Canva で作る。

ffmpeg の詳細は `ffmpeg` スキル、書き起こしは `transcribe` スキル。ここには、設計の指示を操作につなぐ例だけを載せる。

## 設計から操作への例(ffmpeg)

次のコマンドは、手元の ffmpeg で動作を確認したもの。入力ファイル名と数値は直して使う。

**無音区間を見つける(カット位置の候補)**

```bash
ffmpeg -hide_banner -i in.mp4 -af silencedetect=noise=-30dB:d=0.4 -f null - 2>&1 | grep silence_
```
`silence_start` と `silence_end` が出る。`d=` は、無音と見なす最短の長さ(秒)。

**横型を縦型 9:16 に、中央で切り抜く**

```bash
ffmpeg -i in.mp4 -vf "crop=ih*9/16:ih,scale=1080:1920,setsar=1" -c:v libx264 -crf 20 -r 30 -pix_fmt yuv420p -c:a aac out.mp4
```
被写体が中央にないと切れる。

**冒頭だけ 1.3 倍に寄る(0.3 秒)**

```bash
ffmpeg -i in.mp4 -vf "scale=w='trunc(iw*if(lt(t,0.3),1.3,1)/2)*2':h=-2:eval=frame,crop=1920:1080" out.mp4
```
入力は 1920×1080 前提。ほかの解像度は、末尾を `crop=<入力の幅>:<入力の高さ>` に変える（`ffprobe` で確認。1080×1920 は実測済み）。

**文字を、時間を指定して重ねる**

```bash
ffmpeg -i in.mp4 -vf "drawtext=fontfile='/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc':text='テキスト':fontsize=96:x=(w-text_w)/2:y=h*0.7:enable='between(t,0,2)'" out.mp4
```
日本語は `fontfile=` で日本語対応のフォントを指定する(上は macOS のパス。表示を確認した)。

**確認用の一覧画像（冒頭 6 秒の 3 枚）**

```bash
ffmpeg -i in.mp4 -vf "fps=1/2,scale=320:-1,tile=3x1" -frames:v 1 -update 1 sheet.jpg
```
冒頭の見え方や、セーフエリアの確認に使う。

## 動画の中身を見る（診断でデータがないとき）

次のコマンドで、動画全体から 9 枚を取って見る（`$D` は秒数）。

```bash
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 in.mp4)
ffmpeg -i in.mp4 -vf "fps=9/$D,scale=320:-1,tile=3x3" -frames:v 1 -update 1 sheet.jpg
```
声は `transcribe` で書き起こす。どちらもできなければ、`diagnosis.md` の手順 5 に従う（質問で止まらない）。

## 注意

- **`crop` に `enable=` は使えない**（手元で `Timeline ... not supported with filter 'crop'` になった）。区間限定の拡大は、上の `scale=...:eval=frame` の書き方を使う。

- 解析した結果(無音の位置など)は、カットの**候補**。目で見て、最終判断する。
