# ずれの検出

repo の設定とマシンの状態の違いを、何も変えずに見る。命令ごとに、見る範囲と終了コードが違う。

## Sub-features

- `drift-check` `make check` は配置の状態を出す。ずれがあっても 0
- `drift-diff` `make diff` は、適用すると変わる行と package を出す
- `drift-verify` `make verify` は、ずれがあれば失敗する
- `drift-doctor` `make doctor` は、原因と直し方を 1 行ずつ出し、あれば失敗する

## How to get to it (user POV)

- `make check`、`make diff`、`make verify`、`make doctor`
- `cd ~ && mise dot status --missing` と `mise dot diff`

## Driving it with sandbox

Preconditions:

- `S=$($V launch ssh)`

- **ずれの無い状態 (`drift-check`)。** `$V run "$S" make check`。0 で `entries up to date` と `✓ Configuration check completed`。
- **ずれを作る。** `echo 'ssh-ed25519 AAAAOLD revoked' | $V run "$S" tee -a .ssh/authorized_keys`。
- **check は失敗しない (`drift-check`)。** `$V run "$S" make check`。0 のまま `content differs` が出る。
- **差分 (`drift-diff`)。** `$V run "$S" make diff`。`-ssh-ed25519 AAAAOLD revoked` の行がある。
- **失敗する (`drift-verify`)。** `$V run "$S" make verify`。0 以外で、`authorized_keys` が出る。package の一覧まで進まずに止まる。
- **原因と直し方 (`drift-doctor`)。** `$V run "$S" make doctor`。0 以外で、`NG   配置: ` の行に `authorized_keys` と `make apply` がある。
- **直る。** `$V run "$S" mise dot apply --yes`、`$V run "$S" cmp .ssh/authorized_keys dotfiles/home/ssh/.ssh/authorized_keys` が 0。`$V run "$S" make doctor` には `ok   配置` が出る。

## Gotchas

- sandbox には tool も cheat の repo も無い。だから `make verify` と `make doctor` は、ずれを直した後も失敗する (`未導入の tool` が並ぶ)。終了コードだけで判断せず、`配置` の行を見る。0 になることは、適用済みの本物のマシンで `make verify` と `make doctor` を動かして見る (どちらも読むだけ。役割が `server` なら sudo を使う)。
- package の行は、本物のマシンの状態が出る。
- `make diff` は変更しないものを省く。`Plan:` の行の数には含まれる。
