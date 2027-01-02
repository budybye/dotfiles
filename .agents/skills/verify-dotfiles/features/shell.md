# zsh の起動

端末を開くと、login の対話 zsh が、この repo の設定で起動する。環境変数と履歴の場所が XDG に揃い、alias と関数が使える。

## Sub-features

- `shell-start` prompt が出て、打った命令が動く
- `shell-env` `ZDOTDIR` と履歴の場所が HOME の中の XDG を指す
- `shell-functions` `.zshrc` の関数と alias が読まれる
- `shell-clean` 起動中にエラーが出ない
- `shell-agent` 対話でない login shell (agent が使う) でも環境変数が入る

## How to get to it (user POV)

- 端末で新しい tab を開く
- SSH で入る
- agent や script が `zsh -lc '<命令>'` か `bash -lc '<命令>'` を動かす

## Driving it with sandbox

Preconditions:

- `S=$($V launch)`

- **起動と設定 (`shell-start`、`shell-env`、`shell-functions`)。** 次の 1 行を打つ。`FUNC_OK`、sandbox の中の `.config/zsh` と `.local/state/zsh/zsh_history`、0 でない alias の数、`rc=0 END` が出る。

  ```sh
  $V pty "$S" 'typeset -f _zsh_cached_eval >/dev/null && echo FUNC_OK; echo Z=$ZDOTDIR; echo H=$HISTFILE; alias | wc -l'
  ```

- **エラーが無い (`shell-clean`)。** `$V run "$S" make test`。`ok   対話 zsh` が出て 0。起動の stderr が 1 行でもあれば失敗する。
- **対話でない shell (`shell-agent`)。** `$V pty "$S" 'zsh -lc "echo X=\$XDG_CONFIG_HOME"; bash -lc "echo B=\$XDG_CONFIG_HOME"'`。`X=` と `B=` の両方に sandbox の `.config` が出る。

## Gotchas

- prompt は素の `%` になる。starship などの tool は sandbox に無い。見た目は、適用済みのマシンで確かめる。
- Homebrew がある Mac では、`/opt/homebrew/bin` の本物の command が見える。
- 終わるときに絵が出る (`.zlogout`)。失敗ではない。
- `vp` は Vite+ を入れるまで無い。
- `shell-agent` は、親の zsh から環境変数を受け継ぐので、値が出ても shell が自分で決めた証明としては弱い。起動 file を変えたら、適用済みのマシンで `/usr/bin/env -i HOME="$HOME" USER="$USER" PATH=/usr/bin:/bin zsh -lc 'echo $XDG_CONFIG_HOME'` も見る (読むだけ)。`env` は `/usr/bin/env` と書く。agent の shell によっては、内蔵の `env` が違う動きをする。
- 起動の速さはここでは測らない。手順は `docs/testing.md` の「zsh の起動時間」。
