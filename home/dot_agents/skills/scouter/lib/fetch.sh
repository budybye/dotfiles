#!/usr/bin/env bash
# ルートごとに取得し、作業ディレクトリ ($3) の out.md に Markdown を書く。bin/scouter から source する。
# `|| return` が多いのは、`f || rc=$?` の形で呼ばれた関数の中では set -e が効かないため。

require() {
  command -v "$1" >/dev/null 2>&1 && return
  echo "[scouter:error] $1 is not installed" >&2
  return 1
}

fetch_ytdlp() {
  local url="$1" dir="$2" sub
  require yt-dlp || return
  # --print は既定でシミュレーションになり字幕を書き出さないので --no-simulate を付ける
  yt-dlp --skip-download --no-simulate --no-warnings --no-playlist --playlist-items 1 \
    --write-subs --write-auto-subs --sub-langs 'ja,en' --sub-format vtt \
    -o "${dir}/video.%(ext)s" \
    --print '# %(title)s' --print '%(webpage_url)s' --print '%(description)s' \
    "$url" > "${dir}/out.md" || return

  sub=$(find "$dir" -name 'video.ja*.vtt' | head -n1)
  [[ -n "$sub" ]] || sub=$(find "$dir" -name 'video.en*.vtt' | head -n1)
  if [[ -z "$sub" ]]; then
    printf '\n## Transcript\n\n(字幕なし)\n' >> "${dir}/out.md"
    return
  fi
  printf '\n## Transcript\n\n' >> "${dir}/out.md"
  # 自動字幕は直前の行を次のキューで繰り返すので、既出の行を落とす
  awk '/^(WEBVTT|Kind:|Language:)/ || /-->/ || NF == 0 { next }
       { gsub(/<[^>]*>/, "") }
       !seen[$0]++' "$sub" >> "${dir}/out.md"
}

opencli_extract() {
  local session="$1" url="$2" out="$3" start=0 json
  opencli browser --session "$session" --window background open "$url" >/dev/null || return
  # SPA は load 後に本文を描画する
  opencli browser --session "$session" wait time 2 >/dev/null || return
  while [[ -n "$start" ]]; do
    json=$(opencli browser --session "$session" extract --start "$start") || return
    jq -r '.data.content // empty' <<< "$json" >> "$out" || return
    start=$(jq -r '.data.next_start_char // empty' <<< "$json") || return
  done
}

# 手元の Chrome（ログイン済み）を Browser Bridge 拡張経由で使う
fetch_opencli() {
  local session="scouter-$$" rc=0
  require opencli || return
  require jq || return
  opencli_extract "$session" "$1" "${2}/out.md" || rc=$?
  opencli browser --session "$session" close >/dev/null 2>&1 || true
  return "$rc"
}

fetch_raw() {
  curl -fsSL --max-time 30 "$1" > "${2}/out.md"
}

browser_read() {
  agent-browser --session "$1" open "$2" >/dev/null || return
  agent-browser --session "$1" wait --load networkidle >/dev/null || return
  agent-browser --session "$1" read > "$3"
}

fetch_browser() {
  local session="scouter-$$" rc=0
  require agent-browser || return
  # 指す先が無いと agent-browser は全コマンドを失敗させる
  [[ -z "${AGENT_BROWSER_CONFIG:-}" || -f "$AGENT_BROWSER_CONFIG" ]] || unset AGENT_BROWSER_CONFIG
  browser_read "$session" "$1" "${2}/out.md" || rc=$?
  agent-browser --session "$session" close >/dev/null 2>&1 || true
  return "$rc"
}

fetch_markitdown() {
  require markitdown || return
  markitdown "$1" > "${2}/out.md"
}

# JS 無効だと空殻やボット確認ページが返るサイトがある
looks_complete() {
  (( $(wc -m < "$1") >= 200 )) &&
    ! grep -qiE 'enable javascript|please turn javascript on|cloudflare.*checking|just a moment' "$1"
}

fetch_static() {
  if require defuddle && defuddle parse "$1" --markdown > "${2}/out.md" 2>/dev/null &&
    looks_complete "${2}/out.md"; then
    return
  fi
  echo "[scouter:fallback] agent-browser" >&2
  fetch_browser "$1" "$2"
}

run_fetch() {
  local route="$1" url="$2" dir="$3"
  echo "[scouter:route] $route" >&2
  case "$route" in
    yt-dlp) fetch_ytdlp "$url" "$dir" ;;
    opencli) fetch_opencli "$url" "$dir" ;;
    markitdown) fetch_markitdown "$url" "$dir" ;;
    raw) fetch_raw "$url" "$dir" ;;
    browser) fetch_browser "$url" "$dir" ;;
    static) fetch_static "$url" "$dir" ;;
    *)
      echo "[scouter:error] unknown route: $route" >&2
      return 2
      ;;
  esac
}
