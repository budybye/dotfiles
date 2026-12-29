---
name: update-audit
description: 依存とツールチェーンを「なるべく全て最新」に上げ、脆弱性監査・ビルド・テストで確認しながら、不要になった overrides / resolutions / pin / polyfill と未使用の依存を削る。言語とパッケージマネージャを問わない。「全て最新に」「audit で確認しながら overrides を整理」「未使用の削除」で使う。1 つの依存だけの更新や、依存の不具合の修正には使わない。
---

# 最新化と監査

目的は、依存を最新にしたうえで、**過去の回避策を残さない**こと。最新化だけで終えず、監査・overrides の整理・未使用の削除までを 1 回の作業にする。

## 状況の判別

最初に、依頼の言葉とリポジトリの状態から状況を 1 つ決める。

| 状況 | 判別の手がかり | 最初の一手 | 編集 |
| --- | --- | --- | --- |
| レビュー | 「一覧にして」「監査だけ」「まだ更新しないで」。更新・整理・削除の語が無い | lockfile を変えずに、古い依存の一覧と監査を実行して報告する。更新の自動化と固定の有無も見る [SCORECARD] | しない |
| 修正（追従している） | 更新・整理・削除の語があり、遅れが小さい（major の差が少ない） | 手順 0 から。まとめて上げる | する |
| 修正（大きく遅れている） | 更新の語があり、major の差が多い、または長く更新されていない | 手順 0 の後、この順に上げる: 重大な脆弱性の修正 → 他の更新を塞いでいる依存 → minor / patch を一括 → major を 1 つずつ → 開発ツール [RENOVATE] | する |
| 初期設定 | lockfile が無い、または更新の仕組みが一度も無い | lockfile を作ってコミットし、基準線を取ってから、上の修正へ進む | する |

更新・整理・削除の語が無ければレビューとして扱い、lockfile も manifest も変えない。整理や削除だけを頼まれたら、手順 0 の後、頼まれた手順（4 か 5）と 6・7 だけを行う。

## 方針

- 既定は **major を含めて最新**。据え置くものは理由を記録する（互換性が無い、peer 制約、上流が未対応）。
- プレリリース（beta / rc）は、ユーザーが指定したものだけ [SEMVER]。公開から 7 日未満の版は、セキュリティ修正でない限り採らない（出典の目安は 3〜14 日 [RENOVATE, DEPENDABOT]）。リポジトリに設定があればそれに従い、無ければ更新コマンドに掛ける: npm `--min-release-age=7`、bun `--minimum-release-age=604800`（秒）、uv `--exclude-newer`、pnpm `minimumReleaseAge`（分）、yarn `npmMinimalAgeGate`。掛けられないときは、major と直接の依存だけ公開日を確かめ、残りは確かめていないと報告する。
- 対象は依存だけでなく、ランタイム・パッケージマネージャ・ツール本体（`packageManager` / `engines`、バージョン管理ツールの設定、`rust-toolchain`、`go` 行など）と、CI のアクション・コンテナイメージの固定値も。
- 理由が書かれた pin は、理由を読んでから動かす。**SHA やダイジェストでの固定は外さず、固定した値を新しい版へ更新する** [SCORECARD]。削ってよいのは、互換性の回避策として入れた範囲の固定だけ。

## 手順

