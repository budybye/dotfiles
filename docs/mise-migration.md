---
name: mise-migration
description: chezmoi から mise への移行の設計。移行が終わったら消す
---

# chezmoi から mise への移行の設計

作業の順番、合格条件、戻し方は [ROADMAP の M2](../ROADMAP.md#m2-chezmoi-から-mise-への移行) に書く。このファイルは、その作業で使う設計とコードを持つ。M2-9 が終わったら、残す決定だけを [architecture.md](architecture.md) と [tech.md](tech.md) に移し、このファイルを消す。

確認した版: mise 2026.12.21 (Linux の試作)、2026.12.18 (macOS の試作)、chezmoi 2.75.0。

## なぜ移すか

- chezmoi の `mode = "symlink"` は、template、実行ファイル、暗号化ファイル、`private_` のファイルをコピーで置く。手元で直しても repo に反映されない
- package、OS 設定、tool は既に mise が持つ。chezmoi の script は、その前後をつなぐだけになっている
- [dayjobdoor/dotfiles](https://github.com/dayjobdoor/dotfiles) が、同じ構成を Ubuntu だけで先に動かしている。amd64 と arm64 の CI で、導入、RDP、firewall、module の取り外しまで試している

mise に移すだけでは template の問題は直らない。mise の `mode = "template"` も実ファイルを書くため、先に template をなくす。

## 構成

```text
~/dotfiles/
├── install.sh          mise を入れ、リンクを張り、mise bootstrap を呼ぶ
├── home/               macOS / Linux 共通 (.agents/skills の自作 skill を含む)
├── home-macos/         karabiner, sol, cmux, applist, mpd/output.conf
├── home-linux/         fcitx5, fusuma, mpd/output.conf
├── home-ssh/           .ssh/config, authorized_keys, *.pub
├── home-rdp/           .xsession
├── home-secrets/       omp の models.yml
├── secrets/            今の *.age (暗号文のまま移す)
├── shared/AGENTS.md    5 か所からリンクする
├── tests/              dotfiles.sh, server.sh, desktop.sh
└── mise-config/        ~/.config/mise からリンクする
    ├── miserc.toml     auto_env = true, env_conf_d = true
    ├── config.toml     min_version, 共通設定
    ├── config.{macos,linux,windows}.toml
    ├── config.{ssh,secrets,appstore,gui,docker,rdp,server}.toml
    ├── conf.d/{settings,tools.unix,dotfiles.unix}.toml
    ├── agents.yaml, mise.lock, locks/
    └── tasks/{setup,secrets}/
```

`mise/` や `.config/mise/` という名前にしない。mise が、この repo 自身の設定として読んでしまう。

OS は `auto_env` が選ぶ。残りは `MISE_ENV` で指定し、`install.sh` が `--save-env` で `miserc.local.toml` に保存する。この file は checkout の中にできるので、`.gitignore` に `*.local.toml` を足す。

| 環境 | `MISE_ENV` |
| --- | --- |
| 自分の Mac | `ssh,secrets,appstore` |
| Ubuntu VM (multipass) | `ssh,gui,docker,rdp,server` |
| LXD (budybye) | `ssh,secrets,gui,docker,rdp,server` |
| GitHub Actions の Linux、Full image | `gui,docker,rdp` |
| macOS の CI、Slim / Dev image | 指定しない (空文字も渡さない) |

- 指定を忘れると、SSH も秘密情報も配らない最小構成になる
- `debian`、`wsl`、`linux` などは `auto_env` が使う名前なので、役割の名前にしない。`debian` は Ubuntu でも有効になる
- `env_conf_d` と `auto_env` は `miserc.toml` でだけ効く。今の `settings.toml` の `env_conf_d = true` は効いていない
- project が自分の `MISE_ENV` や `.miserc.toml` を持つと、上の選択が置き換わり、module の tool が「No version is set」で止まる。その project の `.miserc.local.toml` に、マシンの module も書く

## template の置き換え

| 対象 | 今 template な理由 | 置き換え |
| --- | --- | --- |
| `git/user.conf`、`jj/config.toml` | 環境ごとの作者名 | `budybye` に固定する。別 account は今の `includeIf` と `--when.repositories` に任せる |
| `mpd/mpd.conf` | OS ごとの出力先 | 共通部分に `include "output.conf"` を書き、`output.conf` を OS 別の directory に置く。directory が要るので M2-6 で行う |
| `.ssh/config` | macOS だけの keychain | `IgnoreUnknown UseKeychain` と `Match exec "test $(uname) = Darwin"` |
| `AGENTS.md` など 4 件 | 同じ文書の取り込み | `shared/AGENTS.md` へのリンク |
| `authorized_keys`、`.pub` 3 件 | GitHub から公開鍵を取得 | 公開鍵を commit する |

実ファイルで残すのは 2 件だけ。

- `~/.config/npm/npmrc`: 各マシンの token が書き込まれる
- `~/.ssh/authorized_keys`: repo の編集ミスで SSH に入れなくなるのを防ぐ

マシンごとの差が要るときは、上から順に選ぶ: tool 自身の `include` → OS や役割の directory → mise の `variants` → repo に入れない local ファイル → template。

### リンクが実ファイルに変わったとき

別名で保存してから置き換えるプログラムは、リンクを実ファイルに変える。`mise dot status --missing` が失敗し、`mise dot apply` は上書きを拒んで止まる。編集を残すなら `mise dot add <path>` で repo に取り込み、捨てるなら実ファイルを消して適用し直す (macOS の試作で確認)。

リンクのまま書き込むプログラムもある (`gh auth switch`、`git config --global`、lazygit、pi)。checkout に差分が残り、同じ file が更新されていると `make update` の取り込みが止まる。差分を commit するか捨ててから更新する。

## 設定

### `conf.d/settings.toml` で変える行

```toml
self_update.auto = false          # 版は mise.lock と min_version だけで決める
tool_update.global_auto = false
npm.package_manager = "aube"      # 依存まで lock できるのは aube だけ
task.run_auto_install = false     # 小さな task で全 tool の導入が始まるのを防ぐ
cache_prune_age = "1d"            # 展開済みの tool と同じ中身の archive が、既定では 30 日残る
```

`env_file = '.env'` は変えない。clone しただけの repo の `.env` も読むが、project の `.env` が何もせずに効くことを優先する (2026-12-29 に決定)。採らなかった案は 2 つ。承認制の `paranoid = ["env_files"]` は、`.env` を編集するたびに `mise trust` が要り、それまでその directory では mise 経由の tool が全て失敗する。`~/.env` だけを名指しで読む案は、project ごとに設定が要る。

### `conf.d/dotfiles.unix.toml`

```toml
[settings]
dotfiles.root = "~/dotfiles"

[bootstrap.hooks]
post-dotfiles = 'rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/init"'
# tool は 1 つ失敗しても残りを使えるようにし、後の hook も動かす
final = "{{ mise_bin }} install -y || {{ mise_bin }} install -y || echo '一部の tool を導入できなかった。make verify で確認する' >&2"

[dotfile_groups.home]
root = "home"

[dotfile_groups.home.entries]
"~/.config/npm/npmrc" = { mode = "copy", permissions = "0600", create_if_missing = true }
"~/.config/pi/agent/AGENTS.md" = { source = "../shared/AGENTS.md" }
"~/.config/claude/CLAUDE.md" = { source = "../shared/AGENTS.md" }
"~/.config/opencode/AGENTS.md" = { source = "../shared/AGENTS.md" }
"~/.config/omp/profiles/god/agent/RULES.md" = { source = "../shared/AGENTS.md" }
"~/.gemini/AGENTS.md" = { source = "../shared/AGENTS.md" }
```

`~/.agents/skills` には、自作 skill のリンクと、`setup:skills` が入れる配布 skill の実体が同居する。mise は配布 skill に触れない (macOS の試作で確認)。

### `config.linux.toml`

```toml
[bootstrap.user]
login_shell = "/usr/bin/zsh"

[bootstrap.hooks]
# cloud user にはパスワードが無く chsh が認証を求めるので、sudo で先に変える
pre-user = """
if [ "$(getent passwd "$(id -un)" | cut -d: -f7)" != /usr/bin/zsh ]; then
  if [ "$(id -u)" -eq 0 ]; then chsh -s /usr/bin/zsh; else sudo chsh -s /usr/bin/zsh "$(id -un)"; fi
fi
"""
# OS が置いた初期ファイルのままなら消す。手を加えたファイルは残り、mise が衝突として止まる
pre-dotfiles = """
for f in .bashrc .profile; do
  for stock in "/etc/skel/$f" "/usr/share/base-files/dot$f"; do
    if [ ! -L "$HOME/$f" ] && cmp -s "$stock" "$HOME/$f"; then rm "$HOME/$f"; fi
  done
done
"""
post-packages = "{{ mise_config_dir }}/tasks/setup/locale"

[dotfile_groups.home-linux]
root = "home-linux"

# desktop と server の hook は、package が持つ設定ファイルを書き換える。次の更新で apt が
# 「どちらを使うか」を聞いて止まるので、手元の版を残すと先に決めておく
[bootstrap.files."/etc/apt/apt.conf.d/90dotfiles-conffiles"]
content = """
Dpkg::Options { "--force-confdef"; "--force-confold"; };
"""
mode = "0644"
owner = "root"
group = "root"
phase = "pre-packages"

# 署名鍵は fingerprint で固定する。鍵が変わると適用が止まる
[bootstrap.apt.sources.brave-browser]
uris = "https://brave-browser-apt-release.s3.brave.com"
suites = "stable"
components = "main"
architectures = "amd64 arm64"
key = "https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg"
fingerprint = [
  "DBF1 A116 C220 B8C7 164F 9823 0686 B784 2003 8257",
  "47D3 2A74 E9A9 E013 A4B4 926C 68D5 13D3 6A73 CD96",
  "B2A3 DCA3 50E6 7256 740D F904 DE4E C67B E4B0 DCA0",
]
```

fingerprint は使う前に [Brave の署名鍵の一覧](https://brave.com/signing-keys) と照らす。Docker の apt repo は Ubuntu と Debian で URL が違い、`auto_env` では分けられない (どちらも `debian`)。`uris` に template が使えるかを M2-3 で試し、使えなければ `setup:docker-repo` で分ける。

### `config.rdp.toml` と `tasks/setup/rdp`

package は `xfce4`、`xfce4-terminal`、`dbus-x11`、`xrdp`、`xorgxrdp`、`pipewire`、`pipewire-pulse`、`wireplumber`、`pipewire-module-xrdp`、`pulseaudio-utils`。`post-packages` hook から次を呼ぶ。`final` に置くと、tool の導入に失敗したとき、暗号化なしの方式と root ログインを許す初期設定のまま残る。

```bash
#!/usr/bin/env bash
#MISE description="xrdp を TLS だけにし、root ログインと汎用の転送 session を止める"
set -euo pipefail
sudo=""; if [ "$(id -u)" -ne 0 ]; then sudo="sudo"; fi

# 画面ロックは RDP で黒画面になり、im-config は xrdp のログインを壊し、pulseaudio は pipewire-pulse と競合する
for p in light-locker xscreensaver im-config pulseaudio; do
  if dpkg -s "$p" >/dev/null 2>&1; then
    $sudo env DEBIAN_FRONTEND=noninteractive apt-get purge -y -o DPkg::Lock::Timeout=120 "$p"
  fi
done

ini_value() { # ini_value <file> <section> <key>
  awk -v s="[$2]" -v k="$3=" '
    $0 == s { on = 1; next } /^\[/ { on = 0 }
    on && index($0, k) == 1 { print substr($0, length(k) + 1); exit }' "$1"
}
set_ini() { # set_ini <file> <section> <key> <value>
  if [ "$(ini_value "$1" "$2" "$3")" = "$4" ]; then return; fi
  $sudo sed -i "/^\[$2\]/,/^\[/ s/^$3=.*/$3=$4/" "$1"
  # 設定名が変わったら黙って通さない
  [ "$(ini_value "$1" "$2" "$3")" = "$4" ] || { echo "$1 の [$2] に $3 がない" >&2; exit 1; }
}
drop_section() { # drop_section <file> <section>
  grep -qx "\[$2\]" "$1" || return 0
  $sudo sed -i "/^\[$2\]/,/^\[/{/^\[$2\]/d;/^\[/!d}" "$1"
  if grep -qx "\[$2\]" "$1"; then echo "$1 の [$2] を消せなかった" >&2; exit 1; fi
}
set_ini /etc/xrdp/xrdp.ini Globals security_layer tls
set_ini /etc/xrdp/sesman.ini Security AllowRootLogin false
drop_section /etc/xrdp/xrdp.ini vnc-any
drop_section /etc/xrdp/xrdp.ini neutrinordp-any
if ! grep -qw ssl-cert <<<"$(id -nG xrdp)"; then $sudo adduser --quiet xrdp ssl-cert; fi

# 変わったときだけ再起動する。RDP で入っている最中は、その画面ごと切れるので後に回す
if systemctl is-active -q xrdp.service 2>/dev/null; then
  stamp="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/xrdp-restart"
  if [ ! -e "$stamp" ] || [ /etc/xrdp/xrdp.ini -nt "$stamp" ] || [ /etc/xrdp/sesman.ini -nt "$stamp" ]; then
    if pgrep -x xrdp-chansrv >/dev/null; then
      echo "RDP で接続中なので、xrdp を再起動していない。ログアウト後に: sudo systemctl restart xrdp-sesman xrdp" >&2
    else
      $sudo systemctl restart xrdp-sesman.service xrdp.service
      mkdir -p "${stamp%/*}"; touch "$stamp"
    fi
  fi
fi
```

`home-rdp/.xsession` は、[dayjobdoor/dotfiles の `.xsession`](https://github.com/dayjobdoor/dotfiles/blob/f7aceaf/home/.xsession) を元にする。元の計画の版は `exec startxfce4` で終わるので、ログアウトの後も PipeWire が残る。先方の版は、終わるときに自分が起動した daemon を止め、`wireplumber` が落ちたら起動し直す。

### `config.server.toml`

```toml
[bootstrap.packages]
"apt:openssh-server" = "latest"
"apt:ufw" = "latest"

[bootstrap.hooks]
post-packages = "{{ mise_config_dir }}/tasks/setup/server-check"      # 鍵が無ければ、sshd を変える前に止まる
# 書いた設定が本当に効いているか。段階 1 は dotfiles の段を飛ばし、その hook も動かないので final に置く
final = "{{ mise_config_dir }}/tasks/setup/sshd-keys-only"             # M2-6 で pre-dotfiles に移す

[bootstrap.files."/etc/ssh/sshd_config.d/10-dotfiles.conf"]
content = """
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
"""
mode = "0644"
owner = "root"
group = "root"
notify = ["ssh"]

[bootstrap.services.ssh]
on_change = "restart"

# Docker の公開 port は ufw を通らない。ip は既定の bridge だけに効くので、
# compose が作る network のために default-network-opts も要る
[bootstrap.files."/etc/docker/daemon.json"]
content = """
{
  "ip": "127.0.0.1",
  "default-network-opts": { "bridge": { "com.docker.network.bridge.host_binding_ipv4": "127.0.0.1" } },
  "log-driver": "local"
}
"""
mode = "0644"
owner = "root"
group = "root"
notify = ["docker"]

[bootstrap.services.docker]
on_change = "restart"

[bootstrap.linux.firewall]
backend = "ufw"
default_incoming = "deny"
default_outgoing = "allow"

[[bootstrap.linux.firewall.rules]]
name = "ssh"
port = 22
protocol = "tcp"
action = "limit"

[[bootstrap.linux.firewall.rules]]
name = "rdp-10"
port = 3389
protocol = "tcp"
source = "10.0.0.0/8"
```

`3389` の規則は、`172.16.0.0/12`、`192.168.0.0/16`、`fc00::/7`、`fe80::/10` にも同じ形で足す。IPv6 が無いと、`vm.local` のような mDNS の名前でつながらないことがある。Tern の remote が直結に使う UDP `8376` も、同じ 5 つの範囲に開く。

- `server-check` は、次のどれかなら止まる: root で適用した、`authorized_keys` に有効な鍵が無い、sshd が 22 以外で待っている (firewall は 22 だけを開ける)。VM の console から入れるときのために、検査を飛ばす環境変数を 1 つ用意する
- `sshd-keys-only` は `sshd -T` で有効な値を見る。sshd は最初に読んだ値を使うので、`10-` より前の名前の file や `Match` があると、書いた設定が効かない
- 元にする実装: [server-post-packages](https://github.com/dayjobdoor/dotfiles/blob/f7aceaf/mise-config/hooks/server-post-packages)、[sshd-keys-only](https://github.com/dayjobdoor/dotfiles/blob/f7aceaf/mise-config/hooks/sshd-keys-only)

### GUI アプリを `github:` tool で入れるとき

Zen、Zed、Vicinae、Obsidian、Ferdium の実例は [先方の config.toml](https://github.com/dayjobdoor/dotfiles/blob/f7aceaf/mise-config/config.toml) にある。

- Obsidian、Vicinae、Ferdium は版を固定する。Obsidian は、`latest` がスマホ専用の版になることがある
- `asset_pattern` は platform ごとに書く。template で 1 行にすると、`mise lock` が x64 に arm64 のファイルを記録した
- 導入先の directory は版ごとに変わる。menu の項目と icon は `postinstall` で外へ写し、`Exec` は mise の shim にする
- `postinstall` の先頭で `PATH=/usr/bin:/bin` に戻す。その間は tool 自身の directory が `PATH` の先頭にある
- Ubuntu の AppArmor は、profile の無いプログラムに sandbox を作らせない。Obsidian や Ferdium などの Electron アプリは profile を置かないと起動しない。VM と実機では `--no-sandbox` を使わない。`privileged` なしの container では sandbox を作れないので、Full image の menu の項目にだけ付ける ([先方の Dockerfile](https://github.com/dayjobdoor/dotfiles/blob/f7aceaf/.devcontainer/Dockerfile))
- Zed と Zen の自動更新を止める。mise の digest の確認を通らずに中身が入れ替わる

### `install.sh`

```bash
#!/usr/bin/env bash
# mise を入れ、~/dotfiles と ~/.config/mise を結び、mise bootstrap を呼ぶ。引数はそのまま渡す。
set -euo pipefail

here="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

if ! command -v curl >/dev/null 2>&1 && [ "$(id -u)" -eq 0 ] && command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq curl ca-certificates git
fi

export PATH="$HOME/.local/bin:$PATH"
min="$(sed -n 's/^min_version = "\(.*\)"$/\1/p' "$here/mise-config/config.toml")"
[ -n "$min" ] || { echo "mise-config/config.toml に min_version がない" >&2; exit 1; }
new_enough() { # 今の mise が min 以上か
  local have; have="$(mise --version 2>/dev/null | awk '{ print $1; exit }')"
  [ -n "$have" ] && [ "$(printf '%s\n' "$min" "$have" | sort -V | head -n 1)" = "$min" ]
}
# 古い mise が残っていると、以後の適用が全て min_version で止まるので、入れ直す
if ! new_enough; then
  # pipe で sh に渡さない。途中で切れた script を実行しないため
  tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
  curl -fsSL --proto '=https' --tlsv1.2 https://mise.run -o "$tmp"
  MISE_VERSION="v$min" sh "$tmp"
  rm -f "$tmp"; hash -r
  new_enough || { echo "mise $min 以上を入れられなかった (別の場所の古い mise が先に見つかっていないか確認する)" >&2; exit 1; }
fi

link() { # link <実体> <リンク>
  if [ -L "$2" ] && [ ! -e "$2" ]; then rm "$2"; fi # checkout を動かした後に残る、切れたリンク
  if [ -e "$2" ] && [ "$(cd -P -- "$2" && pwd -P)" = "$1" ]; then return; fi
  if [ -e "$2" ]; then
    echo "$2 が既にあります。退避してからやり直してください。" >&2
    exit 1
  fi
  mkdir -p "$(dirname "$2")"
  ln -s "$1" "$2"
}
link "$here" "$HOME/dotfiles"
link "$here/mise-config" "$HOME/.config/mise"

# リンク先が group 書き込み可だと、ssh が設定を拒否することがある
chmod go-w "$here/home-ssh/.ssh/config"

# tool は final hook で入れる
args=(bootstrap -y --skip tools)
if [ -n "${MISE_ENV:-}" ]; then args+=(--save-env); fi
# 作業場所の mise.toml を混ぜない。mise は ufw の英語の表示を読むので、locale は C にする
cd "$HOME"
export LC_ALL=C.UTF-8
exec mise "${args[@]}" "$@"
```

`make apply` と `make update` も、`$HOME` から `LC_ALL=C.UTF-8` で実行する。日本語の locale では、firewall が毎回「ずれている」と判定される。

## script の移行先

| 今の script | 移行先 | 変える点 |
| --- | --- | --- |
| `linux/cli.sh` | packages、`setup:locale`、`setup:flathub`、`pre-user`、`final` | tool の失敗は 2 回試して警告にする |
| `linux/docker.sh` | `setup:docker-repo`、packages、`setup:docker` | 動かない `docker-compose` symlink をやめ、`docker compose` を使う |
| `linux/gui.sh` | `setup:gui`、`github:` tool | 呼ばれていない関数 8 個を捨てる。Ferdium は `pacstall` が apt になく入らないので、`.deb` を `github:` tool で入れる |
| `linux/setup.sh` | `config.rdp.toml`、`config.server.toml` | PulseAudio の build をやめる。`3389` の全開放をやめる |
| `darwin/bootstrap.sh` | `command_line_tools = true`、packages、`setup:rosetta`、`setup:homebrew` | Homebrew 本体は、手で `brew` を使うために残す |
| `darwin/defaults.sh` | 削除 | 全ての呼び出しがコメントアウト |
| `windows/install.ps1` | `config.windows.toml` | WinGet だけにする |
| `age.sh` | M2-7 で廃止 | `age` 本体も入れているので、復号を mise に移すまで残す。chezmoi の内蔵の age は passphrase を扱えない |
| `skills.sh` | `setup:skills` | 失敗を返し、次回に再試行する |
| `vscode.sh` | 廃止 | VS Code はもう使わない |
| `clear-init-cache.sh` | `post-dotfiles` hook | なし |
| `watch.sh` | CI の診断 step | なし |

Windows 11 は `config.windows.toml` に WinGet の 8 件を書く: `Microsoft.PowerShell`、`Microsoft.PowerToys`、`Docker.DockerDesktop`、`Brave.Brave`、`Fastfetch-cli.Fastfetch`、`jj-vcs.jj`、`ZedIndustries.Zed`、`Git.Git`。設定ファイルは今と同じく配らない。次の手順は M2-6 で `mise-config/` ができてから使える。それまでの CI では、checkout した旧 mise 設定ディレクトリを `--config-dir` に指定する。

```powershell
$env:MISE_INSTALL_SHIMS_PATH = "1"
irm https://mise.run/powershell | iex
& "$HOME\.local\bin\mise.exe" bootstrap -y --from https://github.com/budybye/dotfiles.git --from-dir "$HOME\dotfiles" --config-dir mise-config
```

## 固定する値

2026-12-29 に取得した。`[bootstrap.repos]` で commit を指定するときは `depth` を付けない。付けると、警告だけ出て取得されない。

| 対象 | 固定する値（2026-12-29 に取得） |
| --- | --- |
| cheat/cheatsheets | `36bdb99dcfadde210503d8c2dcf94b34ee950e1d` |
| CoolAller/WhiteSur-gtk-theme-cinnamon-xfce | `da784078a09d0c035b6ebfa9bc413a27ac164d4a` |
| vinceliuice/WhiteSur-gtk-theme | `d5782652d412137e26fb8ff55b55a5572e4c6995` |
| vinceliuice/WhiteSur-icon-theme | `73d8040da51a9ed74e47c7366e7e9ff437601a5c` |
| vinceliuice/WhiteSur-wallpapers | `5c1d7ca20b8de0a7efe443792c19e49277262e02` |
| HackGen_NF_v2.10.0.zip | `sha256:f8abd483d5edfad88a78ed511978f43c83b43c48e364aa29ebe4a68217474428` |
| RobotoMonoJP-Mono-Regular.ttf 5.0.0 | `sha256:bbf1f2e4c9bab90650defb194b3e19cf6a96683427913927b9de2fa2e9ddcf2b` |
| RobotoMonoJP-Regular.ttf 5.0.0 | `sha256:3fb460f52d2fc0aec0703abfb66afe5f2a5764fb838e581610ba16d052887260` |

## image

- package を入れる段と tool を入れる段を分け、`MISE_GITHUB_TOKEN` は tool の段だけに渡す。apt の script に token を見せない
- `~/.cache/mise` を BuildKit の cache mount にする。先方は、layer に残っていた archive が消えて image が 7.7 GB から 6.4 GB になった
- container ごとに xrdp の TLS 鍵を作り直す。image に焼いた鍵は、image を取得した誰もが持っている
- 実例: [Dockerfile](https://github.com/dayjobdoor/dotfiles/blob/f7aceaf/.devcontainer/Dockerfile)、[desktop-entrypoint.sh](https://github.com/dayjobdoor/dotfiles/blob/f7aceaf/.devcontainer/desktop-entrypoint.sh)

## 切替と巻き戻し

M2-5 まで適用し、`pre-mise` の版にしたマシンで行う。2 つを HOME 直下に保存し、omp、Pi、editor を閉じてから `bash ~/cutover.sh` を実行する。自分の Mac は jj で管理しているので、版の切り替えは jj と git の両方に対応させた。`step 2` は `~/.local/share/chezmoi` を `~/dotfiles` へ移すため、そこにつながる git worktree や jj workspace は切れる。実機の切替は、余分な worktree / workspace を片付けた後に行う（git worktree を残した場合は `git -C ~/dotfiles worktree repair <path>...` で戻せる）。

### `cutover.sh`

```bash
#!/usr/bin/env bash
set -eu
export LC_ALL=C.UTF-8
OLD=pre-mise
NEW=origin/mise-only
PROFILE=ssh,secrets,appstore   # このマシンの MISE_ENV。最小構成なら空にする
D="$HOME/dotfiles"
EXTERNALS=".config/cheat/community .local/share/fonts/HackGen .local/share/themes/WhiteSur-gtk-theme .local/share/themes/WhiteSur-gtk-theme-cinnamon-xfce .local/share/icons/WhiteSur-icon-theme .local/share/backgrounds/WhiteSur-wallpapers"
STEP=0
step() { STEP=$1; echo "== $1: $2"; }
trap 'rc=$?; if [ "$rc" -ne 0 ]; then if [ "$STEP" -lt 2 ]; then echo "変更前に止まりました"; else echo "step $STEP で止まりました。bash ~/rollback.sh で戻せます"; fi; fi' EXIT

is_jj() { [ -d "$D/.jj" ]; }
clean() { if is_jj; then [ -z "$(jj -R "$D" diff --summary)" ]; else [ -z "$(git -C "$D" status --short)" ]; fi; }
at() { # 今の版が $1 か。jj では、空の作業 commit の親を見る
  local r=HEAD
  if is_jj; then r=$(jj -R "$D" log -r @- --no-graph -T commit_id); fi
  [ "$(git -C "$D" rev-parse "$r")" = "$(git -C "$D" rev-parse "$1^{commit}")" ]
}
switch_to() {
  local c; c=$(git -C "$D" rev-parse "$1^{commit}")
  if is_jj; then jj -R "$D" new --quiet "$c"; else git -C "$D" switch -q --detach "$c"; fi
}

step 1 "確認だけ。何も変えない"
die() { echo "中止: $*" >&2; exit 1; }
for c in mise chezmoi git; do command -v "$c" >/dev/null || die "$c がない"; done
[ -d "$D/.git" ] || die "~/dotfiles が checkout ではない"
clean || die "~/dotfiles に未保存の変更がある"
git -C "$D" fetch -q --tags origin
at "$OLD" || die "今の版が $OLD ではない"
[ ! -e ~/.config/mise.pre-mise ] || die "前回の退避 ~/.config/mise.pre-mise が残っている"
min=$(git -C "$D" show "$NEW:mise-config/config.toml" | sed -n 's/^min_version = .*hard = "\([^"]*\)".*/\1/p')
have=$(mise --version | awk '{print $1; exit}')
[ -n "$min" ] || die "$NEW に min_version がない"
[ "$(printf '%s\n' "$min" "$have" | sort -V | head -n 1)" = "$min" ] || die "mise $have は古い ($min 以上)"
chezmoi verify --exclude=encrypted,externals,scripts || die "chezmoi と HOME に差分がある"

step 2 "checkout の実体を ~/dotfiles に移す"
if [ -L "$D" ] && [ "$(readlink "$D")" = "$HOME/.local/share/chezmoi" ]; then
  rm "$D"
  mv ~/.local/share/chezmoi "$D"
fi
step 3 "新しい layout に替える"
switch_to "$NEW"
step 4 "衝突するものを退避する"
mv ~/.config/mise ~/.config/mise.pre-mise
if [ -L ~/.config/mise.toml ]; then rm ~/.config/mise.toml; fi
for d in $EXTERNALS; do
  if [ -d ~/"$d" ]; then mv ~/"$d" ~/"$d.pre-mise"; fi
done
if [ -f ~/.config/mise.pre-mise/age.txt ]; then
  mkdir -p ~/.config/age
  install -m 600 ~/.config/mise.pre-mise/age.txt ~/.config/age/mise.txt
fi
step 5 "適用する"
MISE_ENV=$PROFILE ~/dotfiles/install.sh --force-dotfiles
step 6 "確認する"
cd ~
mise dot status --missing
echo "切替完了"
```

### `rollback.sh`

```bash
#!/usr/bin/env bash
# どの step で止まっても、何度でも実行できる
set -eu
D="$HOME/dotfiles"
if [ -L "$D" ] || [ -d "$D" ]; then :; elif [ -d ~/.local/share/chezmoi ]; then ln -s ~/.local/share/chezmoi "$D"; fi
if [ -L ~/.config/mise ]; then rm ~/.config/mise; fi
rm -f "$D/mise-config/miserc.local.toml" # 残すと、再切替が「未保存の変更」で止まる
c=$(git -C "$D" rev-parse "pre-mise^{commit}")
if [ -d "$D/.jj" ]; then jj -R "$D" new --quiet "$c"
else
  # プログラムがリンク越しに書いた差分があると、switch が拒否して途中で止まる
  [ -z "$(git -C "$D" status --short)" ] || git -C "$D" stash push -q -u -m "rollback-$(date +%s)"
  git -C "$D" switch -q --detach "$c"
fi
if [ -d ~/.config/mise.pre-mise ]; then mv ~/.config/mise.pre-mise ~/.config/mise; fi
for d in .config/cheat/community .local/share/fonts/HackGen \
  .local/share/themes/WhiteSur-gtk-theme .local/share/themes/WhiteSur-gtk-theme-cinnamon-xfce \
  .local/share/icons/WhiteSur-icon-theme .local/share/backgrounds/WhiteSur-wallpapers; do
  if [ -d ~/"$d.pre-mise" ]; then rm -rf ~/"${d:?}"; mv ~/"$d.pre-mise" ~/"$d"; fi
done
(cd "$HOME" && mise install -y --locked chezmoi) # 切替後の mise prune で消えていることがある
PATH="$(cd "$HOME" && mise bin-paths chezmoi | head -n 1):$PATH" # 切替後に開いた端末の PATH には無い
chezmoi apply --force --exclude=encrypted,externals,scripts --source="$HOME/dotfiles"
chezmoi verify --exclude=encrypted,externals,scripts --source="$HOME/dotfiles"
echo "巻き戻し完了"
```

- 戻るのは設定ファイル。導入した package とログインシェルは残る
- 上書きされた実ファイルは `~/.local/state/mise/dotfiles-backups/` に残る。copy で上書きしたものは残らない
- 復号済みの SSH 鍵と `~/.env` には触れない
- repo に残っていた差分は、git なら `git stash list`、jj なら前の作業 commit に残る
- `main` に入れた後は、各マシンで `git switch main` (jj は `jj new main`) をして通常の更新に戻す
- 全マシンの切替から 2 週間たったら、`~/.config/chezmoi` と `*.pre-mise` を中身を見てから消す。`~/.config/chezmoi/key.txt` は平文の age 鍵なので残さない

## 採点表

1 項目 1 点。「今」は `9f939af` での値、「根拠」が「実装後」のものは、まだ動かして確かめていない。M2-9 で採点し直し、28 点未満なら `main` に入れない。今は 14 点、試作で確かめた分まで足すと 22 点。

2026-12-31 に `0.8.212` を実物で採点し直した結果は **24 点**。`main` に入れる条件の 28 点に届いていなかった。0 点の項目 (採らない D4 を除く):

| # | 理由 | 状態 |
| --- | --- | --- |
| A4 | Windows の CI は一覧を読むだけで、設定を適用しない。実機や VM でも導入していない | 残る |
| B3 | omp の `config.yml` の `marketplace.autoUpdate` と `update.auto` が、各マシンで版を上げる | `notify` と `false` にした。omp 本体の版は `mise.lock` で決まり、プラグインは手で上げる |
| B4 | 上の「固定する値」の theme、font、cheat を入れる設定が、chezmoi を消したときに抜けた | `[bootstrap.repos]` と `setup:gui` で戻した |
| D2 | alias の `dx` が、desktop container を `--privileged` で起動していた | 外した |
| F3 | `docs/` の 7 件と `DESIGN.md` が、まだ chezmoi での配置を説明している | 実装に合わせて直した |

A4 以外を直して 28 点。

### 対応環境

| # | 合格条件 | 今 | 移行後 | 根拠 |
| --- | --- | --- | --- | --- |
| A1 | macOS の導入を CI で実行する | 1 | 1 | 済 |
| A2 | Ubuntu 26.04 の x64 と arm64 の導入を CI で実行する | 1 | 1 | 済 |
| A3 | Debian 13 の導入を CI で実行する | 1 | 1 | 済 |
| A4 | Windows 11 の設定適用を CI で実行し、実機か VM で 1 回導入する | 0 | 1 | 実装後 |
| A5 | container image と VM の定義がある | 1 | 1 | 済 |

### 再現性

| # | 合格条件 | 今 | 移行後 | 根拠 |
| --- | --- | --- | --- | --- |
| B1 | 全 tool の版を lock で固定する | 1 | 1 | 済。197 件 |
| B2 | npm と Python の tool は、依存まで lock で固定する | 0 | 1 | 試作 |
| B3 | 各マシンが勝手に版を上げない | 0 | 1 | 試作 |
| B4 | 外部の theme、font、installer を commit か checksum で固定する | 0 | 1 | 実装後。cheat の固定だけ試作で確認 |
| B5 | mise 本体と base image の版を固定する | 0 | 1 | 実装後 |

### 検証

| # | 合格条件 | 今 | 移行後 | 根拠 |
| --- | --- | --- | --- | --- |
| C1 | push ごとに導入を試す | 1 | 1 | 済 |
| C2 | 2 回目の適用と、配置のずれを検査する | 0 | 1 | 試作 |
| C3 | 必須処理の失敗が CI の失敗になる | 0 | 1 | 実装後。package の失敗だけ試作で確認 |
| C4 | RDP のログイン、音、拒否すべき接続を試す | 0 | 1 | 試作 |
| C5 | push がなくても定期的に build する | 1 | 1 | 済 |

### 安全性

| # | 合格条件 | 今 | 移行後 | 根拠 |
| --- | --- | --- | --- | --- |
| D1 | 秘密情報を暗号化し、履歴を CI で走査する | 1 | 1 | 済 |
| D2 | RDP は TLS だけ、root 不可、private network だけ。desktop container は `privileged` なし | 0 | 1 | 試作 |
| D3 | server の SSH は鍵だけ、root 不可。鍵がなければ変更前に止まる | 0 | 1 | 試作 |
| D4 | 未承認の `.env` を読み込まない | 0 | 0 | 採らない |
| D5 | Actions を commit SHA で固定する | 1 | 1 | 済 |

### 保守

| # | 合格条件 | 今 | 移行後 | 根拠 |
| --- | --- | --- | --- | --- |
| E1 | package の一覧が 1 つだけ | 0 | 1 | 実装後 |
| E2 | 設定を編集すると、そのまま repo の差分になる | 0 | 1 | 試作 |
| E3 | 呼ばれていない script と関数がない | 0 | 1 | 実装後 |
| E4 | 入口が `make` に揃っている | 1 | 1 | 済 |
| E5 | 切替を 1 コマンドで戻せる | 0 | 1 | 試作 |

### 文書

| # | 合格条件 | 今 | 移行後 | 根拠 |
| --- | --- | --- | --- | --- |
| F1 | 索引と方針がある | 1 | 1 | 済 |
| F2 | リンクとパスを CI で検査する | 1 | 1 | 済 |
| F3 | 文書と実装が一致する | 0 | 1 | 実装後。元の計画の時点で 6 件: `env_conf_d` の置き場所、`docs/directory.md` の 2 件、ROADMAP の 2 件、Dockerfile のコメント |
| F4 | 既知の問題と対処がある | 1 | 1 | 済 |
| F5 | 設計の理由がある | 1 | 1 | 済 |

D4 は満たさないと決めた (`env_file` を今のまま使う)。満点は 29 点になる。

## 元の計画から変えた点

元の計画は `9f939af` を元にした試作で、2026-12-29 に受け取った。その後の repo の変更と、dayjobdoor/dotfiles で動いている実装 (`f7aceaf`) に合わせて、次を変えた。

| 変えた点 | 理由 |
| --- | --- |
| `.env` の承認制 (`paranoid`) を入れない | 編集のたびに承認が要り、それまで tool が全て止まる |
| Docker の `default-network-opts` を足す | `ip` だけでは、compose の network の port が全ての interface に開く |
| apt の `--force-confold` を足す | `xrdp.ini` を書き換えた後の更新が、質問で止まる |
| xrdp の再起動は、変わったときだけ。接続中は後に回す | 毎回再起動すると、RDP の中で `make update` したときに画面ごと切れる |
| sshd は、書いた後に有効な値も確かめる | 前に読まれる file や `Match` があると、設定が効かない |
| firewall に IPv6 の private network を足す | mDNS の名前が IPv6 を返す |
| 古い mise は入れ直し、installer は file に落としてから動かす | `min_version` を上げたとき、全ての適用が止まる |
| Electron アプリの AppArmor profile を足す | `github:` tool にすると、Ubuntu で起動しない |
| 切替の script を jj に対応させる | 自分の Mac の checkout は jj 管理で、`git switch` の前提と違う |
| 収束の検査に `mise bootstrap plan --detailed-exitcode` を足す | `mise dot status` は、package、file、service、firewall のずれを見ない |
| `mas` を `appstore` に分ける | CI で App Store に sign in できず止まる |
| 全マシンを切り替えてから `main` に入れる | 残りのマシンの更新が、古い配置を消して shell を壊す |
| 自作 skill 13 個を配置に含める | `9f939af` の後で `~/.agents/skills` に移した |

## 確認の記録

元の計画の試作 (Linux):

| 対象 | 結果 |
| --- | --- |
| Ubuntu 26.04 の VM（QEMU、systemd あり） | `ssh,rdp,server` の適用が 2 回連続で成功。package は事前に入れた |
| VM の SSH | 鍵で入れる。パスワードは拒否。鍵がないと sshd の設定前に停止 |
| VM の再起動後 | `xrdp`、`ssh`、`ufw` が動作。firewall の規則 5 件が残る |
| RDP（VM と、`privileged` なしの container） | TLS で XFCE にログイン。音は `xrdp-sink` と `xrdp-source`。古い方式は拒否 |
| RDP の root ログイン | container で拒否を確認 |
| 全 tool（`mise install --locked`、x64） | 197 件中 196 件が約 4 分で成功 |
| Slim image の `make init` | 成功。tool が 1 件失敗しても最後まで進んだ |
| npm の依存の lock | 版の変更なし。`nx`、`pm2`、`serverless` など 8 件の起動を確認 |
| 段階 1 の構成 | 最小の Debian 13 で 2 回連続で成功 |
| 段階 2 の構成 | 最小の Debian 13 と Ubuntu 26.04 で 2 回連続で成功 |
| 切替と巻き戻し | Debian 13 で、6 か所の中断から復元。再切替も成功 |
| 元の計画の切替と巻き戻しの script をそのまま実行 | Debian 13 の container で、package、Docker、全 tool を含む切替が約 6 分で完了。巻き戻し後の設定は切替前と一致 |
| 壊れた package | `install.sh` が失敗する |
| 配置のずれ | `mise dot status --missing` が失敗する |
| Homebrew の formula と cask | 42 件全ての名前が存在する |
| cloud-init、WinGet の ID | 公式の schema、manifest と照合した |

この repo での追加の確認 (2026-12-29):

| 対象 | 結果 |
| --- | --- |
| macOS の配置 (一時 HOME、今の source 221 件) | 成功。リンク 224、実ファイルは `npmrc` だけ、切れたリンク 0。2 回目も成功 |
| source から file を消したとき | `mise dot status --missing` が失敗し、適用すると切れたリンクが消える |
| `[bootstrap.settings.macos.*]` | 値を読み、`status` に出る。書き込みは試していない |
| `tasks/setup/rdp` | `ubuntu:26.04` と `debian:trixie-slim` の container で、2 回の適用と、設定名が消えたときの失敗を確認 |
| `install.sh` (上の版) | `debian:trixie-slim` で、初回、2 回目、古い mise の入れ直し、checkout の移動、壊れた package での失敗を確認。2 回目の後は `mise bootstrap plan --detailed-exitcode` が 0 |
| 切替の `clean`、`at`、`switch_to` | 使い捨ての repo で、jj と git の両方を確認 |

まだ確認していないこと:

- macOS の Homebrew、cask、OS 設定の書き込み、keychain
- Windows 11 での導入、arm64 での tool の導入
- 実際の `.age` 5 件の復号
- `setup:gui`、`setup:skills`、週次の更新、`daemon.json`
- Full image の build、LXD と multipass の起動、GitHub Actions での実行

## 残るリスク

| リスク | 対策 |
| --- | --- |
| mise の不具合で tool、package、dotfiles が同時に止まる | 版を固定し、CI が通った版だけに上げる |
| mise の変化が速い（12 月だけで 22 回 release） | `min_version` と CI の版を同じ PR で上げる |
| 復号 task を自分で保守する | `.age` は標準の age 形式。task が壊れても `age -d` で復号できる |
| 新しいマシンで 5 回パスフレーズを打つ | 負担になったら fnox に移す。1 回で済むが、5 件の登録し直しと新しい鍵が必要 |
| Dev Container は `privileged` のまま | Docker in Docker に必要。手元の開発用に限り、D2 の対象から外す |
| Full image の既定パスワードが `ubuntu` | `127.0.0.1` だけに公開する。外に出すときは `PASSWORD` を必ず指定する |
| Slim image が大きい（tool だけで約 13 GB） | 移行では中身を変えない。後で tool を CLI とその他に分ける |
