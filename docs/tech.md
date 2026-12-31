---
name: tech
description: 技術スタック パッケージ管理 ライブラリ説明
---
# 技術スタック - dotfiles

## ドキュメント方針

- このファイルは「実際に使っている技術と管理元」を記載する
- 詳細な手順と文書索引は `../README.md`、参照リンク集は `references.md` に集約する
- `references.md` のタグ（`active` / `optional` / `legacy`）は参照の温度感を示す補助情報で、採用判断の正本は本ファイルと設定ファイルに置く
- source of truth は次の4つ
  - `mise-config/conf.d/tools.unix.toml`（ツール定義）
  - `mise-config/conf.d/settings.toml`（mise 設定）
  - `mise-config/config.{macos,appstore,linux,gui,docker,rdp,server,windows}.toml`（`mise bootstrap`: package と OS の設定）
  - `home/.config/aquaproj-aqua/aqua.yaml`

## コア技術

- **Mise**: dotfiles の配置、OS のパッケージと設定、言語ランタイムと CLI の統合管理
- **Homebrew / APT / Winget**: OS のパッケージ管理。全て `mise bootstrap` が入れる
- **Aqua**: 宣言的な追加 CLI 管理
- **Cargo / npm / Go / Python**: 言語別 CLI 配布

## 対応 OS・プラットフォーム

- **macOS Sequoia**
- **Ubuntu 26.04 LTS** (Docker image・GitHub Actions runner で確認済み。CI の範囲は [testing.md](testing.md) の表。OrbStack は image ピン未指定)
- **Docker / Dev Container**
- **Windows 11**: Winget の一覧（`config.windows.toml`）だけ。設定ファイルは配らない。2026-12-31 に実機で導入した。CI は dry run で一覧を読めることまで確かめる

## パッケージ管理

### Mise（主軸）

- **ツール定義**: `mise-config/conf.d/tools.unix.toml`（数は `mise ls`。コメントアウト行は再有効化用に残す。macOS で動かない `ttyd` / `fish-shell` は `os = ["linux"]` で Linux のみ）
- **設定**: `mise-config/conf.d/settings.toml`。`config.toml` は `min_version` と shell alias
- **運用**:
  - ほぼ全て `latest` 指定。`lockfile = true`（`~/.config/mise/mise.lock` は `mise-config/mise.lock` への symlink で、pipx 系と npm 系の依存は隣の `locks/` に入る。新規マシン・CI・Docker も lock の版を入れ、checksum があるものは照合する。対象は `lockfile_platforms` の macOS arm64 / Linux x64・arm64。自動更新や `mise up` はリポジトリの差分になるので commit する）
  - `minimum_release_age = "3d"`（公開から 3d 未満の版は採用しない。リリース日を返さない `http:` tool には効かない。`node` / `pi` / `oh-my-pi` / `viteplus` は除外）
  - mise 本体と tool は、各マシンでは自動更新しない。週 1 回の `bump.yaml`（手元では `mise run bump`）が版を上げる PR を作る。mise 本体の版は `config.toml` の `min_version` で、`soft` は毎週上がって警告だけ、`hard` より古いと全ての mise が止まる。`make init`、`make update`、`make apply` が `scripts/install-mise.sh` で `soft` の版に揃える
  - project の依存は `mdu`（`mise deps upgrade --minimum-release-age 3d`）で上げる。npm・pnpm・Bun・Yarn・uv・Cargo・Go・Bundler の lockfile に対応し、書き換えるのは lockfile だけで、導入はしない。`mdu npm --bump` で `package.json` の範囲も上げ、`--pr` で PR まで作る
  - グローバルの `env_file = '.env'` を設定している（意図的）。cwd と全ての親ディレクトリの `.env` を読み（近い方が勝つ。`mise.toml` は不要）、全ての `[env]` の後に適用して上書きする。trust 確認も変数の絞り込みも無く、`LD_PRELOAD` / `NODE_OPTIONS` 等も通るため、clone した未信頼 repo の `.env` も自動で export される。cwd が `$HOME` 配下なら `~/.env`（`secrets/env.age` から `mise run secrets:unlock` が配置。age パスフレーズ暗号で公開 repo にあり、守るのはパスフレーズのみ）も読む。mise は dotenv を復号できない。トップレベルの `env_file` キーは deprecated（2027.4.0 で削除予定）だが `[settings]` の形式は対象外。project の `.env` が何もせずに効くことを優先し、次の 2 案は採らなかった（2026-12-29）: 承認制の `paranoid = ["env_files"]` は、`.env` を編集するたびに `mise trust` が要り、それまで mise 経由の tool が全て失敗する。`~/.env` だけを名指しで読む案は、project ごとに設定が要る。`yes` は設定しない（未信頼の `mise.toml` を自動 trust してしまうため）。リポジトリ直下 `mise.toml` の `[env] _.file = '.env'` はコメントアウト中で何も足さない
  - `activate_aggressive = false`（毎プロンプトで tool の PATH を先頭へ戻さない。venv 等が足した PATH を潰さないため）
  - 慣習的バージョンファイル（`.nvmrc` 等）は node / python / ruby / go のみ有効。`legacy_version_file` / `asdf_compat` は廃止済みで使わない
  - バックエンド: `cargo.binstall = true`、`pypi.uvx = true`、`npm.package_manager = "aube"`（依存まで lock できる）
  - `http:` バックエンド: `http:coderabbit`（公式 `install.sh` の代替）。coderabbit は `releases/latest/VERSION` で版を解決し `checksum_expr` で `SHA256SUMS` を照合。署名検証とリリース日（`minimum_release_age`）は効かない。対象は macOS / Linux（x64・arm64）で、Windows は `tools.unix.toml` を読まないため対象外。`make init` と devcontainer ビルドは 1 回あたり約 41 MBのダウンロードが増え、一過性の失敗があっても `hooks.unix.toml` の final hook が 2 回試して警告に留め、残りのツールは入る（`mise install` の再実行で復旧）
  - Rust は `rust.cargo_home` / `rust.rustup_home` を XDG（`~/.local/share`）に固定
  - mise 本体は `scripts/install-mise.sh` が、公式の binary を `scripts/mise.sha256` と照らして入れる。age は他の tool と同じく `mise.lock` の版で入る。Intel の Mac は対象外

