# 役割

マシンごとに `MISE_ENV` で役割を選ぶと、その役割の設定だけが足される。選ばなければ CLI だけになる。外すと、その役割の file だけが消える。

## Sub-features

- `role-none` 役割を選ばないと、SSH の設定も公開鍵も配られない
- `role-add` 役割を足すと、その役割の file が置かれる
- `role-saved` 選んだ役割は、次から書かなくても効く
- `role-remove` 外すと、その役割の file だけが消え、ほかはずれない
- `role-hint` 選び忘れると、選べる役割が表示される

## How to get to it (user POV)

- `MISE_ENV=<役割,役割> make init` (初回)
- `MISE_ENV=<全ての役割> make apply` (足すとき)
- `mise bootstrap unapply <役割>` と `mise dot apply --prune` (外すとき。手順は `docs/architecture.md` の「役割を外す」)

## Driving it with sandbox

Preconditions:

- `role-none` と `role-add` は `S=$($V launch)`、`role-saved` と `role-remove` は `S=$($V launch ssh)`
- sandbox で試せる役割は `ssh` だけ。ほかの役割の中身は package と OS の設定なので、選び分けは `bash tests/plan.sh`、実物は [install.md](install.md) で見る

- **選ばない (`role-none`)。** `$V run "$S" ls -A .ssh`。終了コードが 0 でなく、`No such file or directory`。
- **足す (`role-add`)。** 続けて `$V run "$S" MISE_ENV=ssh mise dot apply --yes`、`$V run "$S" readlink .ssh/config`。`dotfiles/home/ssh/.ssh/config` で終わる path が出る。
- **次から効く (`role-saved`)。** `launch ssh` の側で、`MISE_ENV` を付けずに `$V run "$S" mise config ls`。`config.ssh.toml` がある。
- **外す前に見る (`role-remove`)。** `$V run "$S" mise bootstrap unapply ssh --dry-run`。`authorized_keys` を消すと出て、`$V run "$S" ls .ssh/authorized_keys` はまだ 0。
- **外す (`role-remove`)。** `$V run "$S" mise bootstrap unapply ssh --yes`、`$V run "$S" rm dotfiles/config/miserc.local.toml`、`$V run "$S" mise dot apply --yes --prune` の順。`$V run "$S" ls -A .ssh` は失敗し、`$V run "$S" mise dot status --missing` は 0。
- **選び分け (全ての役割)。** `bash tests/plan.sh`。役割の組ごとに `ok   役割: ...` が出て 0。

## Gotchas

- `role-saved` は、`launch ssh` が `miserc.local.toml` を先に置いて試している。`make init` がその file を書くところと `role-hint` は、sandbox では動かせない。
- Mac の `/etc/ssh/sshd_config.d/050-dotfiles.conf` は試せない。`unapply` が本物を消すので、sandbox の写しから外してある。本物は `ls /etc/ssh/sshd_config.d` で見る。
- `MISE_ENV=ssh` は 1 回だけ効く。次に付けずに `mise dot status --missing` を動かすと、`ssh` の file は見ていない。
- 先に `authorized_keys` を手で変えると、`unapply` は `nothing to remove for ssh` と言って残す。新しい sandbox で動かす。
- macOS の `tests/plan.sh` は 2 組だけ。Linux の役割は Linux (CI の `lint.yaml`) でしか試せない。
