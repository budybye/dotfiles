#!/usr/bin/env bash
# LXD の container で server の役割を適用し、SSH、firewall、Docker の公開範囲を確かめる。
# 使い方: tests/server.sh <LXD の container> <sudo を使える利用者>
set -euo pipefail
box="$1" user="$2"
fail() { echo "FAIL $*" >&2; exit 1; }
as_user() { lxc exec "$box" -- sudo -H -u "$user" env MISE_ENV="${ROLE:-server,docker}" MISE_GITHUB_TOKEN="${MISE_GITHUB_TOKEN:-}" bash -c "cd ~; $1"; }
as_root() { lxc exec "$box" -- bash -c "$1"; }
dropin=/etc/ssh/sshd_config.d/10-dotfiles.conf
home="$(as_root "getent passwd $user | cut -d: -f6")"
apply='cd ~/src && GITHUB_ACTIONS=true ./install.sh --skip final-hook'

tar -cf - --exclude=.jj . | lxc exec "$box" -- sudo -u "$user" sh -c "rm -rf $home/dotfiles $home/src; mkdir -p $home/src && tar -xf - -C $home/src"

echo "== 鍵が無ければ、sshd を変える前に止まる"
as_root "mv $home/.ssh/authorized_keys $home/keys.bak"
if as_user "$apply" >/tmp/server.log 2>&1; then fail "鍵が無いのに成功した"; fi
grep -q 'authorized_keys に鍵が無い' /tmp/server.log || { tail -30 /tmp/server.log; fail "別の理由で止まった"; }
if as_root "test -e $dropin"; then fail "止まったのに sshd の設定を書いた"; fi
as_root "mv $home/keys.bak $home/.ssh/authorized_keys"
echo "ok   鍵なし"

echo "== 適用を 2 回"
for n in 1 2; do as_user "$apply" >/tmp/server.log 2>&1 || { tail -40 /tmp/server.log; fail "$n 回目の適用"; }; done
echo "ok   適用"

check() {
  as_root 'sshd -T' >/tmp/sshd.txt
  for want in 'passwordauthentication no' 'kbdinteractiveauthentication no' 'permitrootlogin no'; do grep -qx "$want" /tmp/sshd.txt || fail "sshd: $want"; done
  as_root 'LC_ALL=C ufw status verbose' >/tmp/ufw.txt
  grep -q '^Status: active' /tmp/ufw.txt || fail "firewall が動いていない"
  grep -q 'deny (incoming)' /tmp/ufw.txt || fail "外からの接続を既定で断っていない"
  grep -qE '^22/tcp +ALLOW IN' /tmp/ufw.txt || { cat /tmp/ufw.txt; fail "22 が開いていない (回数の制限も付けない)"; }
  for port in 3389/tcp 8376/udp; do
    if grep -qE "^${port%/*}.*Anywhere" /tmp/ufw.txt; then fail "$port が全てに開いている"; fi
    [ "$(grep -cE "^$port +ALLOW IN" /tmp/ufw.txt)" -eq 5 ] || { cat /tmp/ufw.txt; fail "$port の規則が 5 件ない"; }
  done
  as_root 'systemctl is-active -q docker' || fail "docker が動いていない"
}
# tool は入れていないので、終了コードは見ない。as_user は .profile を読まないので、mise の場所を渡す
# shellcheck disable=SC2016 # 変数は container の中で展開する
doctor() { as_user 'cd ~/src && PATH="$HOME/.local/bin:$PATH" ./scripts/doctor.sh' >/tmp/doctor.txt 2>&1 || true; }
check
as_root 'command -v jq || { apt-get update && apt-get install -y jq; }' >/tmp/jq.log 2>&1 || { tail -20 /tmp/jq.log; fail "doctor に要る jq を入れられない"; }
doctor; grep -q '^ok   sshd と firewall' /tmp/doctor.txt || { cat /tmp/doctor.txt; fail "make doctor が、正しい状態をずれと言う"; }
echo "ok   sshd と firewall"

echo "== SSH は鍵だけ"
as_root "ssh-keygen -q -t ed25519 -N '' -f /root/k && cat /root/k.pub >> $home/.ssh/authorized_keys"
ssh_opts='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
as_root "ssh $ssh_opts -i /root/k -o BatchMode=yes $user@localhost true" || fail "鍵で入れない"
offered="$(as_root "ssh $ssh_opts -v -o LogLevel=DEBUG1 -o PubkeyAuthentication=no -o BatchMode=yes $user@localhost true 2>&1" || true)"
grep -q 'Authentications that can continue' <<<"$offered" || { echo "$offered"; fail "認証の方式を読めない"; }
if grep -qE 'can continue:.*(password|keyboard)' <<<"$offered"; then fail "パスワードを受け付ける"; fi
echo "ok   鍵だけ"

echo "== Docker の公開 port は、マシンの中だけ"
as_root 'docker run -d --name p1 -p 18080:80 nginx:alpine >/dev/null && docker network create n1 >/dev/null && docker run -d --name p2 --network n1 -p 18081:80 nginx:alpine >/dev/null; docker port p1; docker port p2; docker rm -f p1 p2 >/dev/null; docker network rm n1 >/dev/null' >/tmp/ports.txt
[ "$(grep -c '127\.0\.0\.1:' /tmp/ports.txt)" -eq 2 ] || { cat /tmp/ports.txt; fail "公開されていない"; }
if grep -qE '0\.0\.0\.0|\[::\]' /tmp/ports.txt; then cat /tmp/ports.txt; fail "外に公開されている"; fi
echo "ok   127.0.0.1 だけ"

echo "== 先に読まれる設定がパスワードを許すと、適用が失敗する"
as_root "echo 'PasswordAuthentication yes' > /etc/ssh/sshd_config.d/00-weak.conf"
if as_user "$apply" >/tmp/server.log 2>&1; then fail "弱い設定に気づかない"; fi
grep -q 'passwordauthentication no」が効いていない' /tmp/server.log || { tail -30 /tmp/server.log; fail "別の理由で止まった"; }
doctor; grep -q '^NG .*passwordauthentication no' /tmp/doctor.txt || { cat /tmp/doctor.txt; fail "make doctor が弱い設定に気づかない"; }
as_root 'rm /etc/ssh/sshd_config.d/00-weak.conf'
echo "ok   対照"

echo "== 再起動の後"
lxc restart "$box"; lxc exec "$box" -- cloud-init status --wait >/dev/null 2>&1 || true
as_root 'systemctl is-system-running --wait' >/dev/null 2>&1 || true
check; echo "ok   再起動しても同じ"
