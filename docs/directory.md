---
name: directory
description: directory ファイル情報説明
---

# ディレクトリ構成 - Chezmoi Dotfiles Management System

リポジトリのディレクトリ構成は次のとおり（`git ls-files` で確認できる追跡対象。ディレクトリ単位で省略した箇所がある）：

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
│       ├── push.yaml               # semver タグ push → GHCR（latest はここだけ）
│       ├── lint.yaml               # push → 文書、workflow、Dockerfile、shell、cloud-init を検査
│       ├── secrets.yaml            # push → gitleaks で履歴全体を検査（既知は .gitleaksignore）
│       ├── tag.yaml                # test 成功後 → semver タグ + Release
│       └── test.yaml               # main push → インストール検証（paths-ignore は docs/** と直下の *.md のみ）
├── .vscode/                        # VSCode設定
│   ├── extensions.json             # 拡張機能設定
│   └── settings.json               # ワークスペース設定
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
├── home/                           # ホームディレクトリ設定
│   ├── .chezmoidata/               # Chezmoiデータ
│   │   └── extensions.yaml         # VSCode 拡張一覧（使わない。M2-6 で消す）
│   ├── .chezmoiscripts/            # Chezmoiスクリプト
│   │   ├── run_once_before_age.sh.tmpl               # key.txt.age を復号
│   │   └── run_onchange_after_vscode.sh.tmpl         # 動かさない。M2-6 で消す
│   ├── dot_agents/skills/          # 自作 skill（~/.agents/skills。配布品は mise/agents.yaml）
│   ├── dot_local/                  # ユーザー実行ファイル（XDG準拠）
│   │   └── bin/
│   │       ├── executable_applist   # /Applications/app の Chrome アプリから URL 一覧（Markdown）を作る。macOS 専用（darwin 以外では適用しない）
│   │       ├── executable_jjj     # jj コミット・プッシュ
│   │       ├── executable_playlist # プレイリスト JSON / 音声取得
│   │       ├── executable_ssh_setup # SSH セットアップ（明示実行）
│   │       └── executable_xrp     # XRPL の JSON-RPC（既定 xrpl.ws）から手数料・口座残高・通貨（既定 RLUSD）の best offer を取得して表示
│   ├── private_dot_config/         # 設定ファイル（XDG準拠）
│   │   ├── act/                    # GitHub Actions CLI
│   │   │   └── actrc
│   │   ├── alacritty/              # GPU加速ターミナル
│   │   │   └── alacritty.toml
│   │   ├── aquaproj-aqua/          # Aquaパッケージマネージャー
│   │   │   └── aqua.yaml
│   │   ├── atuin/                  # シェル履歴
│   │   │   └── config.toml
│   │   ├── bat/                    # シンタックスハイライト
│   │   │   └── config
│   │   ├── bottom/                 # システムモニタ
│   │   │   └── bottom.toml
│   │   ├── byobu/                  # ターミナルマルチプレクサー
│   │   │   ├── datetime.tmux
│   │   │   ├── dot_tmux.conf
│   │   │   ├── status
│   │   │   └── statusrc
│   │   ├── cheat/                  # コマンドチートシート
│   │   │   ├── cheatsheets/
│   │   │   └── conf.yml
│   │   ├── chrome/                 # Chrome設定
│   │   │   └── extensions.json
│   │   ├── claude/                 # Claude Code 設定（CLAUDE_CONFIG_DIR）
│   │   │   ├── agents/
│   │   │   ├── output-styles
│   │   │   ├── rules/
│   │   │   └── settings.json
│   │   ├── cmux/                   # cmux 設定（macOS）
│   │   │   └── settings.json
│   │   ├── Code/                   # VSCode設定（配らない。M2-6 で消す）
│   │   │   ├── extensions.json
│   │   │   └── user-data/
│   │   │       └── User/
│   │   │           ├── keybindings.json
│   │   │           └── settings.json
│   │   ├── crossnote/              # Markdown プレビュー
│   │   │   └── config.js
│   │   ├── cursor/                 # Cursor 設定
│   │   │   ├── docs.json
│   │   │   └── mcp.json
│   │   ├── fastfetch/              # システム情報表示
│   │   │   └── config.jsonc
│   │   ├── fcitx5/                 # 入力メソッド
│   │   │   └── config
│   │   ├── fish/                   # fish シェル
│   │   │   └── config.fish
│   │   ├── fusuma/                 # タッチパッドジェスチャー
│   │   │   └── config.yml
│   │   ├── gh/                     # GitHub CLI
│   │   │   ├── config.yml
│   │   │   └── hosts.yml
│   │   ├── ghostty/                # モダンターミナル
│   │   │   └── config
│   │   ├── git/                    # Git設定
│   │   │   ├── boborder.conf
│   │   │   ├── commit.template
│   │   │   ├── config
│   │   │   ├── dayjobdoor.conf
│   │   │   ├── ignore
│   │   │   └── user.conf
│   │   ├── glow/                   # Markdown プレビュー
│   │   │   └── glow.yml
│   │   ├── hatch/                  # Python プロジェクト管理
│   │   │   └── config.toml
│   │   ├── herdr/                  # ターミナルマルチプレクサー
│   │   │   └── config.toml
│   │   ├── herdr-app/              # herdr アプリが起動のたびに書き出すファイル（編集しても上書きされる）
│   │   │   ├── AGENTS.md
│   │   │   └── settings.json
│   │   ├── htop/                   # プロセスモニタ
│   │   │   └── htoprc
│   │   ├── jj/                     # Jujutsu VCS
│   │   │   └── config.toml
│   │   ├── karabiner/              # キーボードカスタマイズ
│   │   │   └── karabiner.json
│   │   ├── lazydocker/             # Docker TUI
│   │   │   └── config.yaml
│   │   ├── lazygit/                # Git TUI
│   │   │   └── config.yml
│   │   ├── lazyxrp/                # lazyxrp 設定
│   │   │   └── config.toml
│   │   ├── lsd/                    # モダンls
│   │   │   ├── colors.yaml
│   │   │   ├── config.yaml
│   │   │   └── icons.yaml
│   │   ├── lumen/                  # lumen 設定
│   │   │   └── lumen.config.json
│   │   ├── micro/                  # micro エディタ
│   │   │   └── settings.json
│   │   ├── mise/                   # ランタイム管理（ツール定義は conf.d/tools.unix.toml）
│   │   │   ├── conf.d/
│   │   │   │   ├── hooks.unix.toml # 最後に tool と skill を入れる
│   │   │   │   ├── settings.toml
│   │   │   │   └── tools.unix.toml
│   │   │   ├── agents.yaml         # 配布 skill の一覧
│   │   │   ├── config.toml         # mise の下限、shell alias
│   │   │   ├── config.{macos,linux,windows}.toml           # OS ごと
│   │   │   ├── config.{appstore,gui,docker,rdp,server}.toml # 役割ごと（MISE_ENV で選ぶ）
│   │   │   ├── miserc.toml         # OS の設定を自動で選ぶ
│   │   │   ├── tasks/setup/        # 設定で書けない導入の処理
│   │   │   ├── locks/              # mise.lock が参照する pipx 系の依存（配置しない）
│   │   │   ├── mise.gui.lock       # config.gui.toml の tool の lock
│   │   │   └── mise.lock           # グローバル tool の lock（macOS arm64 / Linux x64・arm64）
│   │   ├── mpd/                    # 音楽プレーヤーデーモン
│   │   │   └── mpd.conf.tmpl
│   │   ├── ncmpcpp/                # MPDクライアント
│   │   │   └── config
│   │   ├── navi/                   # コマンドチートシート
│   │   │   └── config.yaml
│   │   ├── neofetch/               # システム情報表示
│   │   │   └── config.conf
│   │   ├── notebooklm/             # NotebookLM 設定
│   │   │   └── notebooklm-config.json
│   │   ├── npm/                    # npm設定
│   │   │   └── create_private_npmrc  # 初回だけ置く（npm login がトークンを書くため、リンクにしない）
│   │   ├── nvim/                   # Neovim設定
│   │   │   ├── colors/
│   │   │   │   └── monokai.vim
│   │   │   ├── init.vim
│   │   │   └── lua/
│   │   │       └── gal.lua
│   │   ├── omp/                    # oh-my-pi（omp）
│   │   │   └── profiles/
│   │   │       └── god/            # agent/（config・models）と plugins/
│   │   ├── opencode/               # OpenCode
│   │   │   ├── agents/
│   │   │   ├── commands/
│   │   │   ├── AGENTS.md
│   │   │   ├── opencode.jsonc
│   │   │   └── tui.json
│   │   ├── pi/                     # pi
│   │   │   └── agent/
│   │   ├── ratty/                  # GPU ターミナル
│   │   │   └── ratty.toml
│   │   ├── ripgrep/                # 高速検索
│   │   │   └── config
│   │   ├── sampler/                # システムモニタリング
│   │   │   └── config.yaml
│   │   ├── sheldon/                # シェルプラグイン管理
│   │   │   └── plugins.toml
│   │   ├── sol/                    # Sol ランチャー（macOS）
│   │   │   └── config.json
│   │   ├── starship/               # シェルプロンプト
│   │   │   └── starship.toml
│   │   ├── tabby/                  # Tabby ターミナル（Eugeny/tabby）の設定
│   │   │   └── config.yaml
│   │   ├── task/                   # task 設定
│   │   │   └── taskrc.yml
│   │   ├── termshark/              # tshark の TUI
│   │   │   └── termshark.toml
│   │   ├── thefuck/                # コマンド修正
│   │   │   └── settings.py
│   │   ├── tldr/                   # コマンドヘルプ
│   │   │   └── config.toml
│   │   ├── tmux/                   # ターミナルマルチプレクサー
│   │   │   ├── dot_tmuxrc
│   │   │   └── tmux.conf
│   │   ├── topgrade/               # 一括更新
│   │   │   └── topgrade.toml
│   │   ├── translate-shell/        # 翻訳 CLI
│   │   │   └── empty_init.trans
│   │   ├── vim/                    # Vim設定
│   │   │   └── vimrc
│   │   ├── vite-plus/              # Vite+
│   │   │   ├── env
│   │   │   ├── env.fish
│   │   │   └── env.ps1
│   │   ├── wireshark/              # パケット解析
│   │   │   ├── language
│   │   │   └── preferences
│   │   ├── wtf/                    # TUI ダッシュボード
│   │   │   └── config.yml
│   │   ├── yazi/                   # ファイラー
│   │   │   └── yazi.toml
│   │   ├── yt-dlp/                 # 動画ダウンロード
│   │   │   └── config
│   │   ├── yt-x/                   # yt-x 設定
│   │   │   └── yt-x.config
│   │   ├── zed/                    # Zed エディタ
│   │   │   └── settings.json
│   │   ├── zellij/                 # ターミナルマルチプレクサー
│   │   │   ├── config.kdl
│   │   │   └── layouts/
│   │   │       └── dev.kdl
│   │   ├── zsh/                    # Zsh設定
│   │   │   ├── dot_functions
│   │   │   ├── dot_zlogin
│   │   │   ├── dot_zlogout
│   │   │   ├── dot_zprofile
│   │   │   └── dot_zshrc
│   │   └── zsh-abbr/               # zsh 略語
│   │       └── user-abbreviations
│   ├── private_dot_ssh/            # SSH設定
│   │   ├── private_authorized_keys # ログインを許す公開鍵（budybye、boborder、Mac の Tern）。実ファイルで配る
│   │   ├── private_config          # SSH設定。実ファイルで配る
│   │   ├── encrypted_private_id_ed25519.age          # 暗号化秘密鍵
│   │   ├── encrypted_private_id_ed25519_boborder.age # 暗号化秘密鍵（boborder）
│   │   ├── encrypted_private_id_ed25519_dayjobdoor.age # 暗号化秘密鍵（dayjobdoor）
│   │   ├── encrypted_private_id_rsa.age              # 暗号化秘密鍵
│   │   ├── id_ed25519.pub                  # 公開鍵
│   │   ├── id_ed25519_boborder.pub         # 公開鍵（boborder）
│   │   └── id_ed25519_dayjobdoor.pub       # 公開鍵（dayjobdoor）
│   ├── .chezmoi.toml.tmpl          # Chezmoiメイン設定
│   ├── .chezmoiexternal.toml       # 外部リソース管理
│   ├── .chezmoiignore              # 除外ファイル設定
│   ├── .chezmoiremove              # 名前が変わった・無くなった配置先を消す
│   ├── .chezmoiversion             # 必要な chezmoi の最低版
│   ├── dot_bash_profile            # Bashプロファイル
│   ├── dot_bashrc                  # Bash設定
│   ├── dot_profile                 # シェルプロファイル
│   ├── dot_zshenv                  # Zsh環境変数
│   ├── dot_aliases                 # エイリアス・関数（~/.aliases）
│   ├── encrypted_private_dot_env.age # 暗号化 .env
│   └── key.txt.age                 # 暗号化 age 鍵（run_once_before_age.sh.tmpl が復号）
├── .chezmoiroot                    # Chezmoiルート設定
├── .editorconfig                   # エディタ設定
├── .gitignore                      # Git除外設定
├── mise-tasks/                     # mise task の本体（bump、lint/ の docs / config / workflows / shell / cloud-init）
├── scripts/                        # install.sh と Makefile が呼ぶ
│   ├── bootstrap.sh                # mise bootstrap（package、OS の設定、tool、skill）
│   ├── install-mise.sh             # mise 本体を checksum と照らして入れる
│   └── mise.sha256                 # mise の binary の checksum（bump が上げる）
├── tests/                          # CI が使う検査（desktop.sh は RDP、server.sh は SSH と firewall）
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