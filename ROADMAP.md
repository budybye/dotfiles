---
name: roadmap
description: プロジェクトの目標・進捗・バージョン計画
---

# Roadmap - Dotfiles

## GOAL

**最上位ゴール**: いつ・どの環境でも、自分用に最適化された設定を使える状態を半永続的に維持する (動的)。

完了条件を持たない上位目標であり、優先順位表の外に置く。短期〜長期の全マイルストーンはこのゴールへの手段であり、環境が増える・変わるたびに本ファイルの目標に分解して維持する。

このファイルは、プロジェクトの中長期目標、到達点、進行中の作業、リリース方針を管理します。

README.md と docs/ が運用・設計の正本です。

実装手順と完了条件は本ファイルのマイルストーンに直接記録します。M2 の設計とコードだけは長いので、移行が終わるまで [docs/mise-migration.md](docs/mise-migration.md) に置きます。

## 現在地

- Chezmoi がテンプレート、設定、暗号化ファイル、OS・host 分岐を管理する。これを mise に移し、chezmoi をなくす (M2。未着手)
- Mise がツール、Linux (apt) と macOS (brew / brew-cask) の package bootstrap、macOS defaults を持つ。darwin の bootstrap script は `mise bootstrap packages apply --manager brew` / `--manager brew-cask` で適用し、`brew bundle` と mas はコメントアウト中。`Brewfile` は `bf` / `bcf` / `bb` だけが読む別の一覧で、`mise.toml` と重複して内容が一致しない
- Makefile は既存利用者と CI の互換入口として維持する
- GitHub Actions の `test.yaml` は複数 OS で `make init` を実行し、LXD で cloud-init を起動する (`powershell` / `windows` は package 導入または checkout のみ)。Docker image の build と GHCR 公開は `push.yaml` (SemVer tag push と手動実行。日次の schedule は BuildKit cache の更新のみ) が行い、`test.yaml` は image を build しない
- SemVer git tag がリリースバージョンの単一ソースである

## 目標の優先順位

実施順は 短期 → 中期 → 長期。番号は各期間内の優先順位。

| 期間 | 順 | 目標 | 依存・補足 |
|---|---|---|---|
| 完了 | - | M1 ドキュメントと正本の整理 | 残タスクは短期6へ移行 |
| 短期 | 1 | M2 段階 0・1: 検証の土台、版の固定、script、安全設定、template | M2-1 〜 M2-5。chezmoi を残したまま進める。Ubuntu の安定化、profile の境界、cloud-init の修正を含む |
| 短期 | 4 | Obsidian vault の git 管理 | 独立 |
| 短期 | 5 | クロスプラットフォーム設計の前提整理 | M2 の `MISE_ENV` の表で決めた。残りは長期 M5 |
| 短期 | 6 | ドキュメント参照リンクの自動チェック | 済 (M8-5)。CI での動作は次の push で確かめる |
| 短期 | 7 | 公開 repo の secret 露出の是正 | M8-1。他に依存しない。最優先 |
| 短期 | 9 | GitHub 既定アカウントの `budybye` 統一 | 独立。gh `hosts.yml` の `user:` が `boborder` のまま |
| 中期 | 1 | M2 段階 2: 配置と復号を mise へ移し、chezmoi を消す | M2-6 〜 M2-9。段階 1 の確認 (M2-5) が終わってから |
| 廃止 | - | M3 Chezmoi 機能の標準化 | chezmoi をなくすため、M2 に統合 |
| 中期 | 3 | M4 品質・セキュリティ監査 | 継続 |
| 中期 | 4 | M6 Mise 最適化と軽量化 | M2 完了後 |
| 中期 | 5 | M7 Kali Linux 対応 (Docker / VM RDP) | M2 完了後 |
| 中期 | 6 | M8 dayjobdoor/dotfiles との比較に基づく取り込み | 多くは M2 で行う。残りは shell の起動 (M8-3) |
| 長期 | 1 | M5 Windows / WSL と汎用化 | M2 の Windows の手順を実機で広げる |

## 短期目標

