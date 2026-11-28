#!/usr/bin/env bash
# リポジトリの基本的なセキュリティ統制の有無を、ファイルの証拠から調べる（情報提供のみ。終了コードは常に 0）。
#   audit.sh [DIR]
# 「ある」ことは有効に機能している証明ではない。結果は出発点として使い、設定の中身を読んで確かめる。
set -eu
command -v grep >/dev/null || { echo "grep not found" >&2; exit 2; }

cd "${1:-.}"

ok() { printf '[ok] %s — %s\n' "$1" "$2"; }
ng() { printf '[NG] %s — %s\n' "$1" "$2"; }

first() { # 最初に見つかったファイルを返す（無ければ空）
  local f
  for f in "$@"; do [ -e "$f" ] && { printf '%s' "$f"; return 0; }; done
  return 0
}

workflows=$(find .github/workflows -type f \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null || true)
ci_files="$workflows"
for f in .gitlab-ci.yml .circleci/config.yml azure-pipelines.yml Jenkinsfile; do
  [ -e "$f" ] && ci_files="$ci_files
$f"
done
ci_files=$(printf '%s\n' "$ci_files" | grep . || true)

mentions() { # CI・pre-commit の設定のどこかに語があるか
  local files
  files=$(printf '%s\n' "$ci_files" .pre-commit-config.yaml | grep . || true)
  [ -n "$files" ] || return 1
  # shellcheck disable=SC2086
  printf '%s\n' $files | xargs grep -ilE "$1" 2>/dev/null | head -1 | grep .
}

echo "== 依存・サプライチェーン"
lock=$(first bun.lock bun.lockb package-lock.json pnpm-lock.yaml yarn.lock Cargo.lock uv.lock poetry.lock Pipfile.lock go.sum Gemfile.lock composer.lock mise.lock)
if [ -n "$lock" ]; then ok "ロックファイル" "$lock"; else ng "ロックファイル" "見つからない"; fi
upd=$(first .github/dependabot.yml .github/dependabot.yaml renovate.json renovate.json5 .renovaterc .github/renovate.json)
if [ -n "$upd" ]; then ok "依存の自動更新" "$upd"; else ng "依存の自動更新" "Dependabot / Renovate の設定が無い"; fi
vuln=$(mentions 'osv-scanner|trivy|grype|npm audit|pnpm audit|bun audit|yarn npm audit|cargo audit|pip-audit|govulncheck|snyk') || vuln=""
if [ -n "$vuln" ]; then ok "依存の脆弱性スキャン" "$vuln"; else ng "依存の脆弱性スキャン" "CI に該当コマンドが見当たらない"; fi

echo "== CI の安全性"
if [ -z "$ci_files" ]; then
  ng "CI" "ワークフローが見つからない"
else
  ok "CI" "$(printf '%s\n' "$ci_files" | wc -l | tr -d ' ') 個の定義"
  no_perm=""
  for f in $workflows; do
    # トップレベルの permissions、または全ジョブにジョブ単位の permissions があれば可
    awk '/^permissions:/{top=1} /^jobs:/{j=1;next} j&&/^  [A-Za-z0-9_-]+:[[:space:]]*$/{jobs++} j&&/^    permissions:/{jp++} END{exit !(top||(jobs>0&&jp>=jobs))}' "$f" || no_perm="$no_perm $f"
  done
  if [ -z "$no_perm" ]; then ok "permissions（最小権限）" "すべてのワークフローで指定（トップレベルまたは全ジョブ）"; else ng "permissions（最小権限）" "未指定のジョブあり:$no_perm"; fi
  if [ -n "$workflows" ]; then
    unpinned=$(printf '%s\n' "$workflows" | xargs grep -hE '^\s*-?\s*uses:\s*[^./ ][^@ ]*@' 2>/dev/null |
      grep -vE '@[0-9a-f]{40}(\s|$)' | grep -vE 'uses:\s*docker://' | wc -l | tr -d ' ')
    if [ "$unpinned" = 0 ]; then ok "アクションの SHA 固定" "すべて固定"; else ng "アクションの SHA 固定" "固定されていない参照が $unpinned 件"; fi
    prt=$(printf '%s\n' "$workflows" | xargs grep -lE 'pull_request_target|workflow_run' 2>/dev/null | tr '\n' ' ' || true)
    if [ -z "$prt" ]; then ok "pull_request_target / workflow_run" "使用なし"; else ng "pull_request_target / workflow_run" "要確認（信頼できないコードの実行）: $prt"; fi
    inj=$(printf '%s\n' "$workflows" | xargs grep -nE 'run:.*\$\{\{\s*github\.(event|head_ref)' 2>/dev/null | head -3 || true)
    if [ -z "$inj" ]; then ok "run への信頼できない入力の埋め込み" "検出なし"; else ng "run への信頼できない入力の埋め込み" "$(printf '%s' "$inj" | tr '\n' ' ')"; fi
  fi