### mise bootstrap（macOS / Linux パッケージ）

- **設定**: `mise-config/config.<名前>.toml`。OS の分（`macos`、`linux`、`windows`）は `miserc.toml` の `auto_env` が選び、役割の分（`gui`、`docker`、`rdp`、`server`、`appstore`）は `MISE_ENV` で選ぶ
- **役割**:
  - `[bootstrap.macos.*]`: キーボード・トラックパッド・Dock・Finder・`defaults` の設定
  - `[bootstrap.packages]`: `apt:`（Linux）、`brew:` / `brew-cask:`（macOS）、`mas:`（`appstore` の役割）。OS は file で分け、値は全て `"latest"`
- **適用**: `make init`（`install.sh`）、`make update`、`make apply` が `mise bootstrap` を呼ぶ。package と OS の設定の失敗は全体の失敗にし、tool と skill の失敗は警告にする。設定で書けない処理は `mise-config/tasks/setup/` にあり、hook から呼ばれる
- **Homebrew の alias**: `bf` は宣言した package を入れ、`bcf` は宣言に無い formula を消す（`mise bootstrap packages`）

### Windows

- 設定: `mise-config/config.windows.toml`
- 使い方: git と mise を入れ、PowerShell を開き直してから（開き直さないと PATH が通らない）、clone して適用する。設定ファイルは配らない

```powershell
winget install --id Git.Git -e
irm https://mise.run/powershell | iex
# ここで PowerShell を開き直す
git clone https://github.com/budybye/dotfiles.git $HOME\dotfiles
$env:MISE_CONFIG_DIR = "$HOME\dotfiles\mise-config"
$env:MISE_TRUSTED_CONFIG_PATHS = "$HOME\dotfiles"
cd $HOME
mise bootstrap --dry-run # 入る物を見る
mise bootstrap -y
```

- 配布 skill の一覧は `mise-config/agents.yaml`（`setup:skills` が、変わったときだけ入れる）。Windows には入れない

