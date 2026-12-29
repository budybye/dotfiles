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
│   │   ├── agents.yaml             # skills 一覧
│   │   ├── extensions.yaml         # VSCode 拡張一覧（参照するスクリプトなし）
│   │   └── packages.yaml           # Windows の winget / scoop
│   ├── .chezmoiscripts/            # Chezmoiスクリプト
│   │   ├── darwin/                 # macOS用スクリプト
│   │   │   ├── run_onchange_after_bootstrap.sh.tmpl  # mise bootstrap（brew / brew-cask / macOS defaults）
│   │   │   └── run_onchange_after_defaults.sh        # macOS の defaults 設定
│   │   ├── linux/                  # Linux用スクリプト
│   │   │   ├── run_once_after_docker.sh              # Docker 導入
│   │   │   ├── run_once_after_setup.sh               # xrdp・PipeWire 音声の初回セットアップ
│   │   │   ├── run_onchange_after_cli.sh.tmpl        # mise bootstrap（apt）・ロケール
│   │   │   └── run_onchange_after_gui.sh             # GUI（XFCE 等）導入
│   │   ├── windows/                # Windows用スクリプト
│   │   │   └── run_once_after_install.ps1.tmpl       # scoop / winget による導入
│   │   ├── run_once_after_watch.sh                   # CI 診断出力（外部 xrpl.ws を呼ぶ xrp を含む）
│   │   ├── run_once_before_age.sh.tmpl               # key.txt.age を復号
│   │   ├── run_onchange_after_skills.sh.tmpl         # agents.yaml の skills を導入
│   │   └── run_onchange_after_vscode.sh.tmpl         # VS Code / Cursor 設定の配置
│   ├── dot_agents/skills/          # 自作 skill（~/.agents/skills。配布品は agents.yaml）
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
│   │   ├── Brewfile                # Homebrew 一覧（macOS。bb / bf / bcf だけが参照。bootstrap は適用しない）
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
│   │   ├── Code/                   # VSCode設定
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
│   │   │   └── user.conf.tmpl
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
│   │   │   └── config.toml.tmpl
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
│   │   ├── mise/                   # ランタイム管理（ツール定義は conf.d/tools.toml）
│   │   │   ├── conf.d/
│   │   │   │   ├── settings.toml
│   │   │   │   └── tools.toml
│   │   │   ├── config.toml         # shell alias と hooks のみ
│   │   │   ├── locks/              # mise.lock が参照する pipx 系の依存（配置しない）
│   │   │   └── mise.lock           # グローバル tool の lock（macOS arm64 / Linux x64・arm64）
│   │   ├── mise.toml               # mise bootstrap（macOS defaults・apt）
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
│   │   ├── authorized_keys.tmpl    # 認証キーテンプレート
│   │   ├── config.tmpl             # SSH設定テンプレート
│   │   ├── encrypted_private_id_ed25519.age          # 暗号化秘密鍵
│   │   ├── encrypted_private_id_ed25519_boborder.age # 暗号化秘密鍵（boborder）
│   │   ├── encrypted_private_id_ed25519_dayjobdoor.age # 暗号化秘密鍵（dayjobdoor）
│   │   ├── encrypted_private_id_rsa.age              # 暗号化秘密鍵
│   │   ├── id_ed25519.pub.tmpl             # 公開鍵テンプレート
│   │   ├── id_ed25519_boborder.pub.tmpl    # 公開鍵テンプレート（boborder）
│   │   └── id_ed25519_dayjobdoor.pub.tmpl  # 公開鍵テンプレート（dayjobdoor）
│   ├── .chezmoi.toml.tmpl          # Chezmoiメイン設定
│   ├── .chezmoiexternal.toml       # 外部リソース管理
│   ├── .chezmoiignore              # 除外ファイル設定
│   ├── .chezmoiversion             # 必要な chezmoi の最低版（install.sh も読む）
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
├── mise-tasks/                     # mise task の本体（lint/ の docs / workflows / shell / cloud-init）
├── mise.toml                       # mise task（help のみ。.env を読む [env] はコメントアウト中）
├── install.sh                      # 初期インストールスクリプト
├── Makefile                        # ビルド・管理スクリプト
├── AGENTS.md                       # AI向けの説明(必要最低限)
├── README.md                       # プロジェクト説明(インストール方法、重要なファイル等)
└── style.css                       # スタイルシート
```

## 配置ルール

### 設定ファイル管理

- **XDG 準拠設定**: `home/private_dot_config/` に配置
- **シェルスクリプト**: `home/.chezmoiscripts/` に配置
- **実行可能スクリプト**: `home/dot_local/bin/` に配置。`executable_` プレフィックスで適用時に chmod +x を付与
- **Homebrew**: bootstrap が入れる一覧は `home/private_dot_config/mise.toml` の `[bootstrap.packages]`（`brew:` / `brew-cask:`。`mas:` は適用しない）。`home/private_dot_config/Brewfile` は `bb` / `bf` / `bcf` だけが読む別の一覧で、`mise.toml` と内容が一致しない（`bcf` は Brewfile に無いものを削除する）。詳細は docs/tech.md「mise bootstrap」
- **暗号化ファイル**: `*.age` 拡張子で暗号化
- **テンプレートファイル**: `*.tmpl` 拡張子で管理

### Chezmoi 管理

- **外部リソース**: `home/.chezmoiexternal.toml`
- **除外設定**: `home/.chezmoiignore`
- **データ設定**: `home/.chezmoidata/`

### 環境別設定

- **OS 別スクリプト**: `home/.chezmoiscripts/darwin/`, `linux/`, `windows/`
- **環境変数**: テンプレート変数で制御
- **シークレット管理**: Chezmoi は age passphrase/symmetric、Mise runtime は `~/.config/mise/age.txt`

### セキュリティ

- **SSH 鍵**: `home/private_dot_ssh/` で暗号化管理
- **暗号化ファイル**: `age` で暗号化
- **シークレット**: `age` 暗号化ファイルで保持。パスワードは Bitwarden アプリで管理し、template からは参照しない
- **OS 別分岐**: テンプレート変数による環境別設定

## Chezmoi 設計とワークフロー

このプロジェクトは、[twpayne/dotfiles](https://github.com/twpayne/dotfiles)と chezmoi のベストプラクティスに基づいて構築されています。

### コアディレクトリ

- `home/`: ホームディレクトリ設定ファイル（chezmoi ソース状態）
- `.chezmoiroot`: Chezmoi ルートディレクトリマーカー（`home`を指す）
- `mise.toml`（ルート）: mise task 定義（`help` のみ。`lint:*` は `mise-tasks/lint/`）。`.env` を読む `[env] _.file = '.env'` はコメントアウト中

### Chezmoi 設定ファイル

- `.chezmoiexternal.toml`: 外部ファイルとアーカイブ管理
- `.chezmoiignore`: chezmoi で無視するファイル
- `.chezmoiversion`: 必要な chezmoi の最低版。古いと chezmoi と `install.sh` が止まる
- `.chezmoidata/`: テンプレート変数データ

### ファイル属性プレフィックス

Chezmoi はファイル名にメタデータを埋め込んで適切な属性を自動的に適用します：

- `dot_*`: dotfiles になる（例：`dot_zshrc` → `.zshrc`）
- `private_*`: 制限されたパーミッション用（0600）
- `encrypted_*`: age 暗号化用
- `executable_*`: 実行可能スクリプト用
- `symlink_*`: シンボリックリンク用
- `readonly_*`: 読み取り専用用（0444）

### スクリプト設計

#### スクリプト実行規則

Chezmoi スクリプトは `.chezmoiscripts/` ディレクトリ内に配置することで、`chezmoi apply` 時に自動的に実行されます。

#### スクリプト命名規則

- `.tmpl`: `chezmoi apply` でテンプレートとして認識されます
- `run_*`: `chezmoi apply` 中に名前順で実行されます
- `run_once_*`: `chezmoi apply` 時に一度だけ実行されます
- `run_onchange_*`: 前回の `chezmoi apply` から変更があった場合に実行されます
- `run_before_*`: ファイルインストール前に実行されます
- `run_after_*`: ファイルインストール後に実行されます

各スクリプト名から `after_`、`before_`、`onchange_`、`once_`、`run_`、`.tmpl` などの chezmoi 構文を除いた名前が実際のスクリプト名になります。

### スクリプト一覧と OS 対応

| Chezmoi Script                         | macOS | Ubuntu | WSL | PowerShell |
| -------------------------------------- | :---: | :----: | :-: | :--------: |
| run_once_before_age.sh.tmpl            |  ✅   |   ✅   |     |            |
| run_once_after_watch.sh（CI のみ）     |  ✅   |   ✅   |     |            |
| run_onchange_after_skills.sh.tmpl      |  ✅   |   ✅   |     |            |
| run_onchange_after_vscode.sh.tmpl      |  ✅   |   ✅   |     |            |
| darwin/run_onchange_after_bootstrap.sh.tmpl |  ✅   |        |     |            |
| darwin/run_onchange_after_defaults.sh  |  ✅   |        |     |            |
| linux/run_once_after_docker.sh         |       |   ✅   |     |            |
| linux/run_onchange_after_cli.sh.tmpl   |       |   ✅   |     |            |
| linux/run_onchange_after_gui.sh        |       |   ✅   |     |            |
| linux/run_once_after_setup.sh          |       |   ✅   |     |            |
| windows/run_once_after_install.ps1.tmpl|       |        |     |     ✅     |

### Chezmoiignore 設計

`home/.chezmoiignore` で `chezmoi apply` 時に除外するファイルを管理できます。除外されたファイルは `chezmoi ignored` コマンドで確認できます。

#### 除外設定例

```txt
# template構文を使用できます

{{ if ne .chezmoi.os "linux" }}
.config/fcitx5
.config/fusuma
{{ end }}
```