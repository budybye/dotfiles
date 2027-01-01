---
name: security
description: dotfiles セキュリティ — 脅威モデルとレビューチェックリスト
---

# セキュリティガイド

このリポジトリの秘密情報・信頼境界・供給鎖リスクの整理です。プロのペンテストの代替ではありません。実施タイミングは [ROADMAP.md](../ROADMAP.md) の「各段階の最後に確かめること」に従います。

## 秘密の境界

| 種類 | 例 | 担当 | パス / 取得方法 |
|------|-----|------|-----------------|
| 暗号化済み秘密ファイル | `secrets/*.age`（SSH 秘密鍵、`.env`） | **mise task** | `mise run secrets:unlock` / `secrets:seal` で passphrase 復号・暗号化（`0600`、既存ファイルは不変、TTY 必須） |
| passphrase | `secrets/*.age` の復号 | **ユーザー** | `mise run secrets:unlock` の実行時に手動入力。どこにも保存しない |
| Mise direct-age | ランタイム API キー（age 暗号化した env 値は未使用） | **mise** | `~/.config/age/mise.txt`（raw identity） |
| GitHub token | Mise の公開 GitHub metadata 取得 | **外部 credential** | CI の `MISE_GITHUB_TOKEN`（repo secret、権限なし。Docker build にも BuildKit secret として渡す）、local の `gh` credential fallback |
| SSH の公開鍵 | `~/.ssh/authorized_keys` と `.pub` 3 件 | **repo** | commit した鍵をそのまま配る。GitHub の鍵を替えたら、`home/ssh/.ssh/` の該当 file も直して各マシンで適用する。Tern の remote も、つなぐ端末の鍵を接続先の `authorized_keys` に足す。一覧に無い鍵は次の適用で消える（`copy` で上書きされる）ので、端末の公開鍵 (`tern@…`) を先にここへ足し、手放した端末の行は消す。2026-12-31 より前からある Ubuntu のマシンは、先に `make init` を 1 回実行する (しないと、適用が確認待ちで止まることがある)。適用が成功するまで、古い鍵でログインできる |
| CI / Docker | secrets、private key | **役割の境界** | `MISE_ENV` に `ssh` を入れない。復号は手で動かす task だけなので、暗号文のまま残る |

`.age` は標準の age 形式なので、task が壊れても `age -d` で復号できる。新しいマシンでは passphrase を 5 回打つ。負担になったら fnox を検討する（1 回で済むが、5 件の登録し直しと新しい鍵が要る）。

### fnox と Bitwarden の試作（2027-01-01）

使い捨ての Vaultwarden と偽の秘密で、macOS だけで試した。Linux と Windows はまだ。

| 試したこと | 結果 |
|---|---|
| token を、要るコマンドにだけ渡す（`fnox exec`） | できる |
| Bitwarden に届かない時や施錠中に、手元の控え（age）を使う | できる。先に `fnox sync` が要る |
| AI に偽の値を渡し、決めた相手にだけ本物を送る（`fnox proxy run --sandbox`） | できる |
| SSH の鍵を Bitwarden から `fnox files write` で置く | **できない**。最後の改行が消え、ssh が鍵を読めない（fnox 1.56 と 1.59） |
| SSH の鍵を age で暗号化して fnox に置く | できる |

**原則:** `secrets/*.age` は passphrase 暗号、Mise direct-age は runtime env 専用。両者の passphrase/key は共用しない。

### `~/.env` の token を Bitwarden から使う

値は Bitwarden に移してある。`~/.env` の行は、次の手順を 1 件ずつ終えてから消す。`XRPL_SEED` と、秘密でない項目（接続先の host や port）は `~/.env` に残す。

1. ロックを解除する。

   ```sh
   export BW_SESSION="$(bw unlock --raw)"
   bw sync
   ```

2. `~/.config/fnox/config.toml` の `[secrets]` に、置き場所だけを書く。値は書かない。`項目名` だけならパスワード欄、`項目名/欄の名前` ならその欄を読む。

   ```toml
   CLOUDFLARE_API_KEY = { value = "項目名" }
   CLOUDFLARE_API_TOKEN = { value = "項目名/欄の名前" }
   ```

