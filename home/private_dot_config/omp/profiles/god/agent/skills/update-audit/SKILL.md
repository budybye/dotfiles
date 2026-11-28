---
name: update-audit
description: 依存とツールチェーンを「なるべく全て最新」に上げ、脆弱性監査・ビルド・テストで確認しながら、不要になった overrides / resolutions / pin / polyfill と未使用の依存を削る。言語とパッケージマネージャを問わない。「全て最新に」「audit で確認しながら overrides を整理」「未使用の削除」で使う。
---

# 最新化と監査

目的は、依存を最新にしたうえで、**過去の回避策を残さない**こと。最新化だけで終えず、監査・overrides の整理・未使用の削除までを 1 回の作業にする。

## 方針

- 既定は **major を含めて最新**。据え置くものは理由を記録する（互換性が無い、peer 制約、上流が未対応）。
- プレリリース（beta / rc）は、ユーザーが指定したものだけ。
- 対象は依存だけでなく、ランタイム・パッケージマネージャ・ツール本体も（`packageManager` / `engines`、バージョン管理ツールの設定、`rust-toolchain`、`go` 行など）。
- 理由が書かれた pin は、理由を読んでから動かす。

## 手順

0. **基準線**: 更新前に監査・ビルド・テストを実行して結果を記録する。以降の失敗が今回の更新由来かを切り分けるため。
1. **検出**: lockfile と manifest から言語・マネージャを判定し、古い依存を一覧にする（下表）。モノレポは全ワークスペース。
2. **更新**: まとめて上げる。壊れたら二分して原因の依存を特定する。major は変更履歴・移行ガイドを読み、破壊的変更に追従してから次の major へ進む。
3. **監査**: 下表の監査コマンドを実行し、更新前後の件数を比べる。残るものは理由を付ける（修正版なし、推移的依存、到達不能など）。
4. **overrides の整理**: 各 override について、入れた理由（コメント・履歴）を調べる。1 つずつ外して再解決し、監査・ビルド・テストが悪化しなければ削除する。悪化するものは残し、理由と解除条件をコメントに書く。
5. **未使用の削除**: 検出ツールで候補を出す。動的 import、設定ファイルからの参照、CLI だけの利用を確認してから削除する。確信できないものは削除せず一覧にする。
6. **固定**: lockfile を再生成し、クリーンインストールで再現できることを確認する。manifest の範囲が古いまま lockfile だけ新しい状態にしない。
7. **検証**: 型・ビルド・テストを実行する。ランタイムやフレームワークの major を上げたときは、実際に起動して応答を確認する。

意味の違う変更は別コミットにする（更新 / override 削除 / 未使用削除 / 整形）。

## エコシステム別コマンド

| 環境 | 古い依存・更新 | 監査 | override に当たるもの | 未使用の検出 |
| --- | --- | --- | --- | --- |
| bun | `bun outdated` / `bun update --latest` | `bun audit` | `overrides` | `knip` |
| npm | `npm outdated` / `npx taze` | `npm audit` | `overrides` | `knip` / `depcheck` |
| pnpm | `pnpm outdated` / `pnpm update --latest` | `pnpm audit` | `pnpm.overrides` | `knip` / `depcheck` |
| yarn | `yarn upgrade-interactive` | `yarn npm audit`（Berry） | `resolutions` | `knip` / `depcheck` |
| Rust | `cargo update` / `cargo upgrade`（cargo-edit） | `cargo audit` | `[patch]` | `cargo machete` / `cargo udeps` |
| Python (uv) | `uv lock --upgrade` | `pip-audit` | `override-dependencies` | `deptry` |
| Go | `go get -u ./...` / `go mod tidy` | `govulncheck ./...` | `replace` | `go mod tidy` |
| ツール本体（mise） | `mise outdated` / `mise up --bump` | — | — | — |

コマンドのオプションは使う前に `--help` で確かめる。

## 罠

- 監査を黙らせるためだけの override は最後の手段。まず上流の更新で直し、足すなら範囲と解除条件を書く。
- 更新で不要になった型の補助、トランスパイラ、polyfill、互換の設定を残さない。
- 一括更新で、意図した pin や範囲指定を壊さない。
- 監査の件数が減ったのは、検出されなくなっただけの場合がある。直接の依存と推移的依存を分けて確認する。

## 報告

1. 更新表: パッケージ / 更新前 → 更新後 / 種別（major・minor・patch）/ 備考。
2. 監査の更新前後の件数と、未解決の理由。
3. 削除した override と、残した override（理由・解除条件）。
4. 削除した未使用の依存と、判断を人に委ねる候補。
5. 据え置いたものとその理由。実行した検査とその結果。
