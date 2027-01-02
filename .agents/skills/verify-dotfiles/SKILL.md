---
name: verify-dotfiles
description: この dotfiles repo の変更を、本物の HOME を触らずに実際に動かして確かめ、証拠を残す。設定ファイルの配置、役割 (MISE_ENV)、ずれの検出 (make check / diff / verify / doctor)、zsh の起動を変えた後や、「本当に動くか」「証拠を見せて」と言われたときに使う。make init / update の全体は、使い捨ての VM か CI で確かめる手順を示す。
---

# dotfiles を動かして確かめる

利用者が触るのは、`make` と `mise` の命令、配置された設定ファイル、起動した zsh の 3 つ。常駐する process は無い。写しの repo と空の HOME (sandbox) を作り、その中で動かす。

**`HOME` を替えただけでは安全にならない。** `make init`、`make update`、`make apply`、`mise bootstrap`、`mise install` は、package、macOS の設定、launchd、sudo の要る file を本物のマシンに入れる。手元では動かさない。sandbox の `run` も断る。

全て、repo の直下から動かす。

```sh
V=.agents/skills/verify-dotfiles/scripts/sandbox
```

## Launch

要る物は、`PATH` にある `mise` と `jq`。`pty` だけは `expect` も使う (macOS には最初からある)。

```sh
S=$($V launch)      # 役割なし (CLI だけ)
S=$($V launch ssh)  # SSH の設定も配る
```

- 作業ツリーの今の内容 (commit 前も含む) を写し、`mise dot apply` で空の HOME に配置する。数秒で終わる
- path が出て終了コードが 0 なら使える。失敗したら path は出ず、消し方と証拠の場所が stderr に出る
- 何個でも並べて作れる。port も共有の data も使わない
- launch の後に repo を直したら、作り直す。写しは追従しない

終わったら `$V clean "$S"`。

## Doctor

```sh
$V doctor "$S"
```

何も変えない。4 行とも `ok` なら動かしてよい。結果がおかしいときは、最初にこれを動かす。

- `読む設定は sandbox の物だけ` が `NG`: 本物の設定を試している。結果を全て捨てて作り直す
- `配置にずれが無い`、`写しが今の checkout と同じ` が `NG`: 試験で自分が変えたなら正しい。覚えが無ければ作り直す

`make doctor` とは別物。あちらはマシンのずれを調べる、利用者向けの命令。

## Drive

```sh
$V run "$S" make check
$V run "$S" mise dot status --missing
$V run "$S" MISE_ENV=ssh mise dot apply --yes
echo '# marker' | $V run "$S" tee -a .bashrc
$V pty "$S" 'echo $ZDOTDIR'
```

- `run` は sandbox の HOME で動かし、終了コードをそのまま返す。path は HOME からの相対で書く。repo の写しは `dotfiles/` にある
- 通すのは、読むだけの `make` の target、`mise dot` / `config` / `ls` / `doctor` / `bootstrap plan` / `bootstrap unapply ssh` と、`ls` `cat` `cmp` `diff` `grep` `readlink` `stat` `tee` `test` `mkdir` `rm`。断られた命令を、素の shell で `HOME=` を付けて動かし直さない
- `pty` は端末で `zsh -l -i` を開いて 1 行打つ。打った行の終了コードは、画面の `rc=<数字> END` に出る。`pty` 自身が失敗するのは、prompt が出ないか終わらないとき
- 呼んだ側の token と `MISE_*` は渡らない

何を動かすかは [features/README.md](features/README.md) から選ぶ。

## Evidence

`run`、`pty`、`launch` のたびに、命令、stdout、stderr、終了コードが `tmp/verify/<日時>-<番号>/<順番>-<命令>.txt` に残る (`tmp` は git に入らない)。場所は毎回 stderr と `doctor` に出る。

証明と言えるのは、次を満たすもの。

- 利用者と同じ命令で動かした。source の file を読んだだけ、grep しただけでは足りない
- 操作と、その後の状態の両方がある。`apply` の成功の表示だけでなく、`readlink`、`cmp`、`cat` で結果を見た
- 壊すと気づくことも見た。ずれを作って `status --missing` が 1 を返すまで確かめてから、0 を信じる
- 動かせなかった入口は、試した命令と足りない条件を書く。ほかの入口の成功で代えない

`mise bootstrap plan` は変更しないが、本物のマシンの Homebrew と OS の設定を読む。表示される package の状態は sandbox のものではない。

## Cleanup

```sh
$V clean "$S"
ls tmp/verify   # 証拠は残る
```

`launch` が作った directory だけを消す。印の無い path は断る。process は残らないので、名前で kill しない。`make clean` は `*.log` と `*.tmp` を消すが、証拠は `.txt` なので残る。

## ここでは確かめられないもの

package、tool、OS の設定、秘密の復号、`ssh` 以外の役割。[features/install.md](features/install.md) の環境で確かめる。
