# 出典

2026-12-04 に到達を確認した一次資料。スキルの規則と食い違ったら出典を読み直し、食い違いを報告する。「慣習」と書いた規則には出典が無い。

## CMU SEI / CERT

| ID | 出典 | 何を裏付けるか |
| --- | --- | --- |
| SEI-PIM | SEI, *DevSecOps Platform Independent Model (PIM)*, 2022. https://www.sei.cmu.edu/library/devsecops-platform-independent-model-pim/ | 規制の厳しい環境向けの参照モデル。10 の能力と 200 以上の要求 |
| SEI-CMM | Chick, Frye, Reffett, "The DevSecOps Capability Maturity Model", SEI Blog, 2025. https://insights.sei.cmu.edu/blog/the-devsecops-capability-maturity-model | 成熟度の 4 段階（ML1〜ML4）。効果が分かる前に自動化を急がない |
| SEI-ASSESS | Reffett, Chick, "A Practitioner-Focused DevSecOps Assessment Approach", SEI Blog, 2025. https://sei.cmu.edu/blog/a-practitioner-focused-devsecops-assessment-approach/ | 評価は定量（DORA の指標）と定性（PIM）の 2 軸。実際の作業に入って観察する |
| SEI-TR002 | Morales, Turner ほか, *Guide to Implementing DevSecOps for a System of Systems in Highly Regulated Environments*, CMU/SEI-2020-TR-002. https://www.sei.cmu.edu/library/guide-to-implementing-devsecops-for-a-system-of-systems-in-highly-regulated-environments/ | 導入の 3 段階: 準備（状況の把握、最初の範囲）→ 構築（要求、導入、パイプラインのテスト、試行、再評価）→ 管理（計測、定期の再評価） |
| SEI-PIPE | Chick, Yankel, "Modeling DevSecOps to Protect the Pipeline", SEI Blog, 2022. https://insights.sei.cmu.edu/blog/modeling-devsecops-to-protect-the-pipeline | 製品だけでなくパイプライン自体も脅威分析の対象 |
| SSVC | CERT/CC, *Stakeholder-Specific Vulnerability Categorization*, Deployer Decision Model. https://certcc.github.io/SSVC/howto/deployer_tree/ | 4 つの入力（Exploitation、System Exposure、Automatable、Human Impact）と 4 つの結論 |

## Google / OpenSSF

| ID | 出典 | 何を裏付けるか |
| --- | --- | --- |
| DORA-METRICS | DORA, "DORA's software delivery performance metrics". https://dora.dev/guides/dora-metrics/ | 5 指標（スループット 3、不安定さ 2） |
| DORA-SEC | DORA, "Capabilities: Pervasive security". https://dora.dev/capabilities/pervasive-security/ | セキュリティを設計から関与させる。測る項目は早期レビューの割合とレビュー時間 |
| DORA-2022 | DORA, *Accelerate State of DevOps Report 2022*. https://dora.dev/research/2022/ | サプライチェーンの対策が配信性能を上げるのは CI が確立している場合だけ。セキュリティの実践を最もよく予測するのは文化 |
| SLSA | OpenSSF, *SLSA specification v1.2*. https://slsa.dev/spec/v1.2/ | Build L0〜L3、Source L1〜L4。出所証明は検査されて初めて効く |
| BSRS | Adkins ほか, *Building Secure and Reliable Systems*, Google / O'Reilly, 2020（14・18 章）. https://google.github.io/building-secure-and-reliable-systems/raw/toc.html | 配備は「何を」配るかで検証し、ビルドごとに出所証明を残す。復旧時の認証情報のローテーションは調査と調整する |
| SRE-PM | Google, *Site Reliability Engineering*, ch. 15 "Postmortem Culture". https://sre.google/sre-book/postmortem-culture/ | 非難しない事後レビューで寄与要因と対策項目を決める |
| SCORECARD | OpenSSF Scorecard, checks. https://github.com/ossf/scorecard/blob/main/docs/checks.md | チェックごとのリスク度（Dangerous-Workflow は Critical、Token-Permissions・Branch-Protection・Code-Review・Vulnerabilities は High、Pinned-Dependencies・SAST・SBOM は Medium）。脆弱性は 更新 → 削除の検討 → 理由つきの無視 |

