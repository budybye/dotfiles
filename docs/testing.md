---
name: testing
description: 手元と CI の検査、リリースの流れ
---

# 検査とリリース

何を変えたら何を確かめるか、CI が何を見るか、版がどう出るか。

## ローカル検証

### 高速チェック

```bash
make check
make test
make verify
make doctor
make audit
mise run lint:docs
mise run lint:workflows
mise run lint:shell
mise run lint:config
```

- `make check`: `mise dot status` で、配置したファイルの状態を見る。ずれがあっても失敗しない
- `make diff`: 適用すると変わるものを、配置は行の差分で、package と OS の設定は一覧で出す。何も変えない
- `make test`: `tests/dotfiles.sh` が、作業ツリーの内容を一時的な HOME に配置し、切れたリンク、実行権限、役割ごとの分離を確かめる。package、tool、秘密の復号は対象外
- `make test-server`: 使い捨ての Multipass VM を作り、CI の `lxd` と同じ `tests/server.sh` を動かして消す。メモリ 4 GB とディスク約 10 GB を使う。`KEEP=1` を付けると、調べるために VM を残す
- `make verify`: 配置のずれ（`mise dot status --missing`）か、package と OS の設定に適用していない変更（`mise bootstrap plan`）があれば失敗する
- `make doctor`: ずれの原因と直し方を 1 行ずつ出し、1 件でもあれば失敗する。何も変えない。`make verify` では見えない、未導入の tool、zsh の plugin の版、`server` の sshd と firewall、`rdp` の xrdp も見る（`server` では sudo を使う）
- `make audit`: `mise audit` で導入中の tool の既知の脆弱性を調べ、1 件でもあれば失敗する（修正版が未公開のものも含む。CI では実行しない）
- `mise run lint`: 下の `lint:*` を並べて動かす。Linux が要る `lint:cloud-init` は含まない
- `mise run lint:docs`: 文書のリンク、見出し、パス、コマンド名が実在するか調べる
- `mise run lint:workflows`: workflow を arbitre、Dockerfile を hadolint で調べる
- `mise run lint:shell`: 追跡している shell script を shellcheck で調べる。zsh は構文だけを見る
- `mise run lint:config`: mise の版（`min_version`）、base image の digest、sheldon の plugin が固定されているか、SSH の公開鍵の写しが揃っているかを調べる
- `mise run lint:pi`: pi の、秘密を伏せる拡張の test
- `mise run lint:cloud-init`: `cloud-init/` を公式の schema で調べる。非推奨の書き方も失敗にする。cloud-init と netplan が入った Linux で動かす（macOS では動かない）

agent が変更を実際に動かして証拠を残すときは、`.agents/skills/verify-dotfiles/` の skill を使う。写しの repo と使い捨ての HOME で動かし、本物のマシンは変えない。

`make test` と `lint:*` は、CI の `lint.yaml` が全 branch の push で動かすものと同じです。

秘密情報が必要な処理は、CI や共有ログへ passphrase・token を出力しません。

### 初期化の検証

`make init` は disposable な macOS / Ubuntu 環境で実行します。

```bash
make init
```

初期化後に最低限確認するもの:

```bash
make doctor
make verify
mise config ls
```

### zsh の起動時間

`.zshrc` / `.profile` / `.zlogin` を変えたら、PATH を最小にした環境で `hyperfine` を使い、前後の値を比べる。`-l -i` は `.zlogout`（`x` の表示で約 1 秒）の時間を含む。

```bash
E="env -i HOME=$HOME USER=$USER TERM=xterm-256color PATH=/usr/bin:/bin:/usr/sbin:/sbin /bin/zsh"
hyperfine -N --warmup 3 --runs 12 "$E -i -c exit" "$E -l -i -c exit" "$E -l -c true"
```

`-l -c exit` は終了コードが 1 になる（`.zprofile` の最後のコマンドの値が残る）ので、計測には `-c true` を使う。

| 日付 | 変更 | `-i -c exit` | `-l -i -c exit` | `-l -c true` |
|---|---|---|---|---|
| 2026-12-08 | 変更前（ロード平均 4〜6） | 1.885 s ± 0.090 | 2.941 s ± 0.198 | 約 0.45 s（`time` の参考値） |
| 2026-12-08 | `eval "$(tool init)"` のキャッシュと `mkcert -CAROOT` の 1 回化（ロード平均 4） | 0.984 s ± 0.056 | 2.072 s ± 0.222 | 0.309 s ± 0.024 |
| 2026-12-08 | 上に加えて、uv / omp の補完を fpath のファイルにし、atuin / zoxide を `zsh-defer` で遅延 | 0.727 s ± 0.014 | 1.718 s ± 0.167 | 0.283 s ± 0.019 |

