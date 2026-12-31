# 仮想マシン

cloud-init は、`make init` を始めるのに要るものだけを入れる。画面、RDP、Docker は `make init` の後から使える。

| file | 使う所 |
| --- | --- |
| `multipass.yaml` | `make vm-create` |
| `orbstack.yaml` | OrbStack の machine |
| `lxd.yaml` | LXD。CI の `lxd` の job も使う |
| `user-data`、`network-config` | Raspberry Pi 用。CI の `rpi` の job も `user-data` を使う |
| `template.cfg` | 実機やクラウド用のひな形 |

`mise run lint:cloud-init` が、公式の schema で調べる（cloud-init のある Linux で動かす）。

## Multipass

```sh
make vm-create
make ssh
cd ~/dotfiles && MISE_ENV=gui,docker,rdp,server make init   # VM の中で
```

`make vm-stop`、`vm-start`、`vm-info` で操作し、`make clean-vm` で消す。

## OrbStack

```sh
orb create ubuntu orb-dev -c cloud-init/orbstack.yaml            # Debian 13 は debian:trixie
```

machine からは Mac の `/Users` が見えるが、**そこにある repo を直接使わない**。配置はリンクなので、machine の中の書き込みが Mac の作業ツリーを変えてしまう。写してから適用する。

```sh
REPO=$PWD
orb -m orb-dev -u root su "$USER" -s /bin/bash -c \
  "mkdir -p ~/dotfiles && tar -C $REPO --exclude=.git --exclude=.jj --exclude=graphify-out --exclude=tmp --exclude=.env --exclude=.DS_Store -cf - . | tar -C ~/dotfiles -xf - && cd ~/dotfiles && SANDBOX=1 GITHUB_TOKEN=$MISE_GITHUB_TOKEN bash install.sh"
```

`GITHUB_TOKEN` が無いと、GitHub の API の回数制限で tool の導入が止まる。
