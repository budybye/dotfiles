---
name: testing
description: dotfiles のローカル・CI・環境別検証ガイド
---

# 検証ガイド

この文書は、Chezmoi、Mise、bootstrap、CI workflow の変更をどの境界で検証するかを定義します。

## 正本

- Make target: [`Makefile`](../Makefile)
- CI matrix: [`.github/workflows/test.yaml`](../.github/workflows/test.yaml)
- bootstrap / profile 境界: [`architecture.md`](architecture.md)
- OS / CI / Docker の責務: [`requirements.md`](requirements.md#プロファイル要件)
- 実際の package / tool 定義: `home/private_dot_config/mise.toml`（apt / brew / brew-cask）、`home/private_dot_config/Brewfile`（macOS の `bb` / `bcf` 用。bootstrap は適用しない）、`home/private_dot_config/mise/`、`home/.chezmoidata/packages.yaml`（Windows の winget / scoop のみ）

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

- `make check`: `chezmoi diff --exclude=encrypted,externals` で適用差分を確認（暗号化ファイル・external は除外）
- `make status`: `chezmoi status --exclude=encrypted,externals` で変更状態を確認（暗号化ファイル・external は除外）
- `make test`: 空の一時 destination に `chezmoi apply --dry-run --exclude=encrypted,externals` を実行する。`--source` や `--config` は渡さないため、chezmoi が既定で使う source（通常 `~/.local/share/chezmoi`。`~/dotfiles` はその symlink）と、この環境の chezmoi 設定（`.chezmoi.toml.tmpl` から生成された data）で、現在の OS / profile で適用対象の template を描画する。作業ツリーが別の場所にあるとそちらは検証されない。暗号化ファイルと external は除外し、描画エラーで失敗する。他 OS・CI・Docker 限定の template は対象外で、CI は `make test` を実行しない
- `make verify`: `chezmoi verify` で適用先が source と一致するか確認し、差分があれば失敗する（script の構文検証ではない）
- `make doctor`: Chezmoi の環境診断
- `make audit`: `mise audit` で導入中の tool の既知の脆弱性を調べ、1 件でもあれば失敗する（修正版が未公開のものも含む。CI では実行しない）
- `mise run lint:docs`: 文書のリンク、見出し、パス、コマンド名が実在するか調べる
- `mise run lint:workflows`: workflow を arbitre、Dockerfile を hadolint で調べる
- `mise run lint:shell`: 追跡している shell script を shellcheck で調べる。`.tmpl` と zsh の file は対象外
- `mise run lint:config`: mise の版（`min_version`）と base image の digest が固定されているかを調べる
- `mise run lint:cloud-init`: `cloud-init/` を公式の schema で調べる。非推奨の書き方も失敗にする。cloud-init と netplan が入った Linux で動かす（macOS では動かない）

`lint:*` は、CI の `lint.yaml` が全 branch の push で動かすものと同じです。

秘密情報が必要な処理は、CI や共有ログへ passphrase・token を出力しません。

### 初期化の検証

`make init` は disposable な macOS / Ubuntu 環境で実行します。

```bash
make init
```

初期化後に最低限確認するもの:

```bash
chezmoi doctor
chezmoi diff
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

- キャッシュは `$XDG_CACHE_HOME/zsh/init/`（`.zshrc` の `_zsh_cached_eval`）。実行ファイルが新しいか、mise の installs に新しい版が入ると作り直す。`chezmoi apply` のたびに `.chezmoiscripts/run_after_clear-init-cache.sh` が消す。
- 補完は `$XDG_CACHE_HOME/zsh/completions/_uv`・`_omp`（`_zsh_refresh_completion`）。起動時には作らず、最初のプロンプトの後に更新する。新しい版の補完は次のシェルから効く。`chezmoi apply` では消さない。
- atuin / zoxide の init は `sheldon/plugins.toml` の `zsh-defer` で、最初のプロンプトの後に評価する（vim-mode・fzf・zsh-z より前の順序は変えない）。
- キャッシュしないもの: `mise activate`（PATH を含む）、`sheldon source`（plugins.toml を含む）、`thefuck --alias`（約 0.06 秒）。
- 残る遅さ: `atuin uuid`（約 0.12 秒、遅延になったが初回のプロンプト直後に走る）、`mise hook-env`、`sheldon source`、`.zlogin` の Node 製の表示。

## 変更種別ごとの検証

| 変更 | 必須確認 |
| --- | --- |
| template / `.chezmoiignore` / `.chezmoidata` | `make test`、`chezmoi execute-template`、`chezmoi diff` |
| shell / lifecycle script | `bash -n` または `zsh -n`、対象範囲の `shellcheck`、`make test` |
| package / Mise profile | `mise config ls`、対象 profile の bootstrap status、platform matrix |
| secrets / encrypted file | 平文を作らないこと、`chezmoi ignored`、秘密情報を含まないログ |
| Dockerfile / Compose | `make docker-build` または `make up`、起動後の service smoke test（build は GitHub 上の `DOTFILES_REF`、既定 `main` を clone するため、未 push の変更は対象外） |
| VM / cloud-init | 対象環境で create → provision 完了 → OS / service の確認 |
| GitHub Actions workflow | YAML 構文、変更 job の実行、失敗時の log / summary |
| docs / path rename | 全リンク、実在パス、README / ROADMAP の参照 |

この表の確認は手動です。CI が実行するのは `make init`（`GITHUB_ACTIONS=true` の 1 profile）、LXD の cloud-init 起動、tag / 日次の image build、push ごとの lint（`lint.yaml`）と secret scan（`secrets.yaml` の gitleaks）だけです。外部 URL の検査（`lychee`）は workflow にも Make target にもありません。

## CI 検証境界

`.github/workflows/test.yaml` は main push と手動（`gh workflow run test.yaml --ref <branch>`）で動き（`pull_request` なし。手動の実行はリリースしない）、`paths-ignore` の `docs/**` と repo 直下の `*.md`（`README.md` など）の変更だけでは動きません。`*` は `/` を含まないため、それ以外の場所の `*.md`（`home/` 配下の `AGENTS.md` など）の変更では動きます。主な job は次の境界を検証します。

| Job | 環境 | 検証 |
| --- | --- | --- |
| `ubuntu` | Ubuntu 26.04（amd64 / arm64） | `make init`（終了コードのみ）。`ci-make-init.sh` で包み、33 分で終わらなければ process の状況を注釈に出して失敗にする |
| `debian` | Debian 13 の最小 image（docker run） | git・curl・sudo が無い root から `make init`（終了コードのみ。amd64 / arm64） |
| `darwin` | macOS | `make init`（終了コードのみ） |
| `lxd` | Ubuntu + LXD | cloud-init が警告なしで終わる、xrdp が動く、SSH の公開鍵がある（`.github/scripts/ci-cloud-init.sh`。`make init` は実行しない） |
| `rpi` | Ubuntu arm64 + LXD | `cloud-init/user-data` で同じ検査 |
| `powershell` | Windows | Scoop で `curl` / `make` / `git` を入れるだけ（chezmoi は実行しない） |
| `windows` | Windows（arm64 / `windows-2025`） | checkout のみ（WSL は使わない） |

OrbStack の job は GitHub-hosted macOS の nested virtualization 制約により現在コメントアウトしています。物理 macOS self-hosted runner を導入した場合だけ復帰します。

`GITHUB_ACTIONS=true` のとき `run_once_after_watch.sh` が環境変数名と `mise dr` / `chezmoi doctor` の診断に加え、`xrp` を実行します。`xrp` は外部の XRPL サーバー（既定 `https://xrpl.ws`、`XRPL_SERVER` で変更可）へ JSON-RPC を送るため、CI がネットワーク越しの外部サービスに依存します。いずれも失敗は無視し（`|| true`）、結果は検証しません。`tag.yaml` は `test.yaml` 成功後に tag と release を作って `push.yaml` を起動します。`push.yaml` の日次 schedule は image を公開せず cache を更新するだけです。`ipfs.yaml` は pin だけで検証しません。

## Docker 検証

Docker build は Mise が GitHub metadata を取得できるよう token 経路を確認します。

```bash
make up
```

- token を `.env`、Dockerfile の `ARG` / `ENV`、image layer に保存しない
- Compose の localhost bind と RDP port を確認する（SSH port の行はコメントアウト中）
- Full image と CLI image の責務を混同しない

## 失敗時の確認順

1. 変更された正本ファイルと適用先を特定する
2. `chezmoi diff` と `chezmoi execute-template` の出力を確認する
3. `chezmoi ignored` で意図しない除外を確認する
4. OS、architecture、CI / Docker profile の分岐を確認する
5. CI では失敗した job の最初のエラーと step summary を確認する
6. 秘密情報を削除した再現ログだけを保存する

## 完了条件

- 変更に対応する最小の検証コマンドを実行した
- 変更した platform / profile の境界を検証した
- 失敗時のログに秘密情報が含まれていない
- README、architecture、tech、directory、security の参照が壊れていない
- workflow 変更では該当 job の実行結果を確認した

## 統合後の追加検証

- profile 変更: `mise config ls`、対象 platform の dry-run。package の状態確認は `mise bootstrap packages status`（Linux は apt、macOS は brew / brew-cask）。macOS の `Brewfile` は別に `brew bundle check --file ~/.config/Brewfile` で確認する
- xrdp / GUI 変更: Ubuntu VM と Docker を分けて session smoke test
- template 変更: `chezmoi execute-template`、`chezmoi verify`、`chezmoi diff`
- VCS / keybind / skill manager 変更: 実設定ファイルと対象 command の動作確認
