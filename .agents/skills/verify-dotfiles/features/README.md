# dotfiles の確認の地図

利用者から見た動作を、どう動かし、何が見えれば正しいかの一覧。動かす前にここを読み、当てはまる file の手順を使う。

## 共通の前提

- repo の直下で `V=.agents/skills/verify-dotfiles/scripts/sandbox`
- `S=$($V launch)` か `S=$($V launch ssh)` で作り、`$V doctor "$S"` が 4 行とも `ok`
- この回に自分で作った sandbox だけを使う

## 動かし方の決まり

- 機能ごとに新しい sandbox から始める。前の手順の変更を持ち越さない
- 命令は書いてある通りに打つ。path は HOME からの相対
- `mise dot apply` には `--yes` を付ける。無いと、手で直した file を上書きする前に確認を求め、答える人がいないので止まる。`make apply` も `-y` を付けている
- 終わったら `$V clean "$S"`。`tmp/verify/` は消さない

## 証拠と、飛ばしたときの書き方

- 操作の後に、別の命令 (`readlink`、`cmp`、`cat`) で状態を見る
- 報告には、sub-feature の ID、使った入口、証拠の file を書く
- 動かせない入口は、試した命令と足りない条件を書く。別の入口で確かめたことにしない

## 各 file の形

H1 と 1 段落の説明の後に、H2 を 4 つ、この順で置く。`Sub-features`、`How to get to it (user POV)`、`Driving it with sandbox`、`Gotchas`。中のしくみは書かない。

## 機能

- [設定ファイルの配置](placement.md): リンク、手元の編集が repo に戻ること、既存の file の退避、アプリが書く file
- [役割](roles.md): 足す、外す
- [ずれの検出](drift.md): `make check`、`diff`、`verify`、`doctor`
- [zsh の起動](shell.md): login の対話 shell
- [導入と更新](install.md): `make init`、`update`、`apply` の全体。sandbox では動かせない
