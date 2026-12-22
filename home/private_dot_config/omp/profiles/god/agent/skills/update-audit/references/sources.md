# 出典

2026-12-04 に到達を確認した資料。スキルの規則と食い違ったら出典を読み直し、食い違いを報告する。コマンド表の各フラグは出典ではなく、その時点のツールの `--help` で確かめたもの。

| ID | 出典 | 何を裏付けるか |
| --- | --- | --- |
| SEMVER | Preston-Werner, *Semantic Versioning 2.0.0*. https://semver.org/ | MAJOR は互換性の無い変更。0.y.z は何が変わってもよい。プレリリースは不安定 |
| SCORECARD | OpenSSF Scorecard, checks. https://github.com/ossf/scorecard/blob/main/docs/checks.md | Dependency-Update-Tool: 古い依存は既知の欠陥にさらされる。Pinned-Dependencies: ビルドとリリースの依存はハッシュで固定し、lockfile をコミットし、固定したものは更新し続ける。Vulnerabilities: 更新 → 更新が無ければ依存の削除を検討 → 影響しないなら理由つきで無視 |
| OSV | OpenSSF, *OSV Schema*. https://ossf.github.io/osv-schema/ | 1 件の記録が別名（`aliases`）と取り下げ（`withdrawn`）を持つ。件数は ID の重複を除いて比べる |
| SSDF | NIST SP 800-218, *Secure Software Development Framework* v1.1, 2022. https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-218.pdf | PW.4.4: 第三者コンポーネントをライフサイクル全体で検証する（既知の脆弱性、保守が続いているか、サポート終了でないか）。RV.1.1: 脆弱性の情報源を監視する |
| RENOVATE | Renovate, "Upgrade best practices". https://docs.renovatebot.com/upgrade-best-practices/ | 状況別の順序。新規はすぐ自動更新を有効にする。少し遅れたリポジトリは patch / minor を先に、major は後で 1 つずつ。大きく遅れたリポジトリは、重大な脆弱性 → 他を塞いでいる依存 → minor / patch → major を 1 つずつ → 開発ツール。公開直後の版を待つ設定。アクションのダイジェストと開発用の依存は固定する |
| DEPENDABOT | GitHub Docs, "About Dependabot version updates". https://docs.github.com/en/code-security/dependabot/dependabot-version-updates/about-dependabot-version-updates | バージョン更新には既定で待ち期間がある（セキュリティ更新には無い） |
| GOVULNCHECK | Go team, "Tutorial: Find and fix vulnerable dependencies with govulncheck". https://go.dev/doc/tutorial/govulncheck | 脆弱な関数をコードから直接・間接に呼んでいるかを判定する（到達可能性） |
| KULA-2018 | Kula, German, Ouni, Ishio, Inoue, "Do developers update their library dependencies?", Empirical Software Engineering, 2018. https://link.springer.com/article/10.1007/s10664-017-9521-5 | 調べたプロジェクトの 81.5% が古い依存を残し、回答者の 69% は脆弱な依存に気づいていなかった |
| PASHCHENKO-2018 | Pashchenko, Plate, Ponta, Sabetta, Massacci, "Vulnerable Open Source Dependencies: Counting Those That Matter", ESEM 2018. https://arxiv.org/abs/1808.09753 | 脆弱な依存の約 20% は配備されない。81% は更新だけで直る |
| MIRHOSSEINI-2017 | Mirhosseini, Parnin, "Can automated pull requests encourage software developers to upgrade out-of-date dependencies?", ASE 2017. https://news.ncsu.edu/2017/10/auto-update-dependencies-2017/ | 自動の更新 PR で更新の頻度は 1.6 倍になる。マージされるのは約 3 分の 1 |

## 出典の無い規則（慣習）

- 更新前に基準線を取ること、意味の違う変更を別コミットにすること、ランタイムの major を上げたら起動して確かめること。
- 状況を依頼の言葉で分けること。遅れの大きさで順序を変える部分だけが RENOVATE に基づく。
- 未使用の依存を削る手順の詳細。
