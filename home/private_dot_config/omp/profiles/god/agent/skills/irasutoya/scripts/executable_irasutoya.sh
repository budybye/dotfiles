#!/usr/bin/env bash
# いらすとや検索・取得。Blogger の JSON フィードを使う（HTML は解析しない）。
#   irasutoya.sh search [-l LABEL]... [-n 25] [-s 1] [QUERY...]
#   irasutoya.sh get URL [DIR]
set -eu -o pipefail
command -v curl >/dev/null || { echo "curl not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq not found" >&2; exit 1; }

FEED=https://www.irasutoya.com/feeds/posts/default

search() {
  local n=25 start=1 labels=() OPTIND=1 opt q json out
  while getopts l:n:s: opt; do
    case $opt in
      l) labels+=("label:$OPTARG") ;;
      n) n=$OPTARG ;;
      s) start=$OPTARG ;;
      *) exit 2 ;;
    esac
  done
  shift $((OPTIND - 1))
  q="${labels[*]:-} $*"
  # ponytail: 1 回 100 件まで（フィードは大きい max-results を黙って切ることがある）。-s で順送りする
  [ "$n" -le 100 ] || { echo "-n は 100 以下" >&2; exit 2; }
  json=$(curl -fsSL -G "$FEED" --data-urlencode "q=$q" -d alt=json -d "max-results=$n" -d "start-index=$start")
  # 「0 件」と「仕様変更で読めない」を区別する
  jq -e '.feed | type == "object"' >/dev/null 2>&1 <<<"$json" || { echo "フィードの形式が想定と違う（空か、仕様変更の可能性）" >&2; exit 3; }
  out=$(jq -r '.feed.entry[]? | [
      .title["$t"],
      (.link[] | select(.rel == "alternate") | .href),
      ([.category[]?.term] | join(",")),
      ([.content["$t"] | scan("<a href=\"(https://[^\"]+(?:/s[0-9]+/[^\"/]+|=s[0-9]+))\"") | .[0] | sub("/s[0-9]+/(?<f>[^/]+)$"; "/s0/\(.f)") | sub("=s[0-9]+$"; "=s0")] | join(" ")),
      (.content["$t"] | gsub("<[^>]*>"; " ") | gsub("\\s+"; " ") | ltrimstr(" "))
    ] | @tsv' <<<"$json")
  [ -z "$out" ] || printf '%s\n' "$out"
  [ "$(printf '%s\n' "$out" | grep -c .)" -lt "$n" ] || echo "次ページ: -s $((start + n))" >&2
}

get() {
  local url=${1:?URL required} dir=${2:-.} name
  url=$(sed -E 's#/s[0-9]+/([^/]+)$#/s0/\1#; s#=s[0-9]+$#=s0#' <<<"$url")
  # 旧形式の URL（…/img/a/<id>=sNNN）にはファイル名が無い
  name=${url##*/}
  case $name in *.*) ;; *) name=${name%%=*}.png ;; esac
  mkdir -p "$dir"
  curl -fsSL -o "$dir/$name" "$url"
  echo "$dir/$name"
}

cmd=${1:-}
[ $# -gt 0 ] && shift
case $cmd in
  search) search "$@" ;;
  get) get "$@" ;;
  *) echo "usage: $0 search [-l LABEL]... [-n N<=100] [-s START] [QUERY...] | get URL [DIR]" >&2; exit 2 ;;
esac
