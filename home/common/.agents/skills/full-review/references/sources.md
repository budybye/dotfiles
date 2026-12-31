# 出典

2026-12-04 に到達を確認した資料。スキルの規則と食い違ったら出典を読み直し、食い違いを報告する。

| ID | 出典 | 何を裏付けるか |
| --- | --- | --- |
| ENG-PRACTICES | Google, *Engineering Practices: Code Review*（The Standard of Code Review / What to look for / How to write code review comments / Small CLs / CL descriptions）. https://google.github.io/eng-practices/review/ | 事実とデータは意見に優先する。スタイルは規約が絶対で、規約が無ければ既存コードとの一貫性。直すのは変更の作者で、レビュアーではない。指摘に重大度を付ける。変更は小さく 1 つの論点に絞り、リファクタは分ける。コメントと変更の説明には why を書く |
| SWE-BOOK | Winters, Manshreck, Wright 編, *Software Engineering at Google*, O'Reilly, 2020（9 章 Code Review、11〜13 章 Testing）. https://abseil.io/resources/swe-book | レビューは正しさと理解しやすさを確かめる。変更を小さく保つ。公開 API 経由で振る舞いをテストし、隔離より現実性を優先する |
| MCR-GOOGLE | Sadowski, Söderberg, Church, Sipko, Bacchelli, "Modern Code Review: A Case Study at Google", ICSE-SEIP 2018. https://storage.googleapis.com/gweb-research2023-media/pubtools/4476.pdf | 小さな変更と短い反復で軽量に回るレビュー |
| MCR-MS | Bacchelli, Bird, "Expectations, Outcomes, and Challenges of Modern Code Review", ICSE 2013. https://research.tudelft.nl/en/publications/expectations-outcomes-and-challenges-of-modern-code-review | レビューの鍵はコードと変更の理解。一覧の各項目に、文脈なしで判断できる根拠を付ける理由 |
| READABLE | Boswell, Foucher 著、角征典 訳『リーダブルコード』オライリー・ジャパン, 2012. https://www.oreilly.co.jp/books/9784873115658/ | 基準は理解にかかる時間。単位を名前に入れる、min/max・first/last・begin/end、名前を直す、書くコメントと書かないコメント、ネストを浅く、説明変数、スコープを縮める |
| APOSD | Ousterhout, *A Philosophy of Software Design*, 2nd ed., 2021. https://web.stanford.edu/~ouster/cgi-bin/book.php | 分割しすぎの害（本文は未確認。案内ページのみ） |
| CODD | Codd, "A Relational Model of Data for Large Shared Data Banks", CACM 13(6), 1970. doi:10.1145/362384.362685 | 正規形で冗長と不整合を除く。事実の正本は 1 か所 |
| PARSE | King, "Parse, don't validate", 2019. https://lexi-lambda.github.io/blog/2019/11/05/parse-don-t-validate/ | 境界で一度だけ型へ変換し、検証を処理の中に散らさない |
| ILLEGAL-STATES | Minsky, "Effective ML Revisited", Jane Street, 2011. https://blog.janestreet.com/effective-ml-revisited/ | 不正な状態を表現できないようにする |
| SCHEMA-EVOLUTION | Kleppmann, "Schema evolution in Avro, Protocol Buffers and Thrift", 2012. https://martin.kleppmann.com/2012/12/05/schema-evolution-in-avro-protocol-buffers-thrift.html | フィールドの追加と削除には既定値が要る。スキーマ変更が保存済みデータに波及する理由 |
| XUNIT | Meszaros, *xUnit Test Patterns*, 2007. http://xunitpatterns.com/ | テストの悪い兆候（Fragile Test、Erratic Test、Test Logic in Production） |
| FLAKY | Luo, Hariri, Eloussi, Marinov, "An Empirical Analysis of Flaky Tests", FSE 2014. doi:10.1145/2635868.2635920 | 不安定なテストの主因は非同期の待ち、並行性、順序依存 |
| MUTATION | Petrović, Ivanković, "State of Mutation Testing at Google", ICSE-SEIP 2018. https://research.google/pubs/state-of-mutation-testing-at-google/ | 振る舞いを壊して、残ったテストが落ちるかで有効性を確かめる |

## 出典の無い規則（慣習）

- 修正を頼まれたときに、監査者が確信できるものを自分で直すこと（出典は他人の変更のレビューを扱い、持ち主の依頼による監査を扱っていない）。
- 軸ごとの並列調査と、編集を統合者だけに限ること。
- コメント = Why not という置き方、コロケーションの軸、ネストの深さ 3 という閾値、修正前の基準線の記録、索引の所見。
- 状況を依頼の言葉で分けること。出典が示すのは「直すのは作者」という役割分担まで。
