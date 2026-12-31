#!/bin/sh
# xrdp のログインで動く。/etc/X11/Xsession が、日本語入力の変数を入れてから呼ぶ。
# container には logind が無いので、PipeWire の socket を置く場所を自分で決める
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export LANG=ja_JP.UTF-8
# sesman から、もう無い bus の address が渡ることがある
unset DBUS_SESSION_BUS_ADDRESS

# exec startxfce4 にすると、ログアウトの後も音の daemon が残る。shell を残し、自分で起動した分だけを止める。
# systemd の user session がある VM では、既に動いている PipeWire を使い、止めない
# shellcheck disable=SC2016 # 中の sh が展開する
exec dbus-launch --exit-with-session sh -c '
pids=
if command -v pipewire >/dev/null && ! pw-cli info 0 >/dev/null 2>&1; then
  pipewire & pids=$!
  i=0
  while [ "$i" -lt 100 ] && ! pw-cli info 0 >/dev/null 2>&1; do sleep 0.1; i=$((i + 1)); done
  wireplumber & pids="$pids $!"
  pipewire-pulse & pids="$pids $!"
fi
startxfce4
status=$?
# shellcheck disable=SC2086
[ -z "$pids" ] || kill $pids 2>/dev/null
exit $status'
