# 出典

2026-12-04 に到達を確認した資料。スキルの規則と食い違ったら出典を読み直し、食い違いを報告する。

| ID | 出典 | 何を裏付けるか |
| --- | --- | --- |
| DORA-BATCH | DORA, "Capabilities: Working in small batches". https://dora.dev/capabilities/working-in-small-batches/ | 作業を独立した小さい単位に分け、それぞれ単独で配備・検証できるようにする。項目ごとに確認・実装・検証する理由 |
| DORA-CD | DORA, "Capabilities: Continuous delivery". https://dora.dev/capabilities/continuous-delivery/ | 常に配備できる状態を保ち、ビルドやテストの失敗の修正を最優先にする。壊れた状態で次へ進まない理由 |
| DORA-DEPLOY | DORA, "Capabilities: Deployment automation". https://dora.dev/capabilities/deployment-automation/ | すべての環境で同じ配備手順を使い、配備後にスモークテストを行う |
| SRE-CANARY | Google, *The Site Reliability Workbook*, ch. 16 "Canarying Releases". https://sre.google/workbook/canarying-releases/ | 一部に期限つきで配備し、評価して続行を判断する。小さいリリースは戻しやすい。前後を比べるだけの評価は危険 |
| SRE-TROUBLESHOOT | Google, *Site Reliability Engineering*, ch. 12 "Effective Troubleshooting". https://sre.google/sre-book/effective-troubleshooting/ | 障害時は被害の停止が最優先 |

## 出典の無い規則（慣習）

- 対象を直前の返信の項目に限ること、却下済みと実装済みを除くこと、戻せることを聞き返さずに進めること。
- どの段階（コミット / push / デプロイ）まで進めるかを依頼の言葉で決めること。安全側の慣習で、出典はこの判断を扱っていない。
- 提案時から状況が変わっていないかを確かめること、2 回で中断するという回数。
- 自分の変更だけをコミットし、整形を別コミットにすること。
