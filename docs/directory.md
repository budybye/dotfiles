---
name: directory
description: directory ファイル情報説明
---

# ディレクトリ構成 - dotfiles

リポジトリのディレクトリ構成は次のとおり。アプリごとの設定は多く、よく変わるので載せない。一覧は `git ls-files home` で見る：

```text
.
├── .agents/                        # AI エージェント用 skill
│   └── skills/
│       └── dotfiles/
│           └── SKILL.md            # dotfiles skill
├── .devcontainer/                  # Dev Container設定
│   ├── compose.yaml                # Docker Compose設定
│   ├── Dockerfile                  # Dockerイメージ定義
│   ├── slim.Dockerfile             # CLI 向け slim イメージ定義
│   ├── devcontainer.json           # Dev Container設定
│   ├── .dockerignore               # build context から .env を除外
│   ├── .env.example                # compose 用 .env の雛形
│   ├── entrypoint.sh               # コンテナ起動スクリプト
│   └── run.sh                      # ユーザー作成・認証設定（USER PASSWORD SUDO）
├── .github/                        # GitHub設定
│   ├── dependabot.yml              # GitHub Actions の SHA 固定を週次で更新
│   ├── release.yml                 # Release note の changelog 分類
│   └── workflows/                  # GitHub Actions（流れは docs/tech.md「GitHub Actions パイプライン」）
│       ├── bump.yaml               # 週次で tool の版を上げる PR を作る
│       ├── push.yaml               # semver タグ push → GHCR（latest はここだけ）
│       ├── lint.yaml               # push → 文書、workflow、Dockerfile、shell、cloud-init を検査
│       ├── secrets.yaml            # push → gitleaks で履歴全体を検査（既知は .gitleaksignore）
│       ├── tag.yaml                # test 成功後 → semver タグ + Release
│       └── test.yaml               # main push → インストール検証（paths-ignore は docs/** と直下の *.md のみ）
├── .zed/                           # Zed 設定
│   └── settings.json               # ファイル種別（dotfile 名 → 言語）の対応
├── assets/                         # 画像・テキスト素材
│   ├── PANNA.md                    # 般若心経
│   ├── avatar.png / bg.jpeg / icon.jpg / lisa.jpg / south-park.png  # 画像
│   ├── bookmarklets.md             # bookmarklet 集
│   ├── cat.txt                     # alias x が使う ASCII アート（`~/cat.txt` への配布は未実装）
│   ├── llms.txt                    # context7 の llms.txt リンク集
│   └── xrpl-logo.png / xrpl-symbol.jpg  # XRPL のロゴ
├── cloud-init/                     # クラウド初期化設定
│   ├── lxd.yaml                    # LXD設定
│   ├── multipass.yaml              # Multipass設定
│   ├── network-config              # ネットワーク設定
│   ├── orbstack.yaml               # OrbStack設定
│   ├── template.cfg                # テンプレート設定
│   └── user-data                   # ユーザーデータ
├── docs/                           # ドキュメント
│   ├── requirements.md             # 要件定義・ゴール
│   ├── architecture.md             # 詳細設計・アーキテクチャ
│   ├── testing.md                # 検証設計・テストガイド
│   ├── tech.md                     # 技術スタック・正本
│   ├── directory.md                # ディレクトリ構成・命名規則
│   ├── security.md                 # セキュリティ・秘密情報
│   ├── mise-migration.md           # chezmoi から mise への移行の設計（終わったら消す）
│   ├── problems.md                 # 環境差分・注意点
│   └── references.md               # 外部資料・参照リンク
├── DESIGN.md                       # ターミナルスタックのキーマップ設計
├── ROADMAP.md                      # 目標・進捗
├── home/                           # どのマシンにも配る。中の形がそのまま ~/ になる
│   ├── .agents/skills/             # 自作 skill（配布品は mise-config/agents.yaml）
│   ├── .config/                    # アプリの設定（XDG準拠）
│   ├── .local/bin/                 # 自作コマンド（jjj、playlist、sheldon-bump、ssh_setup、x、xrp）
│   ├── .aliases                    # エイリアス・関数
│   ├── .bash_profile / .bashrc     # Bash
│   ├── .profile                    # 共通の環境変数
│   └── .zshenv                     # ZDOTDIR を決める。残りの zsh 設定は .config/zsh/
├── home-linux/                     # Linux だけ（fcitx5、fusuma、mpd）
├── home-macos/                     # macOS だけ（cmux、karabiner、mpd、sol、applist）
├── home-rdp/                       # MISE_ENV に rdp があるマシンだけ（.xsession）
├── home-secrets/                   # MISE_ENV に secrets があるマシンだけ（omp の models.yml）
├── home-ssh/                       # MISE_ENV に ssh があるマシンだけ
│   └── .ssh/
│       ├── authorized_keys         # ログインを許す公開鍵（budybye、boborder、Mac の Tern）。copy で配る
│       ├── config                  # SSH設定
│       └── id_ed25519*.pub         # 公開鍵 3 件
├── mise-config/                    # ~/.config/mise の実体
│   ├── conf.d/
│   │   ├── dotfiles.unix.toml      # home/ の配置と、repo ごと取る外部の設定
│   │   ├── hooks.unix.toml         # 最後に tool と skill を入れる
│   │   ├── settings.toml           # mise の設定
│   │   └── tools.unix.toml         # tool の一覧
│   ├── agents.yaml                 # 配布 skill の一覧
│   ├── config.toml                 # mise の下限、shell alias
│   ├── config.{macos,linux,windows}.toml                      # OS ごと
│   ├── config.{appstore,docker,gui,rdp,secrets,server,ssh}.toml # 役割ごと（MISE_ENV で選ぶ）
│   ├── miserc.toml                 # OS の設定を自動で選ぶ
│   ├── tasks/secrets/              # secrets/*.age の復号と暗号化
│   ├── tasks/setup/                # 設定で書けない導入の処理
│   ├── locks/                      # mise.lock が参照する npm 系と pipx 系の依存
│   ├── mise.gui.lock               # config.gui.toml の tool の lock
│   └── mise.lock                   # tool の lock（macOS arm64 / Linux x64・arm64）
├── secrets/                        # age で暗号化した .env と SSH 秘密鍵 4 件
├── shared/
│   └── AGENTS.md                   # 全エージェント共通のルール
├── .chezmoiversion                 # 旧設定のマシンの chezmoi update を止める
├── .editorconfig                   # エディタ設定
├── .gitignore                      # Git除外設定
├── mise-tasks/                     # mise task の本体（bump、lint/ の docs / config / workflows / shell / cloud-init）
├── scripts/                        # install.sh が呼ぶ
│   ├── install-mise.sh             # mise 本体を checksum と照らして入れる
│   └── mise.sha256                 # mise の binary の checksum（bump が上げる）
├── tests/                          # 検査（dotfiles.sh は配置、desktop.sh は RDP、server.sh は SSH と firewall）
├── mise.toml                       # mise task（help のみ。.env を読む [env] はコメントアウト中）
├── install.sh                      # 初期インストールスクリプト
├── Makefile                        # ビルド・管理スクリプト
├── AGENTS.md                       # AI向けの説明(必要最低限)
├── README.md                       # プロジェクト説明(インストール方法、重要なファイル等)
└── style.css                       # スタイルシート
```