`.profile` だけの時間。AI エージェントの `bash --login -c` が、コマンドのたびに払う。

| 日付 | 変更 | bash | zsh |
|---|---|---|---|
| 2026-12-31 | 変更前（何も読まない bash は 9 ms） | 198 ms ± 5 | 187 ms ± 3 |
| 2026-12-31 | `mkcert` を起動しない。directory と file は、無い時だけ作る | 32 ms ± 6 | 28 ms ± 3 |

- キャッシュは `$XDG_CACHE_HOME/zsh/init/`（`.zshrc` の `_zsh_cached_eval`）。実行ファイルが新しいか、mise の installs に新しい版が入ると作り直す。`mise dot apply` のたびに `post-dotfiles` hook が消す。
- 補完は `$XDG_CACHE_HOME/zsh/completions/_uv`・`_omp`（`_zsh_refresh_completion`）。起動時には作らず、最初のプロンプトの後に更新する。新しい版の補完は次のシェルから効く。`mise dot apply` では消さない。
- atuin / zoxide の init は `sheldon/plugins.toml` の `zsh-defer` で、最初のプロンプトの後に評価する（vim-mode・fzf より前の順序は変えない）。
- `brew shellenv` と `thefuck --alias` も `_zsh_cached_eval` でキャッシュする（`thefuck` はさらに `zsh-defer` で遅延評価）。`~/.config/vite-plus/env` の POSIX 文字列展開は、長い `PATH` の zsh で 2 秒超かかるため `path` 配列操作に置き換えた（対話起動の平均が 2.24 秒 → 0.64 秒に短縮）。
- キャッシュしないもの: `mise activate`（PATH を含む）、`sheldon source`（plugins.toml を含む）。
- 残る遅さ: `atuin uuid`（約 0.12 秒、遅延になったが初回のプロンプト直後に走る）、`mise hook-env`（約 0.6 秒）、`sheldon source`、`.zlogin` の Node 製の表示。

## 変更種別ごとの検証

| 変更 | 必須確認 |
| --- | --- |
| dotfiles 配置 / `dotfile_groups` | `make test`、`make check`、`make verify` |
| shell / lifecycle script | `bash -n` または `zsh -n`、対象範囲の `shellcheck`、`make test` |
| package / Mise profile | `mise config ls`、対象 profile の bootstrap status、platform matrix |
| `secrets/*.age` | 平文を repo に作らないこと、`gitleaks git .`、秘密情報を含まないログ |
| Dockerfile / Compose | `make docker-build` または `make up`、起動後の service smoke test（build は GitHub 上の `DOTFILES_REF`、既定 `main` を clone するため、未 push の変更は対象外） |
| VM / cloud-init | 対象環境で create → provision 完了 → OS / service の確認 |
| GitHub Actions workflow | YAML 構文、変更 job の実行、失敗時の log / summary |
| docs / path rename | 全リンク、実在パス、README / ROADMAP の参照 |

この表の確認は手動です。CI が実行するのは下の表の job、tag / 日次の image build、push ごとの lint（`lint.yaml`）と secret scan（`secrets.yaml` の gitleaks）だけです。外部 URL の検査（`lychee`）は workflow にも Make target にもありません。

## CI 検証境界

`.github/workflows/test.yaml` は main push と手動（`gh workflow run test.yaml --ref <branch>`）で動き（`pull_request` なし。手動の実行はリリースしない）、`paths-ignore` の `docs/**` と repo 直下の `*.md`（`README.md` など）の変更だけでは動きません。`*` は `/` を含まないため、それ以外の場所の `*.md`（`home/` 配下の `AGENTS.md` など）の変更では動きます。主な job は次の境界を検証します。

| Job | 環境 | 検証 |
| --- | --- | --- |
| `ubuntu` | Ubuntu 26.04（amd64 / arm64） | `make init`。`.github/scripts/ci-check-apply.sh` で、2 回目も成功し、tool の欠け、適用していない変更、file のずれが無いことを見る。`ci-make-init.sh` で包み、33 分で終わらなければ process の状況を注釈に出して失敗にする |
| `debian` | Debian 13 の最小 image（docker run） | curl・sudo が無い root から `make init` と同じ検査（amd64 / arm64） |
| `darwin` | macOS | `make init` と同じ検査 |
| `lxd` | Ubuntu + LXD | cloud-init が警告なしで終わる、`make init` に要る tool と SSH の公開鍵がある（`.github/scripts/ci-cloud-init.sh`）。その後 `tests/server.sh` で `server` と `docker` の役割を適用し、SSH、firewall、公開 port を見る |
| `rpi` | Ubuntu arm64 + LXD | `cloud-init/user-data` で同じ検査 |
| `image` | Docker（amd64、手動で動かしたときだけ） | Full と Slim の image を build し、導入できていない tool と、SSH の host 鍵が無い（公開しない）。Slim は SSH で待ち受ける。Full は `tests/desktop.sh` で RDP のログイン、日本語入力、音、アプリの起動を見る |
| `windows` | Windows（arm64 / `windows-2025`） | `mise bootstrap --dry-run` で Winget の一覧を読める |

