# dotfiles

macOS と Linux の設定、package、OS の設定、ツールを、[mise](https://mise.jdx.dev/) だけで揃える個人の dotfiles。

## 入れる

`git`、`make`、`curl` がある所で動かす。

```sh
git clone https://github.com/budybye/dotfiles.git ~/dotfiles
cd ~/dotfiles
make init
```

初回だけ、マシンの役割を `MISE_ENV` で選ぶ。選ばないと CLI だけの構成になる。選んだ役割は保存され、次からは要らない。

| マシン | 初回のコマンド |
| --- | --- |
| 自分の Mac | `MISE_ENV=ssh,appstore make init` |
| 画面つきの Linux（RDP で入る） | `MISE_ENV=gui,docker,rdp make init` |
| SSH でも入る Linux の VM | `MISE_ENV=gui,docker,rdp,server make init` |
| CLI だけの Linux | `make init` |

役割を足すときは、全ての役割を付けて `make apply` を動かす。[外す手順](docs/architecture.md#役割を外す)は別にある。Windows は [アーキテクチャ](docs/architecture.md#windows) に手順がある。

## 毎日使う

```sh
make update   # main の最新を取り込んで適用する
make diff     # 適用すると変わるものを見る
make apply    # 手元の変更を適用する
make doctor   # ずれの原因と直し方を出す
make test     # 一時 HOME に配置して確かめる
make help     # 全ての命令
```

設定ファイルは `~/dotfiles` へのリンクなので、`~/.config/` の側で編集しても、そのまま repo の差分になる。

## 対応する環境

| 環境 | 状態 |
| --- | --- |
| macOS（Apple Silicon） | CI で毎回適用する |
| Ubuntu 26.04（x64、arm64） | CI で毎回適用する |
| Debian 13（x64、arm64） | CI で毎回適用する。12 は glibc が古く、動かない tool がある |
| Docker | [image の使い方](.devcontainer/README.md) |
| Multipass、OrbStack、LXD | [仮想マシンの作り方](cloud-init/README.md) |
| Windows 11 | package だけ。設定は配らない |
| WSL、Kali Linux | まだ。[ROADMAP](ROADMAP.md) にある |

## 文書

| 文書 | 内容 |
| --- | --- |
| [アーキテクチャ](docs/architecture.md) | しくみ、置き場所の決まり、決めた理由 |
| [検査とリリース](docs/testing.md) | 手元と CI の検査、版の付け方 |
| [セキュリティ](docs/security.md) | 秘密の置き場所、脅威、token の差し替え |
| [困った時](docs/problems.md) | OS やツールの癖と直し方 |
| [キーと配色](docs/keymap.md) | どの層がどのキーを使うか |
| [参考リンク](docs/references.md) | 公式文書への入口 |
| [ROADMAP](ROADMAP.md) | 残りの作業 |