### Aqua（補助）

- **設定ファイル**: `home/.config/aquaproj-aqua/aqua.yaml`
- **役割**: 宣言的な追加 CLI 配布管理
- **現在の定義**:
  - `b3nj5m1n/xdg-ninja@v0.2.0.2` (XDG Base Directory チェックツール)
- **特徴**:
  - checksum 検証は `aqua.yaml` 内でコメントアウトされており、現在は無効
  - 現在は少数のツールだが、将来の拡張を見込む

## 実際に利用している主要カテゴリ

### シェル・ターミナル

- **zsh**（デフォルト）
- **bash**（互換用）
- **starship**（プロンプト）
- **sheldon**（zsh プラグインマネージャー）
- **zellij**（ターミナルマルチプレクサ。不採用。設定だけ残す）
- **herdr**（ターミナルマルチプレクサ。要るときに `herdr` で起動する。shell からの自動起動は 2026-12-29 に廃止）
- **atuin**（シェル履歴）
- **zoxide**（スマート cd）
- **fzf**（ファジー検索）
- **bat**（cat 拡張）
- **fd**（find 拡張）
- **rg**（ripgrep）
- **lsd**（ls 拡張）
- **bottom**（システムモニタ）
- **ghostty / ratty**（ターミナルエミュレータ。ghostty は macOS の cask と Ubuntu の apt、ratty は `tools.unix.toml`）
- **fish**（Linux のみ。`tools.unix.toml` で `os = ["linux"]`）

### 開発・CI/CD

- **git / gh / ghq**
- **jj / jjui / jj-starship**（Jujutsu バージョン管理）
- **delta**（diff ビューア）
- **lazygit / lazydocker**（TUI）
- **git-lfs**（`git/config` の `filter "lfs"` が使う。mise で管理）
- **docker / devcontainer-cli**
- **act**（GitHub Actions ローカル実行）
- **task**（Taskfile / make 代替。導入のみで `Taskfile.yml` は無く、実体は Makefile）
- **pre-commit**
- **pi / oh-my-pi（omp）**（コーディングエージェント。設定は `home/.config/pi/`・`omp/`）
  - pi 拡張 `home/.config/pi/agent/extensions/secrets/`: omp の `secrets.enabled` に倣い、モデルへ送る payload（`before_provider_request`）と、自前のストリームを使うプロバイダ（agy の bridge など）向けの文脈（`context_with_system`）中の秘密値（名前に KEY / TOKEN / SECRET / PASSWORD などを含む 8 文字以上の環境変数と、主要なトークン形式）を `$$NAME_HASH$$` に置換し、`tool_call` の引数で元の値へ戻す。鍵は `~/.config/pi/agent/secret-placeholder.key`（状態ファイル。repo では管理しない）。単体テストは `bun test core.test.ts`（`make test` には含まれない）
- **lumen / octorus**（diff / PR レビュー TUI）
- **graphify**（コードベース知識グラフ。除外は、追跡していない `.graphifyignore`）
- **github actions（workflow）** — 下記「GitHub Actions パイプライン」

#### GitHub Actions パイプライン

`main` への push（`test.yaml` の `paths-ignore`: `docs/**`・repo 直下の `*.md`・`README.md`。`*` は `/` を越えないため `home/` 配下の `*.md` は対象外）で次の順に実行する。

1. **`test.yaml`** — ubuntu amd64 / arm64・macOS で `make init`。debian の最小 image でも同じ。LXD は cloud-init の後に `tests/server.sh`、RPi は cloud-init の起動確認、Windows 2 ジョブは `mise bootstrap` の dry run、手動で動かしたときは Docker image の build も行う
2. **`tag.yaml`** — 上記成功時のみ（`workflow_run`）。対象コミットに semver タグが無ければパッチ +1 の `X.Y.Z` を付与し GitHub Release を作成
3. **`push.yaml`** — semver タグの push 時、または `tag.yaml` 成功後の `workflow_dispatch` で GHCR に build & push（`0.8.123` / `0.8` / `latest`）

補足:

