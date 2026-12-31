# 出典

2026-12-04 に到達を確認した資料。スキルの規則と食い違ったら出典を読み直し、食い違いを報告する。

| ID | 出典 | 何を裏付けるか |
| --- | --- | --- |
| SRE-TROUBLESHOOT | Google, *Site Reliability Engineering*, ch. 12 "Effective Troubleshooting". https://sre.google/sre-book/effective-troubleshooting/ | 仮説演繹法で進める。影響が大きければ、まず被害を止め、証拠（ログ）は残す。最後に触ったものから当たる。確からしい順に、リスクも考えて検証する。理想の検査は仮説群を排他的に分ける。記録を取る。過去の原因に飛びつかない |
| DEBUGGING-BOOK | Zeller, *The Debugging Book*, "Introduction to Debugging". https://www.debuggingbook.org/html/Intro_Debugging.html | 科学的方法。直してよいのは、因果（なぜ起きたか）と誤り（どこが間違いか）を説明できる診断があるときだけ。症状だけ消す修正は不可。直した後は同種の欠陥を他所で探し、テストで見つからなかった欠陥にはテストを足す。仮説と実験の記録を残す |
| DELTA-DEBUGGING | Zeller, Hildebrandt, "Simplifying and Isolating Failure-Inducing Input", IEEE TSE 28(2), 2002. https://www.st.cs.uni-saarland.de/papers/tse2002/ | 失敗する入力を最小化し、成功と失敗の差を切り出す |
| GIT-BISECT | Git, `git-bisect` documentation. https://git-scm.com/docs/git-bisect | 二分探索で不具合を入れたコミットを探す。`bisect run` は終了コードで判定し、125 は試験できない版 |
| BUG-REPORTS | Bettenburg, Just, Schröter, Weiss, Premraj, Zimmermann, "What Makes a Good Bug Report?", FSE 2008. https://thomas-zimmermann.com/publications/files/bettenburg-fse-2008.pdf | 開発者に最も役立つのは、再現手順・スタックトレース・テストケース |
| STACK-TRACES | Schröter, Bettenburg, Premraj, "Do Stack Traces Help Developers Fix Bugs?", MSR 2010. https://research.vu.nl/en/publications/do-stack-traces-help-developers-fix-bugs | スタックトレースが修正に役立つ証拠がある |

## 出典の無い規則（慣習）

- 時間順で最初のエラーを採ること、「2 回続けて外れたら前提を疑う」の回数、一時的な観測点を外すこと。
- 種類ごとの見どころの表（経験則）。
- 指示が無ければ修正まで進むという既定と、状況を依頼の言葉で分けること。
- 利用者が貼った失敗を事実として扱い、確認のためだけには再実行しないこと。出典は再現を診断の前提に置くので、修正前に 1 回だけ狭い検査を実行するか、しなかったことを報告に書く。
