#!/usr/bin/env bash
set -eu

# ユーザーを作成して xrdp サービスを開始する
# 引数
# $1: ユーザー名
# $2: パスワード
# $3: sudo グループに追加するか yes or other

# root ユーザーで実行された場合は sudo をつけない
pwd
sudo="sudo"
if [ "$(whoami)" = "root" ]; then
  echo "running root user"
  sudo=""
fi
if [ "$#" -ge 2 ] && [ "$2" = "__PASSWORD_REQUIRED__" ]; then
  : "${PASSWORD:?PASSWORD is required when the password argument is __PASSWORD_REQUIRED__}"
  set -- "$1" "$PASSWORD" "${@:3}"
fi

# xrdp サービスを開始
start_xrdp_services() {
  # Preventing xrdp startup failure
  $sudo rm -rf /var/run/xrdp-sesman.pid
  $sudo rm -rf /var/run/xrdp.pid
  $sudo rm -rf /var/run/xrdp/xrdp-sesman.pid
  $sudo rm -rf /var/run/xrdp/xrdp.pid
  # Use exec ... to forward SIGNAL to child processes
  $sudo xrdp-sesman && exec $sudo xrdp -n
}

# error が発生した場合に xrdp サービスを停止
stop_xrdp_services() {
  # 引数があればそれを、なければ直前の終了ステータスで終了する
  local rc="${1:-$?}"
  # 片方の停止に失敗しても、もう片方の停止と exit まで進める
  $sudo xrdp --kill || true
  $sudo xrdp-sesman --kill || true
  exit "$rc"
}

# logind が無いので、session の一時 directory をここで作る。
# .xsession は dotfiles のもの。後から作った利用者には、同じものを写す
prepare_session() {
  local user_name="$1" user_home source
  user_home="$(getent passwd "$user_name" | cut -d: -f6)"
  $sudo install -d -m 700 -o "$user_name" -g "$user_name" "/run/user/$(id -u "$user_name")"
  source="$(getent passwd ubuntu | cut -d: -f6)/dotfiles/home/rdp/.xsession"
  if ! $sudo test -e "${user_home}/.xsession" && $sudo test -f "$source"; then
    $sudo install -m 644 -o "$user_name" -g "$user_name" "$source" "${user_home}/.xsession"
  fi
}

# image に焼いた TLS の鍵は、image を取得した誰もが持っている。container ごとに 1 回だけ作り直す
renew_tls_key() {
  local stamp=/var/lib/dotfiles/tls-key-renewed
  if $sudo test -e "$stamp"; then return; fi
  $sudo make-ssl-cert generate-default-snakeoil --force-overwrite
  $sudo install -D -m 644 /dev/null "$stamp"
}

# エントリーポイントスクリプトが実行されたことを通知
echo Entryponit script is Running...
echo

# 引数の数を3で割った商をusersに格納
users=$(($#/3))
# 引数の数を3で割った余りをmodに格納
mod=$(($# % 3))
# echo "users is $users"
# echo "mod is $mod"

# 引数が0の場合は終了
if [[ $# -eq 0 ]]; then
  echo "No input parameters. exiting..."
  echo "there should be 3 input parameters per user"
  exit 1
fi

# 引数が3の倍数でない場合は終了
if [[ $mod -ne 0 ]]; then
  echo "incorrect input. exiting..."
  echo "there should be 3 input parameters per user"
  exit 1
fi
echo "You entered ${users} user(s)"

# 引数をループしてユーザーを作成
while [ $# -ne 0 ]; do

  # 既存の Ubuntu イメージでも安全に再実行できるようにする
  if ! $sudo getent group "$1" >/dev/null 2>&1; then
    $sudo groupadd "$1"
  fi
    
  if ! $sudo id "$1" >/dev/null 2>&1; then
    if [ "$(command -v zsh)" ]; then
      $sudo useradd -m -s "$(command -v zsh)" -g "$1" "$1"
    else
      $sudo useradd -m -s /bin/bash -g "$1" "$1"
    fi
  fi

  # パスワードを設定
  # getent passwd | grep $1
  printf '%s:%s\n' "$1" "$2" | $sudo chpasswd

  # スーパーユーザーかどうか
  # echo "sudo is $3"
  if [[ $3 == "yes" ]]; then
    $sudo usermod -aG sudo "$1"
  fi
    
  prepare_session "$1"

  # echo "user '$1' is added"

  # Shift all the parameters down by three
  shift 3
done

renew_tls_key
echo -e "starting xrdp services...\n"
echo "RDP_PORT is ${RDP_PORT:-3389}"

# SIGKILL/SIGSTOP は trap 不可
trap "stop_xrdp_services 0" SIGTERM SIGHUP SIGINT
trap "stop_xrdp_services" EXIT
start_xrdp_services
