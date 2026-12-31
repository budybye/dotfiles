---
name: architecture
description: dotfiles アーキテクチャ・詳細設計
---

# アーキテクチャ設計 - dotfiles

## プロジェクト概要

このリポジトリは、**mise** だけで dotfiles、package、OS の設定、tool を管理します。macOS と Ubuntu の設定ファイルを統合管理し、セキュリティとクロスプラットフォーム対応を重視しています。

## 設計方針

### アーキテクチャ原則

1. **セキュリティ優先設計**

   - 機密情報の暗号化（age）
   - Bitwarden desktop は macOS の任意パッケージ
   - SSH 鍵の安全な管理

2. **クロスプラットフォーム対応**

   - OS 固有設定の分離
   - `MISE_ENV` で選ぶ役割による制御
   - XDG Base Directory Specification 準拠

3. **保守性と拡張性**
   - 明確なディレクトリ構造
   - モジュール化された設定
   - 一貫した命名規則

### ディレクトリ設計

詳細は[ディレクトリ構成](./directory.md)を参照してください。

- `home/`: どのマシンにも配る設定ファイル
- `home-{macos,linux}/`: その OS にだけ配る設定ファイル
- `home-{ssh,secrets,rdp}/`: `MISE_ENV` で選んだマシンにだけ配る設定ファイル
- `mise-config/`: mise の設定。`~/.config/mise` からリンクする
- `secrets/`: age で暗号化した `.env` と SSH 秘密鍵
- `docs/`: プロジェクトドキュメント
- `.devcontainer/`: 開発環境設定
- `cloud-init/`: クラウド初期化設定

### セキュリティ設計

- **暗号化した file**: `secrets/*.age`（age の passphrase 暗号）。`mise run secrets:unlock` で復号する。導入や更新では自動で動かない
- **Mise runtime secrets**: direct age の identity パスを `age.key_file`（`~/.config/age/mise.txt`）で設定済み。age 暗号化した env 値はまだ使っていない（ROADMAP M2）
- **GitHub tokens**: CI の `MISE_GITHUB_TOKEN`（repo secret、権限なし。Docker build にも BuildKit secret として渡す）、local の `gh` credential fallback
- **アクセス制御**: ファイル属性による権限管理

詳細は [セキュリティ](security.md) を参照。

### 環境ごとの境界
- profile は `MISE_ENV` で選ぶ（「Bootstrap and profile boundaries」）。CI は画面、Docker、RDP を含む全部を入れて確かめる
- Docker は SDDM と private key、GitHub token、Mise age identity を持たない
- 詳細な順序と未完了項目は [ROADMAP.md](../ROADMAP.md) に記録する

### クロスプラットフォーム設計

- **OS の違い**: mise の `auto_env` と `env_conf_d`（`mise-config/miserc.toml`）が、`config.<os>.toml` と `conf.d/*.<os>.toml` を選ぶ
- **役割の違い**: `MISE_ENV` で選ぶ。`ssh` と `secrets` を選ばない CI、Docker、クラウドの環境には、SSH の設定も鍵も配られない
- **テンプレートは使わない**: 配る file はそのままの形で置く。OS で変わる物は `home-<os>/` に分けるか、shell の中で `uname` を見る

#### XDG Base Directory Specification

