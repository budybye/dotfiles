---
name: problems
description: 環境差の吸収における注意点、プラットフォーム差、ライブラリの癖
---

# 環境差の吸収と注意点 - Chezmoi Dotfiles

このドキュメントは、環境（macOS / Linux / WSL2 / Windows / Docker / CI）による差異を chezmoi で吸収する際の注意点と、プラットフォーム・ライブラリの癖をまとめています。新規設定追加時やトラブルシューティング時の参照用です。

## 1. プラットフォーム差

### OS 検出

| 項目             | 内容                                                                                                         |
| ---------------- | ------------------------------------------------------------------------------------------------------------ |
| テンプレート変数 | `{{ .chezmoi.os }}` は `darwin` / `linux` / `windows` のいずれか                                             |
| WSL2             | WSL2 上では `linux` として検出される。Ubuntu と区別する場合は `env "WSL_DISTRO_NAME"` や hostname で判定できる（現在の template に WSL 分岐は無い） |

参照: [home/.chezmoi.toml.tmpl](../home/.chezmoi.toml.tmpl), [要件定義](requirements.md)

### アーキテクチャ

| 項目             | 内容                                                                                                 |
| ---------------- | ---------------------------------------------------------------------------------------------------- |
| テンプレート変数 | `{{ .chezmoi.arch }}` は `amd64` / `arm64`                                                           |
| GitHub Releases  | リリースによって `x86_64` 表記を使う場合がある。必要に応じてマッピングする（例: `amd64` → `x86_64`） |

参照: [docs/tech.md](tech.md), [home/dot_aliases](../home/dot_aliases)

### アーキテクチャ取得（シェルスクリプト）

| 環境                  | コマンド                    |
| --------------------- | --------------------------- |
| Linux (Debian/Ubuntu) | `dpkg --print-architecture` |
| macOS / その他        | `uname -m`                  |

スクリプトで両方に対応する例: `ARCH=${ARCH:-$(dpkg --print-architecture 2>/dev/null || uname -m)}`

参照: [home/dot_profile](../home/dot_profile), [home/.chezmoiscripts/linux/run_onchange_after_gui.sh](../home/.chezmoiscripts/linux/run_onchange_after_gui.sh)

### パス

| 環境                     | パス例                                                   |
| ------------------------ | -------------------------------------------------------- |
| Homebrew (Apple Silicon) | `/opt/homebrew/bin`, `/opt/homebrew/sbin`                |
| Homebrew (Intel)         | `/usr/local/bin`, `/usr/local/sbin`                      |
| Linux                    | apt/snap 系。`~/.local/bin`, `~/.local/share/*/shims` 等 |

参照: [home/dot_zshenv](../home/dot_zshenv), [home/private_dot_config/zsh/dot_zprofile](../home/private_dot_config/zsh/dot_zprofile)

## 2. 環境検出（CI / コンテナ）

以下の環境変数で CI やコンテナ環境を検出する。

| 環境           | 検出方法                                | 用途                           |
| -------------- | --------------------------------------- | ------------------------------ |
| GitHub Actions | `env "GITHUB_ACTIONS"`                  | age 暗号化無効化、SSH キー除外 |
| Codespaces     | `env "CODESPACES"`                      | ユーザー名 vscode              |
| Dev Container  | `env "REMOTE_CONTAINERS"`               | ユーザー名 dev                 |
| Docker         | `env "DOCKER"`                          | ユーザー名 docker              |
| SANDBOX        | `env "SANDBOX"` が空でない              | 使い捨て VM 向け（age オフ、GitHub CLI 想定、SSH テンプレオフ。Bitwarden 用のフラグは無い） |
| WSL2           | `env "WSL_DISTRO_NAME"` または hostname | Ubuntu ネイティブとの区別（未使用） |

参照: [home/.chezmoi.toml.tmpl](../home/.chezmoi.toml.tmpl)

## 3. ファイル配置の注意点

### ~/.local/bin スクリプト

- `home/dot_local/bin/` に配置する実行可能スクリプトは、chezmoi の `executable_` プレフィックスを付与する（例: `executable_jjj` → `~/.local/bin/jjj` に chmod +x で適用）
- プレフィックスがないと `chezmoi apply` 後に実行権限が付かず、コマンドとして呼び出せない

