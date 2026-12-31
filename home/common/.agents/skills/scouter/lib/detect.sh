#!/usr/bin/env bash
# URL から取得ルートを決める。順序はドメイン → 拡張子 → Content-Type。bin/scouter から source する。

load_domains() {
  awk -v sec="[$1]" '
    $0 == sec { flag = 1; next }
    /^\[/     { flag = 0 }
    flag && NF && !/^#/ { print }
  ' "$2" | paste -sd'|' - | sed 's/\./\\./g'
}

detect_route() {
  local url="$1" conf="$2" video_re auth_re path_only ct
  video_re=$(load_domains video "$conf")
  auth_re=$(load_domains auth "$conf")

  if [[ -n "$video_re" && "$url" =~ ^https?://([^/]+\.)?($video_re)(/|\?|$) ]]; then
    echo yt-dlp
    return
  fi
  if [[ -n "$auth_re" && "$url" =~ ^https?://([^/]+\.)?($auth_re)(/|\?|$) ]]; then
    echo opencli
    return
  fi

  path_only="${url%%[?#]*}"
  if [[ "${path_only,,}" =~ \.(pdf|docx|pptx|xlsx)$ ]]; then
    echo markitdown
    return
  fi

  # arxiv.org/pdf/<id> のように拡張子の無い文書 URL を拾う
  ct=$(curl -sIL --max-time 10 -o /dev/null -w '%{content_type}' "$url" 2>/dev/null || true)
  if [[ "${ct,,}" =~ application/pdf|application/vnd\.openxmlformats|application/msword ]]; then
    echo markitdown
    return
  fi

  # llms.txt や生の Markdown は、本文抽出もブラウザも要らない
  if [[ "${ct,,}" =~ ^text/(plain|markdown) ]]; then
    echo raw
    return
  fi

  echo static
}