3. 読めることを確かめ、オフライン用の控え（この Mac の鍵で暗号化したもの）を作る。値は表示されない。

   ```sh
   fnox check
   fnox sync --provider cache --global
   ```

4. 使うコマンドにだけ渡す。

   ```sh
   fnox exec --only CARGO_REGISTRY_TOKEN -- cargo publish
   fnox exec --only CLOUDFLARE_API_KEY -- omp # pi も同じ
   fnox exec --only MISE_GITHUB_TOKEN -- make docker-build
   ```

5. 動いたら、`~/.env` からその行を消し、新しい端末で `env | cut -d= -f1` に名前が出ないことを見る。

- 先に `~/.env` から消さない。omp と pi の Cloudflare の接続先は `CLOUDFLARE_API_KEY` を、Docker の build は `MISE_GITHUB_TOKEN` を読む
- Bitwarden で値を替えたら、3 をもう一度行う。控えは古い値のまま残る
- `~/.env` は平文で置いてあった。移し終えたら、token を発行し直して古いものを無効にする
- `~/.config/fnox/` は repo に入れない。`age.txt` は控えを開く鍵

## 脅威モデル（要約）

| 資産 | 脅威 | 緩和 |
|------|------|------|
| `secrets/*.age` の passphrase | シェル履歴・ログへの露出 | 対話入力（端末が無いと止まる）。環境変数・repo に保存しない |
| Mise age identity | CI/Docker への混入 | `~/.config/age/mise.txt` を image/source に含めない |
| SSH private key | パーミッション不備。暗号化済みの鍵（`secrets/id_*.age`。履歴には `key.txt.age` も残る）は公開リポジトリにあり、2026-12 までの履歴は IPFS にも pin されていたため、オフライン総当たりに晒され、漏えいしても履歴から撤回できない（ROADMAP の 1）。安全性は passphrase の強度だけに依存する。`ipfs` の設定はツリーから削除済みだが、旧 PrivKey は git 履歴と過去の IPFS mirror に残る | scrypt passphrase、`secrets:unlock` が `0600`（`.ssh` は `0700`）で置く |
| GitHub token | ログ・image layer への混入。ローカルの `~/.env` に平文の GitHub PAT が残っている | CI の既存 token、local `gh` fallback。`ARG`/`ENV` に保存しない。PAT の失効・再発行は未実施（ユーザー作業） |
| devcontainer | ビルド時の秘密混入。公開 Full image の既定認証情報（`CMD ["ubuntu", "ubuntu", "yes"]` = パスワード `ubuntu`、`NOPASSWD:ALL`、`EXPOSE 3389`）。Slim image も同様に `CMD ["ubuntu", "ubuntu", "no"]` = パスワード `ubuntu`、`ubuntu` / 開発ユーザーに `NOPASSWD:ALL`、`EXPOSE 22`（`openssh-server` 入り）。第3引数が `no` でも sudoers で付与される | image の `MISE_ENV` に `ssh` を入れない、Dockerfile に secrets なし（BuildKit secret のみ）。既定パスワードは image 側では未対処で、`make docker-run` / compose は `127.0.0.1` にのみ公開する |
| 外部アーカイブ | tag drift / API rate limit | age GitHub external を使用しない。cheat・WhiteSur ×4 は `[bootstrap.repos]` の commit、fonts は `setup:gui` の sha256 で固定する。`bump` の対象外なので、上げる時は中身の差分を見て手で書き換える |
| mise 設定 | cwd より上位の `.env` や設定ファイルの混入 | `trusted_config_paths` は `~/dotfiles` のみ。グローバルの `env_file = '.env'` は設定している（`config/conf.d/settings.toml`。理由は [architecture](architecture.md#env-を確認なしで読む)）。cwd と全ての親ディレクトリの `.env` を trust 確認も変数の絞り込みも無しで読み、`LD_PRELOAD` / `NODE_OPTIONS` 等も export されるため、clone した未信頼 repo の `.env` が緩和なしで効く。`~/.env` は `mise run secrets:unlock` が `secrets/env.age`（age パスフレーズ暗号。公開リポジトリにあり、守るのはパスフレーズのみ）から配置し、mise は dotenv を復号できない。`yes` は設定しない（`paranoid` は無効）。リポジトリ直下 `mise.toml` の `[env] _.file = '.env'` はコメントアウト中 |
| macOS Gatekeeper | 未確認アプリの実行ダイアログ | 緩和なし。`config.macos.toml` の `LSQuarantine = false` で意図的に無効化している |


## レビューチェックリスト S1–S8

| # | 確認 | 方法 |
|---|------|------|
| S1 | `home/` に平文秘密がない | `gitleaks git .` |
| S2 | `secrets/*.age` が passphrase で復号できる | 空のフォルダを `TARGET_HOME` に渡して `mise run secrets:unlock` |
| S3 | CI/Docker に秘密を配らない | `make test`（役割なしの HOME に `.ssh` が無いことを見る） |
| S4 | Dockerfile に private key/token がない | Dockerfile / build log 確認 |
| S5 | GitHub token が source state/image layer にない | `GITHUB_TOKEN` / `MISE_GITHUB_TOKEN` の経路確認 |
| S6 | age identity の権限が `600` | `stat ~/.config/age/mise.txt` |
| S7 | Mise `age.strict` が意図せず無効化されていない | Mise config review |
| S8 | 外部 URL と install script が supply-chain 境界内にある | `[bootstrap.repos]`、`config/tasks/setup/`、`scripts/` の review |

### 実施ゲート

| ゲート | 必須 |
|--------|------|
| 配置・役割・image の変更時 | S1–S4 |
| Mise runtime age 使用前 | S5–S7 |
| 外部 URL / bootstrap 変更時 | S8 |

## Open findings

監査・レビューの正式な指摘一覧はまだ無い。当面は、上の脅威モデルが「未対処」と明記している項目を open として扱う。

- 平文の GitHub PAT がローカルの `~/.env` に残っている。失効・再発行は未実施（ユーザー作業）
- 公開 Full / Slim image の既定パスワード `ubuntu` と `NOPASSWD:ALL`。image 側では未対処で、`make docker-run` / compose が `127.0.0.1` にのみ公開することでしのいでいる
- 暗号化済み秘密鍵が公開リポジトリと過去の IPFS mirror に残り、安全性が passphrase の強度だけに依存する（ROADMAP の 1）
- Dev Container は `privileged` で動く。Docker in Docker に要る。手元の開発用に限る
- グローバルの `env_file = '.env'` が、trust 確認なしで親ディレクトリの `.env` を読む。残すと決めた（理由は [architecture](architecture.md#env-を確認なしで読む)）
- `~/.env` の `XRPL_SEED` が、全ての端末と、そこから動かす AI に見える。残すと決めた。控えがあり、失っても困らない額しか入れない

## GitHub token を差し替える

現状は、スコープなしの classic PAT が次の 3 か所に同じ値で入っています。差し替えるときは全てそろえ、確認してから旧 token を revoke します。

| 場所 | 変数 | 差し替え方 |
| --- | --- | --- |
| `~/.env`（`secrets/env.age` から展開） | `MISE_GITHUB_TOKEN` | `~/.env` を編集後 `mise run secrets:seal env`。暗号文が変わるので commit して push する |
| GitHub Actions の repo secret | `MISE_GITHUB_TOKEN` | `gh secret set` |
| 実行中の shell | `MISE_GITHUB_TOKEN` | `export`、または新しい shell を開く |

```sh
# 1. 新しい token を作る: fine-grained PAT、Public repositories (read-only)、権限なし、期限あり
#    https://github.com/settings/personal-access-tokens/new
# 2. 画面にも履歴にも残さず読み込む (zsh)
read -s "NEW?new token: "
# 3. 差し替える
# ~/.env の MISE_GITHUB_TOKEN を書き換えてから暗号化する（age の passphrase が要る）
mise run secrets:seal env
GH_TOKEN="$(env -u GITHUB_TOKEN gh auth token --user budybye)" \
  gh secret set MISE_GITHUB_TOKEN --repo budybye/dotfiles --body "$NEW"
export MISE_GITHUB_TOKEN="$NEW"
# 4. 確認する
GH_TOKEN="$MISE_GITHUB_TOKEN" gh api /user --jq .login
# 5. 確認後に旧 token を revoke する: https://github.com/settings/tokens
```

PAT は API から消せないため、revoke は GitHub の画面で行います。