fi

echo "== 検出・分析"
sec=$(first .gitleaks.toml .gitleaksignore .trufflehog.yml) || sec=""
[ -n "$sec" ] || sec=$(mentions 'gitleaks|trufflehog|detect-secrets') || sec=""
if [ -n "$sec" ]; then ok "シークレット検知" "$sec"; else ng "シークレット検知" "設定・CI・pre-commit に見当たらない"; fi
sast=$(mentions 'codeql|semgrep|sonar|bandit|gosec|brakeman') || sast=""
[ -n "$sast" ] || sast=$(first .semgrep.yml .semgrep .github/codeql) || sast=""
if [ -n "$sast" ]; then ok "SAST" "$sast"; else ng "SAST" "見当たらない"; fi
iac=$(mentions 'checkov|tfsec|trivy|kics|conftest|opa ') || iac=""
if [ -n "$iac" ]; then ok "IaC・設定・イメージのスキャン" "$iac"; else ng "IaC・設定・イメージのスキャン" "見当たらない（IaC・コンテナが無ければ対象外）"; fi
sbom=$(mentions 'syft|cyclonedx|spdx|cosign|slsa|attest') || sbom=""
if [ -n "$sbom" ]; then ok "SBOM・署名・出所" "$sbom"; else ng "SBOM・署名・出所" "見当たらない"; fi

echo "== 秘密情報とプロセス"
if git rev-parse --git-dir >/dev/null 2>&1; then
  tracked=$(git ls-files | grep -E '(^|/)\.env(\.[^/]*)?$' | grep -vE '\.(example|sample|template)$' || true)
  if [ -z "$tracked" ]; then ok ".env のコミット" "追跡されていない"; else ng ".env のコミット" "追跡中: $(printf '%s' "$tracked" | tr '\n' ' ')"; fi
fi
pol=$(first SECURITY.md .github/SECURITY.md docs/SECURITY.md)
if [ -n "$pol" ]; then ok "脆弱性の報告窓口" "$pol"; else ng "脆弱性の報告窓口" "SECURITY.md が無い"; fi
own=$(first CODEOWNERS .github/CODEOWNERS docs/CODEOWNERS)
if [ -n "$own" ]; then ok "CODEOWNERS" "$own"; else ng "CODEOWNERS" "無い（重要なパスのレビュー担当が不明）"; fi

echo "== コンテナ"
docker=$(find . -path ./node_modules -prune -o -type f \( -name 'Dockerfile' -o -name 'Dockerfile.*' -o -name 'Containerfile' \) -print 2>/dev/null | head -20 || true)
if [ -z "$docker" ]; then
  ok "Dockerfile" "なし（対象外）"
else
  for f in $docker; do
    last=$(grep -E '^USER[[:space:]]' "$f" | tail -1 | awk '{print $2}' || true)
    case "$last" in
      ""|root|0) ng "$f: 非 root" "最終 USER=${last:-指定なし}（意図的なら理由を確認）" ;;
      *) ok "$f: 非 root" "最終 USER=$last" ;;
    esac
    if grep -qE '^FROM[[:space:]]+[^[:space:]]*\$' "$f"; then
      ok "$f: ベースイメージ" "ARG 参照（既定値のタグを確認。ダイジェスト固定が望ましい）"
    elif grep -qE '^FROM[[:space:]]+[^[:space:]]+:latest|^FROM[[:space:]]+[^:[:space:]]+([[:space:]]|$)' "$f"; then
      ng "$f: ベースイメージの固定" ":latest またはタグなし"
    else
      ok "$f: ベースイメージの固定" "タグ指定あり（ダイジェスト固定が望ましい）"
    fi
  done
fi
