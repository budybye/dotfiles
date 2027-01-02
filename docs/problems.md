---
name: problems
description: OS やツールの癖と、困った時の直し方
---

# 困った時

まず `make doctor` を動かす。ずれの原因と直し方が 1 行ずつ出る。

## 配置

### `make apply` が「上書きしない」と止まる

別名で保存してから置き換えるプログラムは、リンクを実ファイルに変える。

- 編集を残す: `mise dot add <path>` で repo に取り込む
- 編集を捨てる: 実ファイルを消して `make apply`
- 退避して置き換える: `make init`。元の file は `~/.local/state/mise/dotfiles-backups/<日時>/` に、元の path のまま残る

### `make update` が取り込まずに止まる

リンクのまま書き込むプログラムがある（`gh auth switch`、`git config --global`、pi）。checkout に差分が残るので、commit するか捨ててから更新する。jj では、`main` に無い commit があると進めない。出た案内のとおりに載せ直す。

### project の中だけ「No version is set」で tool が動かない

project が自分の `MISE_ENV` や `.miserc.toml` を持つと、マシンの役割が置き換わる。その project の `.miserc.local.toml` に、マシンの役割も書く。

## shell

- AI エージェントは `bash --login -c` でコマンドを動かし、毎回 `.profile` を読む。対話ではないので alias は使えない。pi だけは `shellCommandPrefix` で `.aliases` を読む（[pi の設定](../home/common/.config/pi/agent/settings.json)。`rm`、`cp`、`mv` を除く）
- `.zshenv` は必ず `~/` に置く。`ZDOTDIR` を決める所なので、その中に置くと読まれない
- 対話かどうかは、zsh では `[[ -o interactive ]]` で見る。bash の `[ -z "$PS1" ]` は、zsh で誤る
- zsh から `.profile` を読むときは `emulate sh -c "source ..."` を使う（[.zprofile](../home/common/.config/zsh/.zprofile)）
- エディタの端末で自動で動かす script は、`TERM_PROGRAM` を見て止める

## CPU と OS の名前

| 聞き方 | Mac | Linux（Intel / ARM） |
| --- | --- | --- |
| `uname -m` | `arm64` | `x86_64` / `aarch64` |
| `dpkg --print-architecture` | 無い | `amd64` / `arm64` |

両方で動かすなら `ARCH="$(dpkg --print-architecture 2>/dev/null || uname -m)"`。WSL は Linux に見える。分けたいときは `WSL_DISTRO_NAME` を見る。

## mise の設定

- hook は、package を入れた後、`[bootstrap.files]` を書く前に動く。hook が読む file は、hook の中で書く
- `[bootstrap.apt.sources]` には template を書けない
- `[bootstrap.repos]` で commit を指定するとき、`depth` を付けない。警告だけ出て取得されない
- tool は並行して入る。同じ directory を作る `install -D` や `cp -r` は、先に `mkdir -p` する

### `mise up` が `refusing to install` で止まる

公開から 3 日たっていない版を、別の project が版を指定して入れていると起きる。`latest` の tool は、lock を書くときに導入済みの一番新しい版が選ばれ、それを待ち期間の検査が断る。ほかの tool の lock も元に戻るので、「Upgraded」と出ても、使われるのは古い版のまま。

急いで上げるときは、断られた tool を `mise up -x <tool>` で外す。何度も起きる tool は、`blood` のように `minimum_release_age_excludes` に足す。待たずに最新が入るので、配布元を信用できるものだけにする。`config/mise.lock` と `config/locks/` が変わるので commit する。急がなければ、週 1 回の PR を待つ（[版の決め方](architecture.md#版の決め方)）。

## GitHub CLI

token は OS の鍵の保管庫に入る。保管庫が無い所（Docker、CI、VM）では、`~/.config/gh/hosts.yml` に**平文で**書かれる。この file はリンクではないので、repo には入らない。確かめるには `gh auth status`。

隔離されたアプリや container からは保管庫が見えず、未ログインになる。`GH_TOKEN` を渡す。

## Docker

`.profile` が OrbStack や Docker Desktop の socket を見つけて `DOCKER_HOST` と `DOCKER_CONTEXT` を設定する。新しい shell では、`docker context use` よりこちらが勝つ。

## RDP の画面が出ない

次の順に見る: package が入っているか（`make doctor`）→ `systemctl status xrdp-sesman` → `journalctl -u xrdp-sesman`。

- xrdp は `.xsession` から XFCE を起動する。SDDM や GDM は要らない
- 接続中は、設定を変えても xrdp を再起動しない。ログアウトしてから `make apply`

## GitHub Actions の runner

`ubuntu-26.04` の掃除で `/opt/*` を丸ごと消さない。runner の Node が `/opt/runner-cache` へのリンクで、消すと `actions/checkout` が動かなくなる。消してよいものは [clean-space.sh](../.github/scripts/clean-space.sh) にある。