- [ ] M2 の段階 0 と 1 (M2-1 〜 M2-5) を終える
- [ ] GitHub 既定アカウントを `budybye` にし (source 管理の gh `hosts.yml` の `user:` を含む)、`boborder` は `gh auth switch` で切り替える。既定にするのは `budybye` だけで、`boborder` / `dayjobdoor` は下記の org 別 identity としてだけ repo に載せる。既定アカウントの決定に path-based `includeIf` は使わない。symlink mode のため `gh auth switch` は source の `hosts.yml` を直接書き換える (現在の値は `user: boborder`)。済: git / jj の既定 identity は budybye、`~/Developer/{dayjobdoor,boborder}` 配下だけは git の `includeIf "gitdir:"` と jj の `[[--scope]]`、ssh Host (`github-dayjobdoor` / `github-boborder`) で org 別 identity に固定している
- [ ] Obsidian vault を git 管理に組み込み、dotfiles リポジトリとの同期境界と運用方針を定義する
- [x] 参照リンクと実ファイル構成の定期チェックを自動化した (`lint.yaml`)
- [ ] 公開 repo に残る平文 passwd と GitHub PAT、pre-commit の secret scan の不在を是正する (M8-1。秘密鍵の暗号文は passphrase を防壁として公開 repo に置き続ける)

## 中期目標

### M1: ドキュメントと正本の整理(完了)

- [x] README にドキュメント索引と正本パスを統合
- [x] 設計書を `docs/architecture.md` に統一
- [x] `docs/test.md` を追加（現 `docs/testing.md`）
- [x] `docs/tasks.md` の運用を `ROADMAP.md` に移行
- [x] Superpowers の2つの計画を README、docs、ROADMAP に統合

### M2: chezmoi から mise への移行

chezmoi をなくし、package、OS 設定、tool、dotfiles、復号を mise だけで扱う。設計、コード、採点表、元の計画から変えた点は [docs/mise-migration.md](docs/mise-migration.md) に置く。

**狙い**: 設定を編集すると、そのまま repo の差分になる。版は repo だけが決める。失敗した適用は失敗として見える。1 コマンドで元に戻せる。

| 段階 | 作業 | 変わるもの | 次へ進む条件 | 戻し方 |
| --- | --- | --- | --- | --- |
| 0. 土台 | M2-1 | CI と既存の不具合。マシンは変わらない | `test.yaml` の全 job が成功し、`arbitre` が 0 で終わる | commit を revert |
| 1. script | M2-2 〜 M2-5 | package、OS 設定、安全設定を mise の hook へ。自動更新と template をなくす。配置は chezmoi のまま | 全 job が成功し、M2-5 の確認が全て通る。採点が 25 点以上 | commit を revert し、`make init` |
| 2. 配置 | M2-6 〜 M2-9 | 配置と復号を mise へ。chezmoi を消す | 全 job が成功し、VM で切替、巻き戻し、再切替が通る。採点が 28 点以上 | 設計文書の `rollback.sh` |

段階 1 で止めてもよい。script、package、安全設定が整い、chezmoi は配置だけを担う。

**全体の決まり**

- 1 つの作業を 1 つ以上の commit にし、整形や改名だけの変更は分ける。段階 2 は `mise-only` branch で行う
- `make init`、`make update`、`make apply`、`make check`、`make verify` の名前と意味は変えない
- 検査には、わざと壊して失敗する対照を付ける。成功だけを見る検査は、検査が動いていないことに気づけない
- 秘密情報を template、log、引数に入れない

#### M2-1: 検証の土台を直す (段階 0)

- [x] `test.yaml` に `workflow_dispatch` を足し、branch でも動かせるようにした。`tag.yaml` は push で始まった test だけを受ける
- [x] `lxd` と `rpi` の `cloud-init status --wait` の失敗と警告を job の失敗にし、xrdp と SSH の公開鍵も見る (`.github/scripts/ci-cloud-init.sh`)。`ssh_import_id` は、GitHub の匿名の上限で失敗するので `ssh_authorized_keys` に替えた
- [x] cloud-init の 5 file の schema 不適合を直し、`mise run lint:cloud-init` を CI に足した。Ubuntu 26.04 に無い `docker-compose` と `qemu-user-static` も、`docker-compose-plugin` と `qemu-user-binfmt` に替えた
- [x] `clean-space.sh` を GitHub の runner だけで動かす
- [x] `arbitre`、`hadolint`、`shellcheck` を `lint.yaml` に足した
- [x] WinGet の `fastfetch` を `Fastfetch-cli.Fastfetch` に直し、`.gitattributes` に `* text=auto eol=lf` を書いた
- [x] branch で `test.yaml` と `lint.yaml` を動かし、全 job が成功した
- 完了条件: `test.yaml` を branch で動かして全 job が成功する。cloud-init の file を 1 つ壊すと失敗する (手元で確認済み)

#### M2-2: 版を固定する (段階 1)