0. **基準線**: 更新前に監査・ビルド・テストを実行して結果を記録する。以降の失敗が今回の更新由来かを切り分けるため。
1. **検出**: lockfile と manifest から言語・マネージャを判定し、古い依存を一覧にする（下表）。モノレポは全ワークスペース。
2. **更新**: 状況の表の順で上げる。まとめて上げて壊れたら、二分して原因の依存を特定する。major は変更履歴・移行ガイドを読み、破壊的変更に追従してから次の major へ進む。
3. **監査**: 下表の監査コマンドを実行し、更新前後を比べる。件数は別名（alias）と取り下げ済みを除いた ID で数える [OSV]。残るものは、更新する → 更新が無ければその依存を外せないか検討する → 影響しないと示せるなら理由つきで無視に記録する、の順で扱う [SCORECARD]。脆弱な依存の一部は配備されず悪用できない [PASHCHENKO-2018]。到達不能を理由にするなら、呼び出しの有無を確かめた方法（`govulncheck` などの到達性解析 [GOVULNCHECK]、または参照の検索）を書く。
4. **overrides の整理**: 各 override について、入れた理由（コメント・履歴）を調べる。1 つずつ外して再解決し、監査・ビルド・テストが悪化しなければ削除する。悪化するものは残し、理由と解除条件をコメントに書く。
5. **未使用の削除**: 検出ツールで候補を出す。動的 import、設定ファイルからの参照、CLI だけの利用を確認してから削除する。確信できないものは削除せず一覧にする。更新で不要になった型の補助・トランスパイラ・polyfill・互換の設定も、同じ確認を経て削除する。
6. **固定**: lockfile を再生成し、クリーンインストールで再現できることを確認する。manifest の範囲が古いまま lockfile だけ新しい状態にしない。
7. **検証**: 型・ビルド・テストを実行する。ランタイムやフレームワークの major を上げたときは、実際に起動して応答を確認する。

意味の違う変更は別コミットにする（更新 / override 削除 / 未使用削除 / 整形）。

## エコシステム別コマンド

| 環境 | 古い依存・更新 | 監査 | override に当たるもの | 未使用の検出 |
| --- | --- | --- | --- | --- |
| bun | `bun outdated -r` / `bun update --latest -r` | `bun audit` | `overrides` | `knip` |
| npm | `npm outdated` / `npx taze major -w -r` | `npm audit` | `overrides` | `knip` |
| pnpm | `pnpm outdated -r` / `pnpm update --latest -r` | `pnpm audit` | `pnpm-workspace.yaml` の `overrides`（旧版は `package.json` の `pnpm.overrides`） | `knip` |
| yarn（Berry） | `npx taze -r`（`-w` なしは読み取りだけ） / `yarn up '*' '@*/*'` | `yarn npm audit -AR` | `resolutions` | `knip` |
| Rust | `cargo update --dry-run`・`cargo upgrade --dry-run --incompatible` / `--dry-run` を外す（`upgrade` は cargo-edit） | `cargo audit` | `[patch]` | `cargo machete` / `cargo udeps` |
| Python (uv) | `uv tree --outdated --depth 1` / `uv lock --upgrade` | `uv audit`（experimental。使えなければ `uvx pip-audit`） | `override-dependencies` | `deptry` |
| Go | `go list -m -u all` / `go get -u ./...` + `go mod tidy` | `govulncheck ./...` | `replace` | `go mod tidy` |
| ツール本体（mise） | `mise outdated --bump` / `mise up --bump` | — | — | — |

表は出発点。既定では major を飛ばすコマンドが多く、フラグは版で変わる。使う前に `--help` で確かめ、表に無い環境は同じ 4 列（一覧・更新 / 監査 / override / 未使用）を公式文書から埋める。

## 罠

- 監査を黙らせるためだけの override は最後の手段。まず上流の更新で直し、足すなら範囲と解除条件を書く。
- 監査の件数が減ったのは、検出されなくなっただけの場合がある。直接の依存と推移的依存を分けて確認する。

## 報告

1. 更新表: パッケージ / 更新前 → 更新後 / 種別（major・minor・patch）/ 備考。
2. 監査の更新前後の件数と、未解決の理由。
3. 削除した override と、残した override（理由・解除条件）。
4. 削除した未使用の依存と、判断を人に委ねる候補。保守が止まった・サポートが終わった依存と、その代替候補 [SSDF]。
5. 据え置いたものとその理由。実行した検査とその結果。更新の自動化（Dependabot / Renovate）が無ければ、設定案を添えて導入を提案する。放置すると更新が止まり、自動の更新 PR は更新の頻度を上げる [KULA-2018, MIRHOSSEINI-2017]。

## 根拠

角括弧の ID は [references/sources.md](references/sources.md) の出典を指す。根拠を問われたときと、規則の例外を判断するときに読む。