設定ファイルの配置は [XDG Base Directory Specification](https://specifications.freedesktop.org/basedir/latest/) に沿う。このプロジェクトでは設定ファイルを `home/.config/` に置き、`XDG_CONFIG_HOME` の値にかかわらず常に `~/.config` へ配置する。

## 技術スタック

詳細は[技術スタック](./tech.md)を参照してください。
参照リンクの `active / optional / legacy` タグは補助情報で、採用判断の正本は `docs/tech.md` と実設定ファイル（`mise-config/conf.d/tools.unix.toml` など）です。

### コア技術

- **Mise**: dotfiles の配置、ツール、package bootstrap、GitHub token resolution
- **Age**: `secrets/*.age` の passphrase 暗号と Mise direct-age
- **XDG Base Directory**: 設定ファイル標準

### 対応環境

- **macOS**: Sequoia (15.0+)
- **Ubuntu**: 26.04 LTS
- **Docker**: コンテナ化環境
- **Multipass**: 軽量 VM 管理

## Makefile 設計

Makefile は dotfiles、開発環境（Docker / Multipass）、関連インフラのカテゴリ化されたコマンドインターフェースです。
ターゲット一覧と説明の正本は Makefile の `##` コメントで、`make help` で表示します。この文書には挙動に注意が必要なターゲットだけを「注意点」に書きます。

### 設計原則

- **カテゴリ化**: `##@` 見出しで一般操作、セットアップ、開発、Docker、VM、Git、セキュリティ、クリーンアップ、情報表示に分ける
- **安全な実行**: `.SHELLFLAGS := -ceuo pipefail` で失敗を握りつぶさない
- **設定可能な変数**: Docker は `DOCKER_*`、Multipass は `MP_*` を Makefile 先頭で定義する（値の正本は Makefile）。`DOCKER_*` は環境変数・引数で上書きできる
- **バージョン**: `DOTFILES_VERSION` は `git describe` の最新 semver タグ（無ければ `dev`）で、CI の `tag.yaml` と同じ系列

### 注意点

- `make test` / `make verify`: どちらも age passphrase は不要。`make test` は一時的な HOME に配置して、リンク、権限、役割の分離を確かめる。`make verify` は、この HOME の配置のずれか、package と OS の設定に適用していない変更があると失敗する
- `make docker-build` / `make docker-slim-build`: `GITHUB_TOKEN` が必須（BuildKit secret として渡す）。ローカル build のみで、GHCR への push は CI が行う
- `make docker-run`: `docker-build` に依存し、ローカル build 済み image を `ubuntu-dev` として起動する。`make docker-ghcr-run` は公開済み image を pull して `ubuntu-dev-ghcr` として起動する。両者は同じ `DOCKER_PORTS`（`127.0.0.1:33389`）を使うため同時には起動できず、`.devcontainer/compose.yaml`（コンテナ名 `ubuntu-dev`、既定 33389）とも共存できない。`docker-pull` は同じ `$(DOCKER_IMAGE)` タグのローカル build を上書きする
- `make age-keygen`: Mise direct-age 用の raw identity を `~/.config/age/mise.txt` に生成する。`secrets/*.age` の passphrase とは別物で、既存ファイルがある場合は上書きせずに失敗する
- `make clean`: `clean-docker` に加え、`.git` と `.jj` を除くリポジトリ配下の `*.tmp` / `*.log` を削除する
- `make clean-docker`: 未使用のコンテナ・イメージ・ボリュームを prune する（ボリュームも消える）

## 開発ワークフロー

- **Makefile**: ビルド・管理スクリプト（設計は上記、ターゲット一覧は `make help` を参照）
- **GitHub Actions**: CI/CD 自動化
- **Dev Containers**: 開発環境のコンテナ化

## 関連ドキュメント

- [要件定義](./requirements.md)
- [ロードマップ](../ROADMAP.md)
- [技術スタック](./tech.md) - パッケージ管理
- [ディレクトリ構成](./directory.md) - 配置ルール

## 参考資料

- [Mise dotfiles](https://mise.jdx.dev/dotfiles.html)
- [Mise age secrets](https://mise.jdx.dev/environments/secrets/age.html)
- [Mise GitHub tokens](https://mise.jdx.dev/dev-tools/github-tokens.html)

## Bootstrap and profile boundaries

`make init` is the compatibility entry point:

```text
install.sh → scripts/install-mise.sh → ~/dotfiles と ~/.config/mise のリンク → mise bootstrap (package、OS の設定、dotfiles) → final hook (tool、skill)
```

| Machine | `MISE_ENV` |
|---|---|
| own Mac | `ssh,secrets,appstore` |
| Ubuntu or Debian desktop, CI on Linux, Full image | `gui,docker,rdp` |
| Linux VM reached over SSH | add `server` |
| macOS CI, Slim and Dev images, CLI-only Linux | unset |

The OS part (`config.linux.toml`, `config.macos.toml`) is always applied. The choice is saved in `~/.config/mise/miserc.local.toml` on the first run. A failing package or OS setting fails the whole run; failing tools and skills only warn, and CI turns a missing tool into a failure (`.github/scripts/ci-check-apply.sh`).

## Ownership

Mise owns everything: dotfile placement, tool versions, OS packages, macOS UI defaults, agent skills, Windows packages, GUI apps, external repositories and GitHub token resolution.

| Part | Defined in |
|---|---|
| Dotfile placement | `[dotfile_groups.*]` in `mise-config/conf.d/dotfiles.unix.toml` and `mise-config/config.<name>.toml` |
| Packages and OS settings | `[bootstrap.*]` in `mise-config/config.<name>.toml` |
| Tools | `mise-config/conf.d/tools.unix.toml`, `mise-config/config.gui.toml` |
| External repositories | `[bootstrap.repos]`, pinned by commit |
| Secrets | `secrets/*.age`, decrypted only by `mise run secrets:unlock` |

Files are symlinked into the home directory, so edits show up as changes in this repository. `~/.ssh/authorized_keys` and `~/.config/npm/npmrc` are copied instead. No Mise env value is age-encrypted yet. The Mise runtime age key and the passphrase of `secrets/*.age` stay independent.

`.chezmoiversion` (`99.0.0`) stays in the repository root so that a machine still on the old chezmoi setup stops instead of applying a tree it cannot read.

## 設計の理由

chezmoi から mise へ移したとき（2026-12）に決めたことのうち、設定やコードを見ても分からないもの。個々の設定の理由は、その file のコメントに書く。

### なぜ mise だけにしたか

chezmoi の symlink mode は、template、実行ファイル、暗号化ファイル、`private_` のファイルをコピーで置く。手元で直しても repo に反映されない。package、OS の設定、tool は既に mise が持っていて、chezmoi の script はその前後をつなぐだけだった。

引き換えに、mise の不具合で配置、package、tool が同時に止まりうる。版を固定し、CI が通った版にだけ上げる。

### マシンごとの差のつけ方

上から順に選ぶ。template は最後の手段にする。mise の `template` も実ファイルを書くので、使うと編集が repo に戻らない。

1. tool 自身の条件分岐（git の `includeIf`、ssh の `Match`、mpd の `include`）
2. OS か役割の directory（`home-<名前>/`）
3. mise の `variants`
4. repo に入れない local ファイル
5. template

### 名前の制約

- mise の設定の directory を `mise/` や `.config/mise/` にしない。mise が、この repo 自身の設定として読んでしまう
- 役割に `debian`、`wsl`、`linux` などの名前を付けない。`auto_env` が使う名前で、`debian` は Ubuntu でも有効になる

### 実ファイルで置く 2 件

- `~/.config/npm/npmrc`: 各マシンの token が書き込まれる
- `~/.ssh/authorized_keys`: repo の編集ミスで、SSH に入れなくなるのを防ぐ

### 適用のしかた

- `$HOME` から、`LC_ALL=C.UTF-8` で動かす（Makefile と `install.sh` がそうする）。mise は `ufw` の英語の表示を読むので、日本語の locale では firewall が毎回「ずれている」と判定される。`$HOME` から動かすのは、作業場所の `mise.toml` を混ぜないため
- 収束は `mise dot status --missing` と `mise bootstrap plan --detailed-exitcode` の両方で見る。前者は package、file、service、firewall のずれを見ない

## Machine profile and GitHub identity

- There is no hostname → profile map. Each machine saves its own `MISE_ENV`; the Linux GUI is installed only when it includes `gui`.
- git / jj default to `budybye` in every environment, CI and containers included; `~/Developer/dayjobdoor` and `~/Developer/boborder` switch identity through git `includeIf` and jj `[[--scope]]`, with SSH Hosts `github-dayjobdoor` / `github-boborder`. gh `hosts.yml` lists `budybye`, `dayjobdoor` and `boborder` with active user `boborder`; switch with `gh auth switch`. ROADMAP wants `budybye` as the gh default account (still open: the tracked `hosts.yml` has `user: boborder`) and says the default account must not be chosen by a path-based `includeIf`; that already holds, because `includeIf` only applies the org identities under `~/Developer/{dayjobdoor,boborder}`. The `dayjobdoor` key pair is tracked like the other accounts: the public key (`id_ed25519_dayjobdoor.pub`) and the age-encrypted private key (`secrets/id_ed25519_dayjobdoor.age`).

## VCS boundaries

- jj is the preferred local VCS; colocated Git remains for remotes, CI, and compatibility.
- `home/.local/bin/jjj` owns the repository-specific jj workflow.
- Detailed implementation order belongs in `ROADMAP.md`, not in this architecture reference.

## Remote desktop boundary

Ubuntu full GUI uses `xrdp + xorgxrdp + Xorg + XFCE`. The Docker Full image uses the same path (`EXPOSE 3389`, published on `127.0.0.1` by `make docker-run`); the Slim image Dockerfile installs no xrdp (`EXPOSE 22`). There is no systemd in containers and no native Wayland xrdp path. SDDM is only a local-login choice, never an xrdp prerequisite.
