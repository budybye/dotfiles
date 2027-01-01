#!/usr/bin/env bash
# URL の SHA-256 をキーに取得結果を保存する。bin/scouter から source する。

SCOUTER_CACHE_DIR="${SCOUTER_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/scouter}"
SCOUTER_CACHE_TTL="${SCOUTER_CACHE_TTL:-600}"

cache_file() {
  printf '%s/%s.md' "$SCOUTER_CACHE_DIR" "$(printf '%s' "$1" | sha256sum | awk '{print $1}')"
}

cache_get() {
  local file mtime
  file=$(cache_file "$1")
  [[ -f "$file" ]] || return 1
  # GNU stat と BSD stat で書式が違う
  mtime=$(stat -c %Y "$file" 2>/dev/null || stat -f %m "$file")
  (( $(date +%s) - mtime < SCOUTER_CACHE_TTL )) || return 1
  echo "[scouter:cache] hit ($file)" >&2
  cat "$file"
}

cache_put() {
  mkdir -p "$SCOUTER_CACHE_DIR" && chmod 700 "$SCOUTER_CACHE_DIR"
  # 掃除に失敗しても、取得した本文は返す
  find "$SCOUTER_CACHE_DIR" -maxdepth 1 -name '*.md' -type f -mmin "+$((SCOUTER_CACHE_TTL / 60))" -delete 2>/dev/null || true
  cp "$2" "$(cache_file "$1")"
}
