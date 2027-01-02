---
name: architecture
description: しくみ、置き場所の決まり、決めた理由
---

# アーキテクチャ

## しくみ

```text
make init → install.sh → scripts/install-mise.sh（mise 本体）
                       → ~/dotfiles と ~/.config/mise のリンク
                       → mise bootstrap（package → OS の設定 → 設定ファイルの配置 → tool → skill）
```

package、OS の設定、配置のどれかが失敗すると、全体が失敗する。tool と skill の失敗は警告にとどめ、CI では失敗にする（`.github/scripts/ci-check-apply.sh`）。

| 決めるもの | 書く所 |
| --- | --- |
| 設定ファイル | `home/common/` と `home/<OS や役割>/`。その中の形が、そのまま `~/` になる |
| 配置のしかた | `config/conf.d/dotfiles.unix.toml`、`config/config.<名前>.toml` の `[dotfile_groups.*]` |
| tool | `config/conf.d/tools.unix.toml`。画面のアプリは `config.gui.toml` |
| package と OS の設定 | `config/config.<名前>.toml` の `[bootstrap.*]` |
| 外から取る repo | `[bootstrap.repos]`。commit で固定する |
| 配布された skill | `config/agents.yaml`。版は `config/skills.lock` の commit。自作は `home/common/.agents/skills/` |
| 秘密 | `secrets/*.age`。`mise run secrets:unlock` だけが開く（[セキュリティ](security.md)） |

tool や package の一覧は、設定ファイルだけに置く。文書に写さない。外すときは行を消さず、理由を書いてコメントにする。

## OS と役割

OS の分（`config.linux.toml`、`config.macos.toml`、`config.windows.toml`）は、mise の `auto_env` が選ぶ。役割は、初回に `MISE_ENV` で選び、`~/.config/mise/miserc.local.toml` に残る。hostname から決める表は無い。

| 役割 | 足されるもの |
| --- | --- |
| `gui` | 画面のアプリ、フォント、日本語入力 |
| `docker` | Docker。公開 port はマシンの中だけ |
| `rdp` | xrdp。TLS だけで、root は入れない |
| `server` | SSH は鍵だけ、firewall |
| `ssh` | SSH の設定と公開鍵。Mac では、SSH で入れるのも鍵だけ |
| `appstore` | 自分の Mac だけのアプリ |

CI、Docker、クラウドの環境には `ssh` を渡さない。だから、SSH の設定も公開鍵も配られない。

### 役割を外す

`gui` を外して `docker` と `rdp` を残す例。`make apply` だけでは、外した役割の file が残る。

```sh
cd ~
mise bootstrap unapply gui --dry-run # 消える物を見る
mise bootstrap unapply gui
MISE_ENV=docker,rdp make -C ~/dotfiles apply # 残す役割を全て書く
mise dot apply --prune # 残ったリンクを消す
```

- 1 つも残さないときは、3 つ目の代わりに `rm ~/dotfiles/config/miserc.local.toml` と `make -C ~/dotfiles apply`
- package、service、firewall の規則は残る。要らなければ `apt` や `ufw` で消す
- `server`（Mac では `ssh`）を外すと、sshd がまたパスワードを受け付けることがある。ログアウトする前に `sudo sshd -T | grep passwordauthentication` で確かめる

### 全て外す

先に、選んだ役割を上の手順で外す。次のコマンドは元に戻せない。

```sh
cd ~
mise dot unapply # リンクと、手を加えていない実ファイルを消す
sudo chsh -s /bin/bash "$USER" # Linux だけ
rm ~/.config/mise # リンク
```

`~/dotfiles`、tool（`~/.local/share/mise`）、置き換える前の file（`~/.local/state/mise/dotfiles-backups/`）は残る。要る物を戻してから手で消す。

## 置き場所の決まり

使う相手の隣に置く。

| 置き場所 | 使う相手 |
| --- | --- |
| `config/tasks/` | 各マシンの導入。設定で書けない処理だけ |
| `lint/` | この repo の検査。一覧は `mise tasks` |
| `scripts/` | `make`、`install.sh`、版の更新（`mise run bump`） |
| `.github/scripts/` | CI だけ |
| `tests/` | 手元と CI の検査 |
| `shared/` | 複数のアプリに同じ中身で配る file と、そのままの名前では配らない file |

- 自作のコマンドは `home/common/.local/bin/` に、実行できる状態で commit する
- Docker の説明は `.devcontainer/README.md`、仮想マシンの説明は `cloud-init/README.md` に書く
- 配置先は、`XDG_CONFIG_HOME` の値にかかわらず `~/.config`

### マシンごとの差のつけ方

上から順に選ぶ。template は最後の手段にする。mise の `template` も実ファイルを書くので、使うと編集が repo に戻らない。

1. tool 自身の条件分岐（git の `includeIf`、ssh の `Match`）
2. OS か役割の directory（`home/<名前>/`）
3. mise の `variants`
4. repo に入れない local ファイル
5. template

### 名前の制約

- `config/` を `mise/` や `.config/mise/` という名前にしない。mise が、この repo 自身の設定として読んでしまう
- 役割に `debian`、`wsl`、`linux` などの名前を付けない。`auto_env` が使う名前で、`debian` は Ubuntu でも有効になる

### 実ファイルで置く 4 件

ほかは全てリンク。