参照: [docs/directory.md](directory.md#配置ルール)

### .zshenv

- `$HOME/.zshenv` に必ず配置する
- ZDOTDIR の設定はここで行う。ZDOTDIR 配下のファイルでは zsh 起動時に読み込まれない
- chezmoi では `home/dot_zshenv` として管理し、適用先は `~/.zshenv`

参照: [home/dot_zshenv](../home/dot_zshenv)

### .chezmoiignore の書き方

- `!` の否定パターンは通常の ignore パターンより優先され、行の順序は結果に影響しない
- `{{ if eq .chezmoi.os "windows" }}` と `{{ else }}` の対応関係に注意する
- Windows 以外の else ブロックで linux 以外を除外する等、ネストした条件を慎重に書く

参照: [home/.chezmoiignore](../home/.chezmoiignore)

### スクリプトの OS 分岐

- `.chezmoiscripts/darwin/` は macOS 以外では .chezmoiignore で除外
- `.chezmoiscripts/linux/` は Linux 以外では .chezmoiignore で除外
- `.chezmoiscripts/windows/` は Windows 以外では除外

参照: [home/.chezmoiignore](../home/.chezmoiignore)

## 4. テンプレート・スクリプトの癖

| ツール/設定                 | 癖                                                                                                                                                                  | 対処例                                                                                                                    |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| zsh .profile 読み込み       | zsh では `source` が bash 由来の構文。`emulate sh -c "source ..."` で bash 互換モードにして読み込む                                                                 | [home/private_dot_config/zsh/dot_zprofile](../home/private_dot_config/zsh/dot_zprofile)                                   |
| bash 非インタラクティブシェル（AI エージェント） | Claude Code 等の AI エージェントは bash をログインシェル（`bash --login -c "..."`）として起動するため `.profile` は読まれ、`.bash_profile` 経由で `.bashrc` も読まれる（`.bashrc` の早期終了 guard は無効化中）。ただし非対話 bash はエイリアスを展開しないため、エイリアスは使えない。フルコマンドを使うこと。pi は `shellCommandPrefix` で `.aliases` の alias を読み込む（`rm` / `cp` / `mv` を除く）。 | [pi settings](../home/private_dot_config/pi/agent/settings.json) |
| 対話シェル判定              | Bash の `[ -z "$PS1" ]` は Zsh で誤動作する（PS1 が未設定の場合がある）。`[[ -o interactive ]]` を使用する                                                          | [home/private_dot_config/zsh/dot_zlogin](../home/private_dot_config/zsh/dot_zlogin)                                       |
| herdr/zellij/tmux 自動起動  | Cursor/VS Code の統合ターミナルでは zellij が即終了してターミナルが閉じる。`TERM_PROGRAM` が vscode / Cursor / Orca / zed / herdr、または `HERDR_ENV` か `TERN_PANE`(Tern のペイン)が設定済みのときはスキップする。起動順は herdr、zellij、tmux（bash は tmux なし）。zsh は `.zlogin`、bash は `.bash_profile` から起動する | [home/private_dot_config/zsh/dot_zlogin](../home/private_dot_config/zsh/dot_zlogin) |
| gitHubLatestReleaseAssetURL | リリースによりアーキテクチャ名が異なる（amd64 vs x86_64）。パターンマッチで取得できない場合はマッピングを検討する（現在の `.chezmoiexternal.toml` では未使用） | [home/.chezmoiexternal.toml](../home/.chezmoiexternal.toml)                                                     |
| dpkg                        | Linux (Debian/Ubuntu) 専用。macOS では存在しない。スクリプト内で `dpkg --print-architecture` を使う場合は、Linux 専用スクリプトに限定するかフォールバックを用意する | [home/.chezmoiscripts/linux/run_onchange_after_cli.sh.tmpl](../home/.chezmoiscripts/linux/run_onchange_after_cli.sh.tmpl) |

## 5. ライブラリ・ツール固有の癖

| ツール         | 癖                                                                                   | 備考                                                                                                  |
| -------------- | ------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------- |
| Starship       | OS ごとにアイコン定義が異なる（Windows, Linux 等）                                   | [home/private_dot_config/starship/starship.toml](../home/private_dot_config/starship/starship.toml)   |
| Neovim         | Windows の VSCode 統合ターミナル向けの色設定がある                                   | [home/private_dot_config/nvim/colors/monokai.vim](../home/private_dot_config/nvim/colors/monokai.vim) |
| Docker         | `ARCH` は `.profile` が `dpkg --print-architecture`（無ければ `uname -m`）で export する。WSL では dpkg が利用可能。同じ `.profile` が OrbStack / Docker Desktop / Podman のソケットを検出すると `DOCKER_HOST` / `DOCKER_CONTEXT` を export するため、新しいシェルでは `docker context use` より環境変数が優先される | [home/dot_profile](../home/dot_profile)                 |
| Karabiner      | macOS 専用。`pbpaste` 等の macOS コマンドに依存する                                  | [home/.chezmoiignore](../home/.chezmoiignore)                                                         |
| fcitx5, Fusuma | Linux 専用。.chezmoiignore で darwin では適用しない                                  | [home/.chezmoiignore](../home/.chezmoiignore)                                                         |
| Actions runner（ubuntu-26.04） | clean-space で `sudo rm -rf /opt/*` を使わない。image 20261025 以降、runner の Node（`/home/runner/actions-runner/cached/*/externals/node24`）が `/opt/runner-cache` への symlink で、消すと `actions/checkout@v7` が `.../node24/bin/node ... No such file or directory` で落ちる。`/opt/az` / `/opt/google` / `/opt/microsoft` / `/opt/pipx` / `/opt/pipx_bin` だけを消す | [.github/workflows/test.yaml](../.github/workflows/test.yaml) |

### GitHub CLI (gh) 資格情報保存

gh は認証トークンを**システムのキーリング**に保存する（macOS Keychain、Linux GNOME Keyring、Windows Credential Manager）。キーリングが利用できない場合は `~/.config/gh/hosts.yml` にプレーンテキストでフォールバックする。

| 項目             | 内容                                                                  |
| ---------------- | --------------------------------------------------------------------- |
| 設定ディレクトリ | `~/.config/gh/`（`XDG_CONFIG_HOME` を尊重）                           |
| ホスト設定       | `hosts.yml`（トークンはキーリング使用時は含まれない）                 |
| 保存先確認       | `gh auth status` で「keyring」または「config file」と表示             |
| 環境変数         | `GH_TOKEN` を設定するとキーリングをスキップ（ヘッドレス・自動化向け） |

**サンドボックス化されたアプリで gh が未認証になる理由**: gh がキーリングに保存した認証情報は、**サンドボックス化されたアプリ**（App バンドル、別プロセス、Docker 等）からはアクセスできない。そのため、gh や GitHub API を内部で使うアプリ（例: emdash。現在は Brewfile でコメントアウトしており導入していない）は起動時に gh が未認証と判定され、GitHub 連携が失敗する。対処としては `GH_TOKEN` を環境変数で渡すか、`--insecure-storage` で `hosts.yml` にトークンを書き出す方法があるが、後者はセキュリティ上推奨されない。

**hosts.yml の取り扱い**: symlink mode のため `~/.config/gh/hosts.yml` は repo の `home/private_dot_config/gh/hosts.yml` への symlink で、gh の書き込みはそのまま作業ツリーに入る（`gh auth switch` による `user:` の変更も同様）。`--insecure-storage` を使わなくても、キーリングが無い環境（Docker、CI、Multipass など）では gh が自動でプレーンテキスト保存にフォールバックする（[gh auth login](https://cli.github.com/manual/gh_auth_login) に記載）。`gh auth login --insecure-storage` 使用時や、このフォールバック時は OAuth トークンが `hosts.yml` にプレーンテキストで書き込まれるため、source tree に token が入りコミットすると漏洩リスクがある。当該ファイルを `.gitignore` に追加するか、chezmoi 管理から外すことを検討する。通常運用ではキーリングを使用し、`--insecure-storage` は避ける。キーリングの無い環境では `hosts.yml` を `git add` する前に差分でトークンの有無を確認する。

参照: [gh auth login](https://cli.github.com/manual/gh_auth_login), [cli/cli#7023](https://github.com/cli/cli/pull/7023)

## 6. チェックリスト（新規設定追加時）

以下の項目を確認してからコミットする。

- [ ] OS 条件は `{{ .chezmoi.os }}` で適切に分岐しているか
- [ ] アーキテクチャ依存のバイナリは `dpkg --print-architecture` と `uname -m` の両方に対応しているか
- [ ] .chezmoiignore に適切な条件を追加したか（if / else の対応とネストに注意）
- [ ] CI 環境（GITHUB_ACTIONS 等）ではスキップすべき処理か
- [ ] 統合ターミナル（Cursor/VS Code）で自動起動するスクリプトは `TERM_PROGRAM` チェックを入れているか

## 関連ドキュメント

- [要件定義](requirements.md) - 対応 OS・ツール要件
- [アーキテクチャ](architecture.md) - クロスプラットフォーム設計
- [ディレクトリ構成](directory.md) - テンプレート変数・OS 分岐の例

## Ubuntu xrdp / XFCE

- 安定したリモートデスクトップ経路は `xrdp + xorgxrdp + Xorg + XFCE`。
- xrdp は native Wayland を直接起動せず、`.xsession` / `startwm.sh` から XFCE X11 を起動する。
- xrdp-only host に SDDM/GDM3/LightDM は不要。ローカル greeter が必要な場合だけ一つ選ぶ。
- `xrdp`、`xorgxrdp`、`xfce4-session` の導入後に service/user/session 設定を行う。
- Docker は systemd や display manager を前提にせず、GUI image と CLI image を分離する。

確認順: package convergence → `xrdp-sesman` → Xorg/XFCE session → RDP smoke test。Ubuntu 26.04 の package 名は Resolute の index で確認する。