- [x] `self_update.auto` と `tool_update.global_auto` を切った。各マシンが `mise.lock` を書き換えなくなる
- [x] `npm.package_manager` を `aube` にし、npm の依存まで `locks/` に記録した。切り替えた後は `mise install --locked` を実行する。実行するまで npm の tool が動かない
- [x] 無い、または古い mise を `install.sh` が入れ直す
- [x] `min_version` を `hard` と `soft` で書き、CI は `soft` を読む (`mise run lint:config`)。`bump` が上げるのは `soft` だけ。1 つの値にすると、週次の更新を取り込んだマシンで全ての mise が止まる (実際に Mac で起きた)
- [x] base image を digest で固定した。上げるのは `bump` なので、dependabot に `docker` は足さない
- [x] 週 1 回、版を上げる PR を作り、その branch で検査を動かす `bump.yaml` を書いた
- [x] `main` に入れ、`bump.yaml` で PR #3 を作って merge した
- [x] `cache_prune_age = "1d"` にし、適用の後に `mise cache prune` を実行する
- [ ] 他のマシンで `make update` を実行する (mise と tool も揃える)
- [x] branch で `test.yaml` を動かし、全 job が成功した。Linux 4 job で 197 件、macOS で 195 件の tool が全て入った
- 完了条件: 空の `ubuntu:26.04` で `mise install --locked` が成功し、`git status` に差分が出ない。Mac を 1 週間使っても `mise.lock` が変わらない

#### M2-3: script を mise の hook と task に移す (段階 1)

- [x] `install.sh`、`make update`、`make apply` が、chezmoi の後に `scripts/bootstrap.sh` (`mise bootstrap`) を呼ぶ。`MISE_ENV` を付けると役割を保存する
- [x] `tools.toml` を `tools.unix.toml` に改名し、設定を `config.{macos,linux,windows,appstore,gui,docker,rdp}.toml` に分けた。`[bootstrap.macos.*]` は今の版で非推奨の警告が出ないので、改名しない
- [x] chezmoi の script 9 本、`Brewfile`、`packages.yaml` を消した。残る script は `age` (M2-7)、VS Code と Cursor のリンク (配置を止めた。M2-6 で消す)、zsh の cache (M2-6) だけ
- [x] Homebrew の一覧は、実際に入っている `Brewfile` の側に合わせた。CI に入れない 9 件と App Store の 2 件は `config.appstore.toml` にある
- [x] Brave の apt repo は fingerprint 付きの `[bootstrap.apt.sources]`、Docker は `setup:docker-repo` で鍵の fingerprint を確かめる。`[bootstrap.apt.sources]` には template を書けず、Ubuntu と Debian の URL を分けられない
- [x] GUI アプリは `github:` tool と `http:` tool にした。Ferdium は、これで初めて入った
- [x] package と OS の設定の失敗は全体の失敗、tool と skill の失敗は警告にした。CI は、tool の欠けを失敗にする
- [x] CI で `make init` を 2 回実行し、`mise ls --missing`、`mise bootstrap plan --detailed-exitcode`、`chezmoi verify` を通す (`.github/scripts/ci-check-apply.sh`)
- [x] Windows の 2 種類の runner で `mise bootstrap --dry-run` を実行する
- [x] 手動で動かした `test.yaml` は、Full と Slim の image も build する
- [x] 自分の Mac に適用した
- [x] 2 週間の試用の代わりに、Multipass の Ubuntu 26.04 (arm64) で `gui,docker,rdp,server` を適用し、再起動の後に RDP で入って確かめた: 画面、「nihongo」から「日本語」への変換、音が `xrdp-sink` に流れること、アプリ 7 個の起動、AppArmor の profile、再起動後の 2 回目の適用。CLI の tool は 6 個に絞った。音を耳で聞くことと x64 の画面は試していない
- 完了条件: `debian:trixie-slim` の root と `ubuntu:26.04` の一般ユーザーで、`install.sh` が 2 回続けて成功する。存在しない package を足した branch で `test.yaml` が失敗する

#### M2-4: RDP、SSH、Docker を安全にする (段階 1)