## 配置ルール

### 設定ファイル管理

- **XDG 準拠設定**: `home/.config/` に配置（OS・役割別は `home-macos/`, `home-linux/`, `home-ssh/`, `home-rdp/`, `home-secrets/`）
- **実行可能スクリプト**: `home/.local/bin/` に配置（実行権限付き）
- **package**: `mise-config/config.{macos,appstore,linux,gui,docker,rdp,server,windows}.toml` の `[bootstrap.packages]`。詳細は `docs/tech.md`「mise bootstrap」
- **暗号化ファイル**: `secrets/*.age` に配置し、`mise run secrets:unlock` / `secrets:seal` で復号・暗号化
- **共有ルール**: `shared/AGENTS.md` を各エージェント設定から symlink

### 環境別設定

- **OS や役割ごとの導入**: `mise-config/config.<名前>.toml` と `mise-config/tasks/setup/`
- **役割の保存**: 初回の `MISE_ENV=... make init` で `mise-config/miserc.local.toml` に保存
- **シークレット管理**: `secrets/*.age` は age passphrase 暗号、Mise runtime は `~/.config/age/mise.txt`

### セキュリティ

- **SSH 公開鍵・設定**: `home-ssh/.ssh/`（`MISE_ENV` に `ssh` を含めたときだけ配置）
- **暗号化ファイル**: `secrets/*.age` で保持。パスワードは Bitwarden アプリで管理
- **未切替マシン保護**: repo 直下の `.chezmoiversion` (`99.0.0`) で旧 chezmoi からの更新を停止

## Mise 設計とワークフロー

- `home/` および `home-{macos,linux,ssh,rdp,secrets}/`: `mise dot` が symlink で配置するソースツリー
- `mise-config/`: `~/.config/mise` から symlink される mise 設定、lockfile、`tasks/{setup,secrets}/`
- `mise.toml`（ルート）: repo 開発用のタスク定義（`mise-tasks/lint/` 等）