- **バージョンの単一ソース**は git の semver タグ。`make version` は `git describe` を表示する（`Makefile` の `DOTFILES_VERSION` はタグから導出）
- **`tag.yaml` はリリース作成後に `gh workflow run push.yaml --ref <tag>` を実行** — tag push イベントだけに依存しない
- **`push.yaml` は `main` 単独 push では走らない** — `latest` と Release 済みイメージのズレを防ぐ
- **`schedule`（毎日）** — プラットフォーム・flavor 別の GitHub Actions BuildKit キャッシュ更新のみ。`latest` / semver タグは付けない。concurrency は `scheduled-cache-refresh` で `workflow_dispatch`（main）と分離
- **`lint.yaml`** — 全 branch の push で `mise-tasks/lint/` を実行。文書のリンク、見出し、パス、`make` / `mise run` の名前（外部 URL は見ない）、workflow（arbitre）、Dockerfile（hadolint。除く規則と理由は `.hadolint.yaml`）、shell script（shellcheck）、cloud-init（公式の schema）
- **`secrets.yaml`** — 全 push で gitleaks（バージョンとチェックサム固定）が履歴全体を検査。履歴に残る既知の検出は `.gitleaksignore` に列挙してあり、新しい検出だけが失敗になる。ローカルは `gitleaks git .`
- **アクションは commit SHA で固定**し、`.github/dependabot.yml` が週次で更新 PR を出す
- 非 semver タグ（例: `push`）は `tag.yaml` の対象外。リモートに上げないこと

### クラウド・インフラ

- **cf**（Cloudflare 公式 CLI。Workers のデプロイも行う）
- **cloudflared**（Cloudflare Tunnel）
- **caddy**（Web サーバー・リバースプロキシ）
- **cfssl**（証明書管理）
- **serverless**

### セキュリティ

- **age**（暗号化）
- **bitwarden**
- **ssh**
- **trivy**（コンテナ脆弱性スキャン）
- **mkcert**（ローカル証明書）
- **shellcheck**（シェルスクリプト静的解析）

### 主要開発言語・ランタイム

Mise で管理する主要な言語および関連ツール。

- **JavaScript/TypeScript**: node, bun, pnpm
- **Python**: python, uv（パッケージマネージャー）, pipx, ruff
- **Go**: go
- **Rust**: rust, cargo-binstall
- **Java**: java

### その他のユーティリティ

- **データ・フォーマット**: jq, yq, fx, yamlfmt
- **ネットワーク**: xh, hurl, curl（システム）
- **ストレージ**: rclone, sqlite
- **ビルド**: ninja, conan
- **開発補助**: just, ast-grep, hyperfine, lychee, hadolint, pandoc, ffmpeg, neovim, micro, yazi, cheat
- **その他**: dust, scooter, fastfetch, checkmake, cowsay, topgrade, yt-dlp, mpv（`github:mpv-player/mpv` の公式 macOS ビルド。conda 版は Lua がなく yt-dlp で再生できない）, termshark, wtf

## 注意事項

- 具体的な「どのツールが有効か」はコメントアウト状態も含め `mise-config/conf.d/tools.unix.toml` と `mise-config/config.<名前>.toml` を優先する
- README は概要のみを保持し、ツール一覧の重複列挙はしない
- バージョンの厳密な固定値が必要な場合は、個別ファイル（`tools.unix.toml`, `aqua.yaml`）を更新する

## 関連ドキュメント

- [README](../README.md)
- [要件定義](./requirements.md)
- [アーキテクチャ](./architecture.md)
- [ディレクトリ構成](./directory.md)
- [環境差の注意点](./problems.md)
- [参考文献](./references.md)

## VCS / キーバインド / skill 運用

- jj をローカル操作の標準とし、Git は remote・CI・互換境界に残す。
- キーバインドは各アプリ設定と [DESIGN.md](../DESIGN.md)（キー所有権と配色の表）を正本とし、terminal → multiplexer → shell の順で競合を解消する。
- skill manager は一つを project owner にし、複数 manager に同名 skill を登録しない。認証情報は lock/report に保存しない。

ツール・package の実値は Mise / Aqua の設定ファイルを参照する。