- [x] `config.rdp.toml` と `setup:rdp`: TLS だけ、root 不可、汎用の転送 session を消す。xrdp の再起動は設定が変わったときだけで、RDP で接続中なら後に回す
- [x] 音は apt の `pipewire-module-xrdp` と `pulseaudio-utils`。後者は `apt autoremove` に消されるので、手動で入れた印を付ける
- [x] `~/.xsession` を設定 file にした (`home-rdp/.xsession`)。ログアウトで PipeWire を終わらせる。`entrypoint.sh` と cloud-init から `.xsession` を書く処理を消した
- [x] 日本語入力: im-config を使わず、変数は `/etc/X11/Xsession.d`、fcitx5 の起動は `/etc/xdg/autostart` に置いた
- [x] `config.server.toml`: sshd は鍵だけ。鍵が無い、root で適用した、22 以外で待っている、のどれかなら設定を書く前に止まる。書いた後に `sshd -T` で効いているかを見る。どちらも package と service の hook なので、M2-6 で動かす必要はない
- [x] `ufw allow 3389` を消し、private network だけ (IPv4 3 件、IPv6 2 件) に開く。Tern の remote が使う UDP `8376` も同じ範囲に開く
- [x] Docker の公開 port を `127.0.0.1` に限る (`/etc/docker/daemon.json`)。compose の network にも効く
- [x] apt に `--force-confold` を設定した
- [x] desktop container から `privileged` を外した (Dev Container は Docker in Docker のため残す)。TLS の鍵を container ごとに作り直す。Full image の menu の項目にだけ `--no-sandbox` を付けた
- [x] `tests/desktop.sh`: 別の container から RDP でログインし、XFCE、日本語入力、音、アプリ 6 個の起動、`/sec:rdp` と root の拒否、ログアウト後に daemon が残らないことを見る
- [x] `tests/server.sh`: 鍵なしで止まる、鍵だけの SSH、`3389` の範囲、公開 port、再起動の後を見る。先に読まれる設定がパスワードを許すと、適用が失敗する
- [x] 2 つの test を branch の CI で通した (`desktop` は Full image、`server` は LXD)
- 完了条件: 2 つの test が CI で成功し、対照 (`security_layer=negotiate`、パスワードを許す設定) では失敗する

#### M2-5: template をなくす (段階 1 の終わり)

- [x] `git/user.conf`、`jj/config.toml`、`.ssh/config` を、tool 自身の条件分岐に替えた。`.ssh/config` は M2-6 まで実ファイルで配る (リンク先が group 書き込み可だと、ssh が設定を拒む)。`mpd/mpd.conf` だけは OS 別の directory が要るので M2-6 まで残す
- [x] `authorized_keys` と `.pub` 3 件を commit した。`AGENTS.md` の写し 4 件をリンクにした。Windows には `.gemini/AGENTS.md` を配らない
- [x] `ssh -G github.com` の結果が変更前と同じことを、macOS と Ubuntu 26.04 で確かめた (`ignoreunknown` の行を除く)
- [x] Ubuntu でログインし直すと `make apply` が `.local/bin` の確認待ちで止まる不具合を直した (`umask = 0o22`)
- [x] 同じ食い違いが `.local/share` にもあり (`.profile` は 700、chezmoi は 755)、Linux で 2 回目の `make init` が止まっていたのを直した。CI は 2 回目の前にログインをはさむ
- [ ] `main` に入れた後、既存の Ubuntu のマシン全部で `make init` を 1 回実行する。まだ止まっていないマシンも含む。`make update` は chezmoi の設定を作り直さないので、`umask` が効かない
- [x] 2 週間使う代わりに、macOS、Ubuntu 26.04、Debian 13 の一時 HOME で、前の版からの更新、回線なしの 28 回の適用、アプリによる書き換え、鍵の交換、巻き戻しと再更新を試した。Ubuntu の VM では、鍵でのログインを再起動と鍵の交換をはさんで試した
- 巻き戻しは `make init` で行う。`make update` だけでは、作者名の data が無いので止まる
- 完了条件: `~/.config/jj/config.toml` を編集すると `git diff` に出る。上の確認が全て通る。採点が 25 点以上なら `pre-mise` tag を付ける

#### 段階 1 の採点 (2026-12-31)

26 点。次へ進む条件の 25 点を超えた。A4 (Windows の実機)、E2 と E5 (配置と巻き戻し) は段階 2 で満たし、D4 は採らない。

- [x] B2: 依存を lock できない `sherlock` をコメントアウトした
- [x] B4: mise は公式の binary を `scripts/mise.sha256` と照らし、chezmoi と age は `mise.lock`、Homebrew の導入 script は commit と checksum で固定した
- [x] E1: 2 つの Dockerfile と cloud-init の重なる package を外した。残すのは、clone して `make init` を始めるのに要るものだけ
- [x] F3: 別のモデルに文書と実装を照らさせ、26 件を直した

#### M2-6: 配置と入口を mise に移す (段階 2)