- `~/.config/npm/npmrc`: 各マシンの token が書き込まれる
- `~/.ssh/authorized_keys`: repo の編集ミスで、SSH に入れなくなるのを防ぐ
- `~/.config/gh/hosts.yml`: ログインしたアカウントが書き込まれる。鍵の保管庫が無いマシンでは token も入る
- `~/.config/pi/agent/settings.json`: pi が、読んだ更新履歴などの状態も書き込む

下の 2 件は `merge = true` で、repo の file に書いた項目だけを持つ。アプリが足した項目は残る。その項目をアプリの中で変えても、次の適用で repo の値に戻る。pi が選ぶモデルだけは、無い時にしか書かない（`shared/pi-settings.defaults.json`）。

## 版の決め方

- 設定には `latest` と書き、実際の版は lock（`mise.lock`、`mise.gui.lock`、`locks/`）が決める。どのマシンも、CI も、image も、同じ版が入る
- 各マシンは勝手に版を上げない。週 1 回の `bump.yaml` が PR を作り、CI が通った版だけを入れる。手元では `mise run bump`
- 公開から 3 日たっていない版は使わない（`minimum_release_age`）。`blood`、`node`、`pi`、`oh-my-pi`、`viteplus` は除く。公開日を返さない `http:` の tool には効かない
- mise 本体は `min_version` で決める。`soft` は毎週上がり、古いと警告が出る。`hard` より古いと全ての mise が止まるので、新しい機能が要る時だけ手で上げる
- 配布された skill も commit で固定する。週 1 回の `bump.yaml` が、3 日以上前の commit に上げる。入っている commit が同じなら入れ直さない
- project の依存は `mdu` で上げる。書き換えるのは lockfile だけ。`--bump` で範囲も上げ、`--pr` で PR まで作る
- Homebrew は、`bf` が宣言した package を入れ、`bcf` が宣言に無いものを消す

## 決めた理由

### なぜ mise だけにしたか

chezmoi の symlink mode は、template、実行ファイル、暗号化ファイル、`private_` のファイルをコピーで置く。手元で直しても repo に反映されない。package、OS の設定、tool は既に mise が持っていて、chezmoi の script はその前後をつなぐだけだった。

引き換えに、mise の不具合で配置、package、tool が同時に止まりうる。版を固定し、CI が通った版にだけ上げる。

### `.env` は自分の場所だけで読む

どこでも読むのは `~/.env` だけ。project の `.env` は、自分の repo を置くフォルダ（`~/Developer/project` など）の下でだけ、自動で読む。知らない repo は、その外に clone する。

フォルダを足すときは、その直下に `mise.toml` を置いて信頼させる。フォルダ自体が repo なら `mise.local.toml` にし、`.git/info/exclude` に足す。信頼させるまで、その下では mise 経由の tool が失敗する。

```sh
printf '[settings]\nenv_file = ".env"\n' > ~/Developer/project/mise.toml
mise trust ~/Developer/project/mise.toml
```

2027-01-02 までは、グローバルの `env_file = '.env'` で全ての場所の `.env` を読んでいた。知らない repo の `.env` が `DYLD_INSERT_LIBRARIES` などを設定でき、中のコードを動かせるのでやめた。採らなかった案は 2 つ。

- `paranoid = ["env_files"]`（承認制）: `.env` を編集するたびに `mise trust` が要り、それまで mise 経由の tool が全て失敗する
- project ごとに `_.file = ".env"` を書く: 忘れると、bun などは `.env` より先に入っている `~/.env` の値を使い、別の Cloudflare account に deploy しうる

`yes` は設定しない。知らない repo の `mise.toml` まで信頼してしまう。

### 適用は `$HOME` から、`LC_ALL=C.UTF-8` で

Makefile と `install.sh` がそうする。`$HOME` から動かすのは、作業場所の `mise.toml` を混ぜないため。locale を固定するのは、外のコマンドの表示を英語に揃えるため。

収束は `mise dot status --missing` と `mise bootstrap plan --detailed-exitcode` の両方で見る。前者は package、file、service、firewall のずれを見ない。

### 画面は xrdp と X11

`xrdp + xorgxrdp + Xorg + XFCE` を使う。xrdp は Wayland を直に出せない。Full image も同じ構成で、container には systemd も display manager も無い。

### Git のアカウント

既定は、どの環境でも `budybye`。`~/Developer/dayjobdoor` と `~/Developer/boborder` の下だけ、git の `includeIf` と jj の `[[--scope]]` が切り替える。SSH は `github-dayjobdoor`、`github-boborder` という Host で分ける。gh だけは、まだ `boborder` が既定（[ROADMAP](../ROADMAP.md)）。

手元の操作は jj を使い、Git は remote と CI との受け渡しに残す。`jj push` は、送る前に gitleaks で調べる。

## Windows

package だけを入れる。設定ファイルは配らない。PowerShell は途中で開き直す（開き直さないと PATH が通らない）。

```powershell
winget install --id Git.Git -e
irm https://mise.run/powershell | iex
# ここで PowerShell を開き直す
git clone https://github.com/budybye/dotfiles.git $HOME\dotfiles
$env:MISE_CONFIG_DIR = "$HOME\dotfiles\config"
$env:MISE_TRUSTED_CONFIG_PATHS = "$HOME\dotfiles"
cd $HOME
mise bootstrap --dry-run # 入る物を見る
mise bootstrap -y
```
