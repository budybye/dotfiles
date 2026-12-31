# Docker の image

| image | 中身 | tag |
| --- | --- | --- |
| Full（`Dockerfile`） | XFCE の画面、xrdp、全ての tool | `ubuntu-full`、`debian-full` |
| Slim（`slim.Dockerfile`） | CLI の tool と SSH | `ubuntu-slim`、`debian-slim` |
| Dev（`devcontainer.json`） | Dev Container 用 | `dev` |

`ghcr.io/budybye/dotfiles` に、amd64 と arm64 を公開している。どの image にも、秘密鍵と token は入っていない。

## 使う

```sh
make docker-ghcr-run     # 公開済みの Full を取ってきて動かす
make up                  # Compose で組み立てて動かす
make down
make docker-build        # 手元で Full を組み立てる（Slim は docker-slim-build）
make docker-build DOCKER_DISTRO=debian
make exec                # ubuntu-dev の中に入る
make logs
```

画面には、RDP で `127.0.0.1:33389` へつなぐ。

- 組み立てには、GitHub 上の `DOTFILES_REF`（既定は `main`）を clone して使う。**push していない変更は入らない**
- `make up`、`make docker-run`、`make docker-ghcr-run` は同じ port を使うので、同時には動かせない。Compose だけは `RDP_PORT` で変えられる
- `make docker-pull` は、同じ tag の手元の image を上書きする
- 既定のパスワードは `ubuntu`。外に開くときは必ず変え、VPN か tunnel を通す

## 組み立てに要る token

mise が GitHub の情報を取るので、手元での組み立てには `MISE_GITHUB_TOKEN` が要る。`make` が `~/.env` から BuildKit secret として渡す。

- `gh auth token` は書き込みの権限を持つので渡さない
- Dockerfile の `ARG` / `ENV` や `.devcontainer/.env` に書かない
- 差し替え方は [セキュリティ](../docs/security.md#github-token-を差し替える)