- [x] `tests/` の `dotfiles.sh` を先に書き、失敗を確かめる。一時 HOME に適用し、次を見る: ずれが無い、切れたリンクが無い、実 file が `npmrc` と `authorized_keys` だけ、`~/.local/bin/jjj` と `scouter` を実行できる、`MISE_ENV` なしでは `~/.ssh` と omp の `models.yml` が無い
- [x] `home/` を設計文書の配置へ移す。改名だけで 1 commit。`.gitignore` に `*.local.toml` を足す
- [x] `install.sh` を設計文書の版に替え、`make` の中身を `mise dot` に替える。`make verify` は `mise dot status --missing` と `mise bootstrap plan --detailed-exitcode`
- [x] `mpd/mpd.conf` を共通部分と OS 別の `output.conf` に分け、`mpd` が読み込むことを見る
- [x] theme、font、cheat を commit か checksum で固定した (今は `.chezmoiexternal.toml`。mise に移す時も同じ値を使う)
- [ ] Zen、Zed、Vicinae、Obsidian、Ferdium、GitHub Desktop の `curl | sh` と checksum なしの download をやめ、`github:` tool にする。Electron アプリには AppArmor の profile を置く
- [x] Dockerfile の package の段と tool の段を分け、token は tool の段だけに渡す
- [x] VS Code を消す (もう使わない。2026-12-31 に配置と導入だけを止めた): `home/.config/Code/`、`run_onchange_after_vscode.sh.tmpl`、`home/.chezmoidata/extensions.yaml`、`.vscode/`、`config.windows.toml` と `cloud-init/template.cfg` のコメント。Dev Container は残し、`devcontainer.json` の VS Code の設定だけを見直す
- 完了条件: `pre-mise` を chezmoi で適用した HOME と、内容と実行権限が一致する

#### M2-7: 復号を mise の task に移す (段階 2)

- [ ] 切替前に、5 つの `.age` を自分の Mac で復号できるか確かめる。内容は出さず、今の file と hash を比べる
- [x] `secrets:unlock` と `secrets:seal` を作る。既存の file は変えない。`0600` で一時 file から rename し、端末が無ければ失敗する
- [x] `home/key.txt.age` を消す。`age.key_file` を `~/.config/age/mise.txt` に移し、Claude の `settings.json` の拒否 path も合わせる
- 完了条件: 試験用の暗号文で、既存 file が変わらず、誤った passphrase では何も残らない

#### M2-8: chezmoi を消す (段階 2)

- [x] `.chezmoi*` と `.chezmoiroot`、tool の chezmoi を消す。repo 直下に `99.0.0` と書いた `.chezmoiversion` を置き、切り替えていないマシンの `chezmoi update` を止める。`pre-mise` を適用した HOME で、`chezmoi update` と `apply --dry-run` が版不足で止まることを見る
- [x] README、AGENTS.md、docs、`.agents/skills/dotfiles/SKILL.md`、alias、`cheat` を直す。`docs/directory.md` の、実在しない `output-styles` などの記述も直す
- [x] `mise-tasks/lint/docs` から、`home/` を起点とみなす規則を外す
- 完了条件: `git grep -il chezmoi` に残るのが、停止用の file、移行の記録、履歴、外部リンク集だけ。Full と Slim の image を branch から build でき、Slim に xrdp と docker が入っていない

#### M2-9: 採点して切り替える (段階 2)

- [x] 使い捨ての Ubuntu の VM で、切替、巻き戻し、再切替を行う
- [ ] Windows 11 の実機か VM で新規導入を行う。`main` に入れる条件だったが、試さずに入れた
- [x] 設計文書の採点表で採点し直す。採点せずに `main` に入れた後で測り、24 点だった (条件は 28 点以上)
- [ ] 足りない項目を直す: 文書から chezmoi の説明を消す (F3)、omp の自動更新を止めるか決める (B3)、Windows (A4)。theme、font、cheat の抜け (B4) と `dx` の `--privileged` (D2) は直した
- [x] Mac を切り替える (2026-12-31)。`make verify` でずれが無い。3 日待たずに `main` に入れると決めた
- [x] `mise-only` を `main` に入れる (`044e028a`、`0.8.212`)。切り替えていないマシンは他に無い。旧設定のマシンが見つかったら、`make update` をせずに先に切り替える。すると古い配置が消え、リンクが切れて shell が壊れる
- [ ] Mac で `make update` が通ることを見る
- [ ] 全マシンの切替から 2 週間たったら、`*.pre-mise` と `~/.config/chezmoi` を中身を見て消す (`key.txt` は平文の鍵)。chezmoi が残した `~/.config/vim/autoload/plug.vim` と `~/.config/ipfs/config` (秘密鍵を含む。この Mac には無い) も消す
- [ ] 残す決定を `docs/architecture.md` と `docs/tech.md` に移し、[docs/mise-migration.md](docs/mise-migration.md) を消す
- すぐ戻す条件: `make verify` が失敗する、新しい shell が開かない、GitHub に SSH で入れない

#### 以前の M2 で済んだこと