## 標準と公的方針

| ID | 出典 | 何を裏付けるか |
| --- | --- | --- |
| SSDF | NIST SP 800-218, *Secure Software Development Framework* v1.1, 2022. https://csrc.nist.gov/pubs/sp/800/218/final | PW.1.1 脅威モデリング、RV.2.2 対応の計画（修正か受容・移転か）、RV.3.3 同種の脆弱性の探索、RV.3.4 工程の見直し |
| SP800-204D | NIST SP 800-204D, 2024. https://csrc.nist.gov/pubs/sp/800/204/d/final | CI/CD のサプライチェーン統制。悪意ある PR による秘密情報の窃取 |
| OWASP-CICD | OWASP, *Top 10 CI/CD Security Risks*. https://owasp.org/www-project-top-10-ci-cd-security-risks/ | Poisoned Pipeline Execution、認証情報の衛生、成果物の完全性 |
| DSOMM | OWASP, *DevSecOps Maturity Model*. https://owasp.org/www-project-devsecops-maturity-model/ | 活動ごとの Level 1〜5。統制を足す順序の根拠 |
| SAMM | OWASP, *SAMM v2*. https://owaspsamm.org/model/ | 15 の実践と成熟度 1〜3。全部を最高段階にする必要はない |
| BOD-26-04 | CISA, *BOD 26-04: Prioritizing Security Updates Based on Risk*, 2026-06-10. https://www.cisa.gov/news-events/directives/bod-26-04-prioritizing-security-updates-based-risk | 期限を 4 条件で決める表。BOD 19-02 と 22-01 を廃止 |
| KEV | CISA, *Known Exploited Vulnerabilities Catalog*. https://www.cisa.gov/known-exploited-vulnerabilities-catalog | 悪用の実績 |
| EPSS | FIRST, *Exploit Prediction Scoring System*. https://www.first.org/epss/ | 今後 30 日に悪用される確率の推定 |
| PCI | PCI SSC, *PCI DSS v4.0.1*, Req. 6.3.3 | Critical のパッチはリリースから 1 か月以内 |
| STRIDE | Hernan, Lambert, Ostwald, Shostack, "Uncover Security Design Flaws Using The STRIDE Approach", MSDN Magazine, 2006. https://learn.microsoft.com/en-us/archive/msdn-magazine/2006/november/uncover-security-design-flaws-using-the-stride-approach ／ Shostack, *Threat Modeling: Designing for Security*, 2014, Appendix B | 要素ごとの STRIDE の対応表 |
| GH-ACTIONS | GitHub Docs, "Secure use reference" と "Workflow dependency lockfiles". https://docs.github.com/en/actions/reference/security/secure-use | ワークフローのロックファイルが第一選択、次に完全な SHA。信頼できない入力は環境変数を経由。漏えい時はログを消してローテーション |
| GH-PRT | GitHub Docs, "Securely using pull_request_target". https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target ／ GitHub Changelog, 2026-06-18 と 2026-11-02. https://github.blog/changelog/2026-06-18-safer-pull_request_target-defaults-for-github-actions-checkout/ ／ https://github.blog/changelog/2026-11-02-pull_request_target-blocked-by-default-december-2 | checkout が fork の PR コードを拒否する範囲と対象外、公開リポジトリでの既定のブロック。2026-12-29 に確認 |

## 出典の無い規則（慣習）

- 観測 → 警告 → ブロックの 3 段と、既存の指摘を基準にして新規だけ止めること。
- 状況が複数に当たるときの優先順。
- 「足す順序」の 6 と 8 の位置。
- 各統制をわざと違反させて止まることを確かめる手順（SEI-TR002 の「パイプラインをテストする」が近い）。
- 脅威の到達性の順位付けと、対策を受入基準つきのバックログにすること。

## 未確認

PIM 本体の個々の要求、SSDF Rev.1（2026-12 時点で草案）、PCI DSS の配布元の本文（大学のミラーで確認）。