`ubuntu` と `darwin` は、最後に `mise dr` を出力します。job の結果には影響しません。`tag.yaml` は `test.yaml` 成功後に tag と release を作って `push.yaml` を起動します。`push.yaml` の日次 schedule は image を公開せず cache を更新するだけです。

## リリースの流れ

`main` への push（`test.yaml` の `paths-ignore`: `docs/**`・repo 直下の `*.md`・`README.md`。`*` は `/` を越えないため `home/` 配下の `*.md` は対象外）で次の順に実行する。

1. **`test.yaml`** — ubuntu amd64 / arm64・macOS で `make init`。debian の最小 image でも同じ。LXD は cloud-init の後に `tests/server.sh`、RPi は cloud-init の起動確認、Windows 2 ジョブは `mise bootstrap` の dry run、手動で動かしたときは Docker image の build も行う
2. **`tag.yaml`** — 上記と、同じ commit の `lint.yaml`、`secrets.yaml` が成功した時のみ（`workflow_run`）。対象コミットに semver タグが無ければパッチ +1 の `X.Y.Z`（`MIN_VERSION` のほうが新しければ、その版。major と minor はこれで上げる）を付与し GitHub Release を作成
3. **`push.yaml`** — semver タグの push 時、または `tag.yaml` 成功後の `workflow_dispatch` で GHCR に build & push（`0.8.123` / `0.8` / `latest`）

補足:

- **バージョンの単一ソース**は git の semver タグ。`make version` は `git describe` を表示する（`Makefile` の `DOTFILES_VERSION` はタグから導出）
- **`tag.yaml` はリリース作成後に `gh workflow run push.yaml --ref <tag>` を実行** — tag push イベントだけに依存しない
- **`push.yaml` は `main` 単独 push では走らない** — `latest` と Release 済みイメージのズレを防ぐ
- **`schedule`（毎日）** — プラットフォーム・flavor 別の GitHub Actions BuildKit キャッシュ更新のみ。`latest` / semver タグは付けない。concurrency は `scheduled-cache-refresh` で `workflow_dispatch`（main）と分離
- **`lint.yaml`** — 全 branch の push で `lint/` を実行。文書のリンク、見出し、パス、`make` / `mise run` の名前（外部 URL は見ない）、workflow（arbitre）、Dockerfile（hadolint。除く規則と理由は `.hadolint.yaml`）、shell script（shellcheck）、cloud-init（公式の schema）
- **`audit.yaml`** — 週 1 回、`mise audit` の結果を GitHub の Code scanning に送る。修正版がまだ無い件もあるので、見つかっても失敗にしない。新しい件は Security の画面に出る。同じ時に `lint/archived` が、更新の止まった repo と Homebrew の package を探し、新しく見つかると失敗する。使い続けるなら `KNOWN` に理由を書く
- **`bump.yaml`** — 上げる前と後で `mise audit` を比べ、増えた脆弱性を PR の本文に書く
- **`tests/plan.sh`** — `lint.yaml` が動かす。役割の組み合わせごとに `mise bootstrap plan` を作り、設定を読めることと、選んでいない役割の物が混ざらないことを見る
- **`secrets.yaml`** — 全 push で gitleaks（バージョンとチェックサム固定）が履歴全体を検査。履歴に残る既知の検出は `.gitleaksignore` に列挙してあり、新しい検出だけが失敗になる。ローカルは `gitleaks git .`
- **アクションは commit SHA で固定**し、`.github/dependabot.yml` が週次で更新 PR を出す
- 非 semver タグ（例: `push`）は `tag.yaml` の対象外。リモートに上げないこと

## 失敗した時の見る順

1. 失敗した job の最初のエラーと、step summary を見る
2. 手元なら `make doctor` で、ずれの原因を見る
3. `mise config ls` で、読まれている役割と OS の設定を確かめる
4. 再現した log を残す時は、秘密を消す
