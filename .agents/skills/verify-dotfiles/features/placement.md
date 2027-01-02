# 設定ファイルの配置

repo の設定ファイルが HOME にリンクとして置かれ、HOME の側で直すとそのまま repo の差分になる。元からあった file は退避してから置き換え、アプリが書き足した項目は消さない。

## Sub-features

- `place-link` 設定ファイルが repo へのリンクになる
- `place-copy` 決めた file だけが、本人専用の実ファイルになる
- `place-edit-back` HOME の側の編集が repo に入る
- `place-repair` 消えたリンクが、次の適用で戻る
- `place-conflict` 元からある file は黙って消さず、`--force` のときだけ退避して置き換える
- `place-merge` `gh` が書いた token は残り、repo には入らない

## How to get to it (user POV)

- `make init` (初回。元の file は退避して置き換える)
- `make apply`、`make update`
- `cd ~ && mise dot apply`
- `~/.config/` などの file を、editor で直に編集する

## Driving it with sandbox

Preconditions:

- `S=$($V launch ssh)`

`make init` / `apply` / `update` は sandbox では動かせない。ここで確かめるのは、その中の配置の段階と、残り 2 つの入口。

- **リンク (`place-link`)。** `$V run "$S" readlink .bashrc`。`dotfiles/home/common/.bashrc` で終わる path が出る。
- **実ファイル (`place-copy`)。** `$V run "$S" ls -ld .ssh/authorized_keys .config/npm/npmrc .ssh/config`。前の 2 つは `-rw-------`、`.ssh/config` は `l` で始まる。
- **編集が戻る (`place-edit-back`)。** `echo '# verify-marker' | $V run "$S" tee -a .bashrc` の後に `$V run "$S" grep verify-marker dotfiles/home/common/.bashrc`。印が出る。本物の `home/common/.bashrc` には無い。
- **消えたリンク (`place-repair`)。** `$V run "$S" rm .aliases`、`$V run "$S" mise dot status --missing` は終了コード 1 で `1 missing`。`$V run "$S" mise dot apply --yes` の後、`$V run "$S" readlink .aliases` が path を出す。
- **衝突を断る (`place-conflict`)。** `$V run "$S" rm .aliases`、`echo mine | $V run "$S" tee .aliases`、`$V run "$S" mise dot apply --yes`。終了コード 1 で `refusing to overwrite existing files`。`$V run "$S" cat .aliases` は `mine` のまま。
- **退避して置き換える (`place-conflict`)。** 続けて `$V run "$S" mise dot apply --yes --force`。`$V run "$S" readlink .aliases` がリンクになり、`$V run "$S" grep -rl mine .local/state/mise/dotfiles-backups` が退避した file を出す。
- **アプリが書いた項目 (`place-merge`)。** `printf 'github.com:\n    git_protocol: ssh\n    user: someone\n    oauth_token: fake\n' | $V run "$S" tee .config/gh/hosts.yml`、`$V run "$S" mise dot apply --yes`。`$V run "$S" grep fake .config/gh/hosts.yml` は残っていて 0、`$V run "$S" grep -rn 'oauth_token: fake' dotfiles/home dotfiles/shared` は 1 で何も出ない。

## Gotchas

- `mise dot apply` だけでは `.ssh` が 755 になる。700 にするのは `make init` / `apply` の別の段階なので、ここで NG にしない。
- `.bashrc` への追記は写しの repo を変える。その後 `doctor` の「写しが今の checkout と同じ」は `NG` になる。
- リンク 1 本が消えると、表示は file 名でなく `149 file(s) linked, 1 missing` になる。数は file の増減で変わる。
- token の試験には偽の値だけを使う。命令と出力は証拠に残る。
