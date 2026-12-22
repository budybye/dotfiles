#!/usr/bin/env bash
# 仕様側のパスに現れる要件 ID が、テスト側から参照されているかを調べる（ID は単語単位で照合）。
#   trace-check.sh [-p REGEX] SPEC_PATH... -- TEST_PATH...
# 未検証の要件（仕様にあるがテストに無い）または孤立参照（テストにあるが仕様に無い）があれば終了コード 1。
set -eu
command -v grep >/dev/null || { echo "grep not found" >&2; exit 2; }

pattern='REQ-[0-9]+'
if [ "${1:-}" = "-p" ]; then
  pattern=${2:?-p requires a regex}
  shift 2
fi

spec=()
while [ $# -gt 0 ] && [ "$1" != "--" ]; do spec+=("$1"); shift; done
[ $# -gt 0 ] && shift
tests=("$@")
if [ ${#spec[@]} -eq 0 ] || [ ${#tests[@]} -eq 0 ]; then
  echo "usage: $0 [-p REGEX] SPEC_PATH... -- TEST_PATH..." >&2
  exit 2
fi

ids() { grep -rhoEw "$pattern" "$@" | sort -u || true; }

defined=$(ids "${spec[@]}")
referenced=$(ids "${tests[@]}")
uncovered=$(comm -23 <(printf '%s\n' "$defined") <(printf '%s\n' "$referenced") | grep . || true)
orphan=$(comm -13 <(printf '%s\n' "$defined") <(printf '%s\n' "$referenced") | grep . || true)

count() { [ -n "$1" ] && printf '%s\n' "$1" | wc -l | tr -d ' ' || echo 0; }
echo "defined: $(count "$defined")  referenced: $(count "$referenced")"
[ -n "$defined" ] || { echo "仕様に ID が見つからない（-p の正規表現とパスを確認）" >&2; exit 1; }
[ -z "$uncovered" ] || { echo "未検証（テストに ID が無い）:"; printf '  %s\n' $uncovered; }
[ -z "$orphan" ] || { echo "孤立参照（仕様に ID が無い）:"; printf '  %s\n' $orphan; }
[ -z "$uncovered$orphan" ] && echo "ok: すべての要件 ID がテストから参照されている（合格の証拠ではない）"
[ -z "$uncovered$orphan" ]
