#!/usr/bin/env bash
# Full image を起動し、別の container から RDP でログインして、画面、音、拒否すべき接続を確かめる。
# 使い方: tests/desktop.sh <image>
set -euo pipefail
image="$1"
net="dotfiles-desktop-$$" host="$net-host" client="$net-client" weak="$net-weak"
cleanup() { docker rm -f "$host" "$client" "$weak" >/dev/null 2>&1 || true; docker network rm "$net" >/dev/null 2>&1 || true; }
trap cleanup EXIT
fail() {
  echo "FAIL $*" >&2
  docker logs "$host" 2>&1 | tail -20 >&2 || true
  docker exec -u root "$host" sh -c 'tail -20 /var/log/xrdp-sesman.log /home/ubuntu/.xsession-errors 2>/dev/null' >&2 || true
  docker exec "$client" sh -c 'tail -15 /tmp/rdp.log' >&2 || true
  exit 1
}
# 条件が成り立つまで待つ: wait_for <秒> <説明> <command...>
wait_for() {
  local n="$1" what="$2"; shift 2
  for _ in $(seq "$n"); do if "$@" >/dev/null 2>&1; then echo "ok   $what"; return; fi; sleep 1; done
  fail "$what"
}
in_host() { docker exec -u ubuntu -e XDG_RUNTIME_DIR=/run/user/1000 "$host" "$@"; }

docker network create "$net" >/dev/null
docker run -d --name "$host" --network "$net" --shm-size 512m "$image" >/dev/null
docker run -d --name "$client" --network "$net" ubuntu:26.04 sleep infinity >/dev/null
docker exec "$client" sh -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends freerdp3-x11 xvfb xauth openssl' >/dev/null 2>&1
wait_for 60 "xrdp が待っている" docker exec "$client" bash -c "</dev/tcp/$host/3389"

rdp() { # rdp <host> <利用者> <password> <追加の引数...>
  local to="$1" user="$2" password="$3"; shift 3
  docker exec "$client" sh -c "timeout 25 xvfb-run -a xfreerdp3 /v:$to /u:$user /p:$password /cert:ignore $* >/tmp/rdp.log 2>&1" || true
}

echo "== 拒否する接続"
rdp "$host" ubuntu ubuntu /sec:rdp
if in_host pgrep -x xfce4-session >/dev/null; then fail "TLS でない接続で入れた"; fi
echo "ok   TLS でない接続は断る"
docker exec -u root "$host" sh -c 'echo root:rootpw | chpasswd'
rdp "$host" root rootpw /sec:tls
if in_host pgrep -x xfce4-session >/dev/null; then fail "root で入れた"; fi
echo "ok   root は断る"

echo "== ログイン"
docker exec -d "$client" sh -c "xvfb-run -a xfreerdp3 /v:$host /u:ubuntu /p:ubuntu /cert:ignore /sec:tls /sound:sys:fake >/tmp/rdp.log 2>&1"
wait_for 60 "XFCE が動く" in_host pgrep -x xfce4-session
wait_for 60 "日本語入力 (fcitx5) が動く" in_host pgrep -x fcitx5
wait_for 60 "音の出口 (xrdp-sink)" in_host sh -c 'pactl list short sinks | grep -q xrdp-sink'
wait_for 30 "音の入口 (xrdp-source)" in_host sh -c 'pactl list short sources | grep -q xrdp-source'
pid="$(in_host pgrep -o -x xfce4-session)"
grep -qx 'GTK_IM_MODULE=fcitx' <<<"$(in_host sh -c "tr '\\0' '\\n' </proc/$pid/environ")" || fail "session に日本語入力の変数が無い"
echo "ok   session に日本語入力の変数がある"

echo "== アプリ"
display="$(in_host sh -c "tr '\\0' '\\n' </proc/$pid/environ" | sed -n 's/^DISPLAY=//p')"
for app in brave-browser obsidian ferdium github-desktop dev.zed.Zed zen; do
  in_host env DISPLAY="$display" bash -lc "gtk-launch $app >/tmp/$app.log 2>&1 &"
  case "$app" in brave-browser) p=brave ;; dev.zed.Zed) p=zed ;; *) p="$app" ;; esac
  sleep 12
  in_host pgrep -f "/$p" >/dev/null || { in_host tail -5 "/tmp/$app.log" >&2 || true; fail "$app が起動しない"; }
  echo "ok   $app が起動する"
  in_host pkill -f "/$p" || true
done

echo "== ログアウト"
in_host env DISPLAY="$display" bash -c "export \$(tr '\\0' '\\n' </proc/$pid/environ | grep ^DBUS_SESSION_BUS_ADDRESS=); xfce4-session-logout --logout --fast"
wait_for 60 "XFCE が終わる" in_host sh -c '! pgrep -x xfce4-session'
wait_for 30 "音の daemon が残らない" in_host sh -c '! pgrep -x "pipewire|wireplumber|pipewire-pulse"'

echo "== TLS の鍵が image のものと違う"
fp() { openssl x509 -noout -fingerprint -sha256; }
[ "$(docker run --rm --entrypoint cat "$image" /etc/ssl/certs/ssl-cert-snakeoil.pem | fp)" != "$(docker exec "$host" cat /etc/ssl/certs/ssl-cert-snakeoil.pem | fp)" ] || fail "image に焼いた TLS の鍵のまま"
echo "ok   container ごとに作り直している"

echo "== 対照: 弱い設定なら、上で断った接続が通る"
docker run -d --name "$weak" --network "$net" --entrypoint bash "$image" -c '
  sed -i "s/^security_layer=.*/security_layer=negotiate/" /etc/xrdp/xrdp.ini
  sed -i "s/^AllowRootLogin=.*/AllowRootLogin=true/" /etc/xrdp/sesman.ini
  echo root:rootpw | chpasswd
  exec entrypoint ubuntu ubuntu yes' >/dev/null
wait_for 60 "弱い設定の xrdp が待っている" docker exec "$client" bash -c "</dev/tcp/$weak/3389"
sessions() { docker exec "$weak" sh -c 'grep -c "Session in progress" /var/log/xrdp-sesman.log || true'; }
before="$(sessions)"; rdp "$weak" ubuntu ubuntu /sec:rdp; after="$(sessions)"
[ "$after" -gt "$before" ] || { docker exec "$weak" tail -20 /var/log/xrdp-sesman.log; fail "対照が通らない。上の「TLS でない接続は断る」は確かめられていない"; }
echo "ok   TLS でない接続"
before="$after"; rdp "$weak" root rootpw /sec:tls; after="$(sessions)"
[ "$after" -gt "$before" ] || { docker exec "$weak" tail -20 /var/log/xrdp-sesman.log; fail "対照が通らない。上の「root は断る」は確かめられていない"; }
echo "ok   root"