- [x] ssh_setup を明示実行のみ・非破壊に保つ (`chezmoi apply` で SSH 鍵を生成・置換しない。新規生成は `ssh_setup --generate`。`.chezmoiscripts` からは呼ばれず、既存の鍵は上書きしない)
- [x] age 暗号化した `~/.ssh/id_ed25519_dayjobdoor` を source に加えた (`home-ssh/.ssh/encrypted_private_id_ed25519_dayjobdoor.age`。公開鍵 `id_ed25519_dayjobdoor.pub` と `github-dayjobdoor` Host も追加済み)

M2 の後に残すもの: mise の `[env]` に age で暗号化した値を置く runtime secret。使う前に、鍵の分離を `docs/security.md` に書く。

### M3: Chezmoi 機能の標準化 (廃止)

chezmoi をなくすので行わない。生きている項目は M2 に移した: script の失敗と冪等性は M2-3、external の固定は M2-6、秘密情報の境界は M2-7、適用と巻き戻しの確認は M2-9、検査を飛ばさないことは M2-1 と M2-6。

### M4: 継続的な品質・セキュリティ監査

- [ ] template、script、attribute、platform branch の CI 検証を強化
- [ ] secrets と supply chain の baseline / post-change review を実施
- [ ] package parity と duplicate authority を定期監査
- [ ] script の移行 (M2-3) の前に baseline 監査 (inventory・secret posture・script risk) を実施し、縮退後に security review を再実施する
- [ ] CI failure policy と recovery 手順を更新
- [x] mise の `lockfile = true` (`lockfile_platforms` は macOS arm64 と Linux x64・arm64、グローバル tool は `mise lock --global`) を有効化
- [x] グローバルの mise `yes` を削除し `activate_aggressive = false` にした。`env_file = '.env'` は意図的に復活させた (cwd と全ての親ディレクトリの `.env` を trust 確認・変数の絞り込み無しで読むため、未信頼 repo の `.env` も効く)。root `mise.toml` の `[env] _.file = '.env'` はコメントアウトしてあり何も足さない
- [x] claude `settings.json` の `permissions.allow` を read-only・開発ループのコマンドに絞り、`ask` (git push、`chezmoi execute-template`) と `deny` (secret・破壊的操作) を追加
- [x] `home/.config/ipfs/` を tree から削除した (PrivKey は公開 git 履歴と過去の IPFS pin に残る。`ipfs.yaml` も廃止した)

### M6: Mise 最適化と軽量化

正本の一本化、script の重複の解消、CLI / GUI / Docker の分離は M2 で行う。ここには、その後の軽量化だけを置く。

- [ ] Slim image を小さくする (tool だけで約 13 GB)。tool を CLI とその他に分ける
- [ ] CI、Docker、WSL のキャッシュと並列実行を最適化し、再現性を維持したまま実行時間を短縮する
- [ ] package parity、生成物、キャッシュ容量を定期測定し、軽量化の効果を検証する
- [ ] sheldon `plugins.toml` の `[plugins.git-open]` に `apply = ["PATH"]` を設定するか検討する。`activate_aggressive = false` にした結果、defer された git-open が PATH の先頭に残る (中身は `git-open` のみで実害は無い)

### M7: Kali Linux 対応 (Docker / VM RDP)

- [ ] Docker: Kali GUI image を追加し、xrdp + XFCE セッションを Ubuntu Full image と共通化する
- [ ] VM: Kali cloud-init を LXD 経路で追加する (multipass は Ubuntu 専用、OrbStack machine は Ubuntu / Debian 専用のため Kali は LXD のみ。image は `images:kali/current/cloud` — `current` エイリアスは cloud-init 無しの `default` variant を解決するため `cloud-init status --wait` が破綻する)
- [ ] mise の設定で kali を扱う (`auto_env` では `debian` になる)。未知環境は fail-closed を維持する
- [ ] CI: test.yaml に Kali LXD ジョブ、Docker build 検証に Kali image を追加する
- [ ] docs (tech.md, requirements.md, testing.md) に Kali の位置づけを記録する

### M8: dayjobdoor/dotfiles との比較に基づく取り込み

