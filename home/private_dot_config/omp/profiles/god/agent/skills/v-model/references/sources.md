# 出典

2026-12-04 に確認した資料。「確認」の欄が「本文」のものは本文を読み、「書誌」のものは題名と著者だけを確かめた。スキルの規則と食い違ったら出典を読み直し、食い違いを報告する。

| ID | 出典 | 確認 | 何を裏付けるか |
| --- | --- | --- | --- |
| NASA-SE | NASA, *NASA Systems Engineering Handbook*, NASA/SP-2016-6105 Rev2. https://www.nasa.gov/wp-content/uploads/2018/09/nasa_systems_engineering_handbook_0.pdf | 本文 | 検証は要求・仕様への適合、妥当性確認は運用の概念に立ち返り、典型的な利用者が実際に近い条件で確かめること。検証方法は analysis / inspection / demonstration / test。付録 C: 1 文 1 要求、実装方法を書かない、一意の番号、双方向トレース、根拠、未確定値（TBD/TBR）には担当と期限。付録 D: 検証マトリクス（方法、合格基準、実施組織、結果）。テーラリングが前提 |
| ISTQB | ISTQB, *Certified Tester Foundation Level Syllabus* 2018 v3.1.1. https://astqb.org/assets/documents/CTFL-2018-Syllabus.pdf | 本文 | 開発の各活動に対応するテスト活動がある。テストの分析と設計は対応する開発活動の最中に始める。要件と設計は草案の段階でレビューする。受入テストは妥当性確認と検証の両方を目的に含む。保守では影響分析で範囲を出す。独立したテストは有効。全数テストは不可能なのでリスクで絞る |
| ISTQB-GLOSSARY | ISTQB Glossary, "V-model". https://glossary.istqb.org/en_US/term/v-model | 定義 | 開発の主要な段階とテストレベルを 1 対 1 で対応させる逐次型のモデル |
| SEBOK | BKCASE（INCOSE / IEEE CS / SERC）, SEBoK "System Verification". https://sebokwiki.org/wiki/System_Verification | 本文 | 検証は「問題を正しく解いたか」、妥当性確認は「正しい問題に取り組んでいるか」。Inspection は人の感覚と簡単な測定による |
| W-MODEL | Spillner, "The W-Model: Strengthening the Bond Between Development and Test", 2002. https://www.stickyminds.com/article/w-model-strengthening-bond-between-development-and-test | 書誌 | テストの作業が開発の各作業と並走する |
| IEEE-1012 | IEEE Std 1012, *System, Software, and Hardware Verification and Validation*. https://standards.ieee.org/ieee/1012/5609 | 書誌 | 影響の大きさと発生可能性で integrity level を決め、V&V の厳しさを変える。厳格度を 3 段階にする考え方の土台 |
| VEE | Forsberg, Mooz, "The Relationship of System Engineering to the Project Cycle", INCOSE International Symposium, 1991. https://doi.org/10.1002/j.2334-5837.1991.tb01484.x | 書誌 | V 字（Vee）モデルの原典 |

## 出典の無い規則（慣習）

- 単体テストを実装より先に書くこと。ISTQB が述べるのは、テストの分析と設計を同時に始めることまで。
- ID を再利用しないこと、失敗を「実装 / テスト / 要件」に分類すること。
- 状況を依頼の言葉と ID の有無で分けること。
- 厳格度の 3 段階の線引き。

## 未確認

ISO/IEC/IEEE 29148 の要求の特性一覧、ISO/IEC/IEEE 15288・12207、ISO 26262、IEC 62304、DO-178C の追跡性と独立性の要求。厳格な状況では、該当する規格の本文を利用者から受け取って対応表を作る。
