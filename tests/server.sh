#!/usr/bin/env bash
# LXD の container か Multipass の VM で server の役割を適用し、SSH、firewall、Docker の公開範囲を確かめる。
# 使い方: [VM=multipass] tests/server.sh <container か VM> <sudo を使える利用者>
set -euo pipefail
box="$1" user="$2"
fail() { echo "FAIL $*" >&2; exit 1; }
if [ "${VM:-lxd}" = multipass ]; then
  # Multipass は SSH で入る。mise は SSH_CONNECTION が無いと、締め出しを避けるために firewall を変えない
  in_box() {
    local rc
    for _ in 1 2 3 4 5 6; do
      rc=0
      multipass exec "$box" -- sudo --preserve-env=SSH_CONNECTION "$@" 2>/tmp/multipass.err || rc=$?
      cat /tmp/multipass.err >&2
      # Mac が混んでいると、命令を始める前に接続が時間切れになる。その時だけやり直す
      grep -q 'channel creation failed' /tmp/multipass.err || return "$rc"
      sleep 10
    done
    return "$rc"
  }
  push() { multipass transfer "$1" "$box:$1"; } # 標準入力で送ると、途中で切れることがある
  restart() { multipass restart "$box"; }
else
  in_box() { lxc exec "$box" -- "$@"; }
  push() { lxc file push "$1" "$box$1"; }
  restart() { lxc restart "$box"; }
fi
as_user() { in_box sudo --preserve-env=SSH_CONNECTION -H -u "$user" env MISE_ENV="${ROLE:-server,docker}" MISE_GITHUB_TOKEN="${MISE_GITHUB_TOKEN:-}" bash -c "cd ~; $1"; }
as_root() { in_box bash -c "$1"; }
dropin=/etc/ssh/sshd_config.d/10-dotfiles.conf
home="$(as_root "getent passwd $user | cut -d: -f6")"
apply='cd ~/src && GITHUB_ACTIONS=true ./install.sh --skip final-hook'

# Mac の tar が足す ._* を混ぜない。mise が、配る file と見なして衝突する
COPYFILE_DISABLE=1 tar --no-xattrs -cf /tmp/src.tar --exclude=.git --exclude=.jj --exclude='*.local.toml' .
push /tmp/src.tar
as_root "chmod 644 /tmp/src.tar && sudo -u $user sh -c 'rm -rf $home/dotfiles $home/src; mkdir -p $home/src && tar -xf /tmp/src.tar -C $home/src'"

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

# ufw は LC_ALL より LANGUAGE を優先し、日本語で答える
ufw_status() { as_root 'LC_ALL=C LANGUAGE=C ufw status verbose' >/tmp/ufw.txt; }
check() {
  as_root 'sshd -T' >/tmp/sshd.txt
  for want in 'passwordauthentication no' 'kbdinteractiveauthentication no' 'permitrootlogin no'; do grep -qx "$want" /tmp/sshd.txt || fail "sshd: $want"; done
  ufw_status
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
restart
# multipass exec は、出力を直接 /dev/null に向けると止まらなくなる
as_root 'cloud-init status --wait; systemctl is-system-running --wait' 2>&1 | cat >/dev/null || true
check; echo "ok   再起動しても同じ"

echo "== 役割を外す"
as_user 'PATH="$HOME/.local/bin:$PATH" LC_ALL=C.UTF-8 mise bootstrap unapply server docker --yes' >/tmp/server.log 2>&1 || { tail -30 /tmp/server.log; fail "役割を外せない"; }
if as_root "test -e $dropin"; then fail "sshd の設定が残った"; fi
ufw_status
grep -q '^Status: active' /tmp/ufw.txt || fail "役割を外すと firewall が止まる (docs/architecture.md と違う)"
echo "ok   役割を外す"