比較元は [dayjobdoor/dotfiles](https://github.com/dayjobdoor/dotfiles) (Ubuntu 26.04 専用・mise 管理。本 repo から派生し、起動速度・CI・公開前提の secret 運用を作り直したもの)。先方が mise だけで動いていることを、M2 の根拠にした。M2 と重なる項目は M2 に移し、ここには残りだけを置く。

#### M8-1: 公開 repo の secret 露出 (短期 7)

- [x] cloud-init の平文 `passwd:` を削除した。鍵だけで入り、RDP 用 password は起動後に `passwd` で設定する (旧い値は履歴に残る)。公開 GHCR image の既定 `ubuntu:ubuntu` と NOPASSWD sudo は仕様として維持する
- [x] 秘密鍵と `key.txt` の age 暗号文 (`home-ssh/.ssh/encrypted_private_id_{ed25519,ed25519_boborder,ed25519_dayjobdoor,rsa}.age`、`home/key.txt.age`) は公開 repo に置き続ける (現状維持)。防壁は passphrase の強度だけで、後から取り消せない。記録は `docs/security.md` の脅威表。外す場合は各マシンで `ssh_setup --generate` し、公開鍵だけを template で配る
- [x] `.gitignore` に `age.txt`、`*.pem`、`*.key`、`rclone.conf`、`*.local` を足した
- [x] 送る前に gitleaks で検査する `jj push` を置いた (jj は Git の hook を動かさないため、`.githooks` ではなく jj の alias にした。`jj git push` は検査しない。CI は `secrets.yaml` が push ごとに履歴全体を検査する)
- [x] repo ルートの `.env` と `.devcontainer/.env` から GitHub PAT の複製を消した。置き場は `~/.env` の `MISE_GITHUB_TOKEN` だけで、`make` が Docker build へ渡す (スコープなしで、公開履歴にも無いため、再発行は任意)
- 完了条件: `git grep -nE '^[[:space:]]*(passwd|plain_text_passwd)[[:space:]]*:' -- cloud-init` が 0 件。`gitleaks git --redact` が通る

#### M8-2: CI が収束を検証する (M2-1 / M2-3)

- 済: `make test` と `make verify` はドリフトで失敗を返す (4f0080e)
- 残りは M2-1 (cloud-init の失敗を隠さない) と M2-3 (必須と任意の区別、2 回目の適用、収束の検査) で行う

#### M8-3: shell 起動コスト (M6)

- 根拠: `docs/problems.md` によれば AI agent は bash を login shell で起動し、毎回 `.profile` を読む。`.profile` だけを `env -i HOME=<tmp> sh -c '. ~/.profile'` で 5 回測ると、`home/.profile` は 0.06〜0.14 秒 (2026-11-01、初回のみ 0.14 秒。毎回の `chmod -R 755 ~/.local/share/mise/installs` を削除して、以前の 0.17〜0.26 秒から短縮した)、djd の `.profile` は 0.06〜0.09 秒 (macOS)。`home/.profile` は `command -v` を 70 回、`mkdir -p` を 64 回実行し、毎回 mpd の起動 (496 行〜) と `mkcert -CAROOT` (289 行) も行う
- [ ] `.profile` を export のみにし、`mkdir` / `touch` / mpd 起動を mise の hook へ移す (M2-3 の後) (`chmod -R` は削除済み)
- [x] `LC_ALL` と `TERM`、`TERMINFO` の強制をやめた (`LANG` のみ)。mise は `bootstrap` の出力を英語前提で解析する箇所があり、djd は日本語ロケールで ufw の判定が壊れた (mise 2026.10.23)。bootstrap の実行時は、M2-3 で `LC_ALL=C.UTF-8` を付ける
- [x] `.zprofile` から `.zshrc` を再読み込みしない (済: 対話 shell では読まず、非対話 login (`zsh -lc`) だけ読む。mux の自動起動は `.zlogin`)
- [x] `compinit` は 2 回呼ぶ構成で確定（採用済みの決定。`.zshenv` の `skip_global_compinit=1` で Ubuntu の `/etc/zsh/zshrc` の呼び出しは止めた。`.zshrc` が早い段階で `compinit -C` を実行して `compdef` を使えるようにし、`sheldon/plugins.toml` の `zsh-defer compinit -d` が `zsh-completions` の fpath が出そろった後に補完定義を取り込む。どちらも削除しない）
- [x] `eval "$(tool init)"` を `$XDG_CACHE_HOME/zsh/init/` にキャッシュする（済: starship / zoxide / atuin / direnv / uv・omp の補完。前後の値は `docs/testing.md`）。`mise activate` は PATH を、`sheldon source` は plugins.toml の編集を出力に含むので除外する。`chezmoi apply` の後にキャッシュを消す
- 完了条件: `hyperfine 'zsh -i -c exit'` の前後の値を `docs/testing.md` に記録する。`zsh -ic true` が何も出力しない

#### M8-4: supply chain とコンテナ (M4)

- [x] `sheldon/plugins.toml` の 19 plugin を `rev` で固定した。更新は `sheldon-bump` (手順はファイル先頭)
- [x] Actions の `uses:` を commit SHA に固定し、dependabot (週次、cooldown 7 日) で追う。全 workflow の既定を `contents: read` にし、`MISE_GITHUB_TOKEN` は要る step にだけ渡す。checkout は資格情報を残さない (タグを push する `tag.yaml` だけ残す)。image の build には `GITHUB_TOKEN` でなく権限なしの PAT を渡す
- `privileged` を外す作業は M2-4、base image の固定は M2-2 で行う
- [x] `make git-commit` (`git add -A` から `push origin main` まで) を廃止した (jj 運用と矛盾し、作業中のトークンまで公開しうる)
- workflow と Dockerfile の lint は M2-1 で行う (jactionlint は `arbitre` に改名され、`tools.toml` に登録済み)
- 完了条件: `git grep -nE 'uses: .*@v[0-9]'` が 0 件。`arbitre .github/workflows/*.yaml` が通る

#### M8-5: docs の整合 lint (短期 6)

- [x] 文書の検査 `mise run lint:docs` を置いた。djd 版は日本語の見出しを扱えないので、移植せず Python で書いた
- [x] `mise.toml` の `[tasks.help]` を `make help` にした
- 完了条件: `mise run lint:docs` が CI で通る。短期 6 を完了にする

#### M8-6: server の堅牢化と profile

M2-3 (`MISE_ENV` で役割を分ける) と M2-4 (firewall、sshd、Docker の公開 port) で行う。

#### M8-7: xrdp 音声

M2-4 で行う。根拠: Ubuntu 26.04 の apt に `pipewire-module-xrdp` 0.2-2build1 がある (xrdp 0.10.1)。先方の `test:desktop` は、`pactl get-default-sink` が `xrdp-sink` を返すまで待つ形で通り、autostart の項目を消した image では失敗する。

#### M8-8: 2 回目の比較 (2026-12-29、先方の `f7aceaf`)

M2 に取り込んだもの: 対照を付けた RDP と server の test、接続中に xrdp を再起動しないこと、apt の設定 file の質問を避けること、compose の network にも効く公開 port の制限、有効な sshd の値の確認、IPv6 の firewall、fingerprint 付きの apt repo、Electron アプリの AppArmor profile、container ごとの TLS 鍵、token を渡す build の段の分離、mise の cache の掃除。

M2 の後に判断するもの:

- [ ] `make doctor` を、ずれの原因と直し方を 1 行ずつ出す検査にする。`mise bootstrap plan` では見えない xrdp、sshd、sheldon の lock も見る
- [ ] CI の LXD を、Ubuntu の archive の incus に替える。今は `latest/edge` を使い、版が固定されていない
- [x] sheldon の plugin が全て `rev` を持つことを `lint:config` で確かめる

見送り: djd の「Ubuntu 26.04 専用」というスコープ、全マシンに desktop を入れる構成、版を固定しない方針、alias の最小化 (本 repo は mac / Windows / WSL を持ち、lock で版を揃える)。`symlink-each` は M2 で採る。

## 長期目標

### M5: Windows / WSL と汎用化

- [ ] Windows native の package bootstrap を安定化し、設定 file も配るか決める
- [ ] WSL2 を Linux CLI profile として検証し、Windows native との差分を文書化する
- [ ] macOS、Ubuntu、Windows、WSL、Docker で共有できる profile / feature 境界を整理する
- [ ] ユーザー名・ホスト名・OS 固有分岐を減らし、未知の環境でも安全に fail-closed する

## リリース方針

- バージョンの正本は SemVer の git tag
- `tag.yaml` は test 成功後に release と tag を作成する
- `push.yaml` は tag を対象に GHCR image を公開する
- `latest` はリリース済み image の alias として扱う
- main push は test 成功後に `tag.yaml` が tag と release を作り、`push.yaml` を起動して release image を公開する (docs のみの push は test が走らないので公開しない)。`push.yaml` 自体は main push では起動しない

## 更新ルール

1. 目標やマイルストーンを変更したら、このファイルを更新する
2. 実装手順やチェック項目はこのファイルに記録する
3. 完了条件は `docs/testing.md` と対応する workflow / command にリンクする
4. 技術の採用可否は `docs/tech.md` と実設定ファイルを更新してから記録する

## 関連ドキュメント

- [README](README.md)
- [要件定義](docs/requirements.md)
- [アーキテクチャ](docs/architecture.md)
- [検証ガイド](docs/testing.md)
- [技術スタック](docs/tech.md)
- [セキュリティ](docs/security.md)
- [chezmoi から mise への移行の設計](docs/mise-migration.md)
- [ドキュメント](docs/)
