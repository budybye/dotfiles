---
name: roadmap
description: 残りの作業と順番、終わりの条件
---

# Roadmap - Dotfiles

**目標**: いつ、どの環境でも、自分用の設定をすぐ使える状態を保つ。

上から順に進める。決めた理由は [architecture](docs/architecture.md) と [security](docs/security.md) に書き、ここには作業だけを置く。終わった段階は最後の表に 1 行で残す。細かい記録は `git show 0.8.215:ROADMAP.md` で読める。

## 1. 秘密を守る

置き場所は Bitwarden、渡すのは fnox にする (2026-12-31 に決定)。repo には「どこにあるか」だけを書く。

- [x] 偽の秘密で fnox と Bitwarden を macOS で試す ([結果](docs/security.md#fnox-と-bitwarden-の試作2027-01-01))
- [ ] 同じ試作を Linux と Windows で行う
- [ ] 使うコマンドを `fnox exec` に替え、`~/.env` から token を消す ([手順](docs/security.md#env-の-token-を-bitwarden-から使う)。値は Bitwarden に移した)
- [ ] SSH の鍵を Bitwarden の SSH agent に置けるか試す (`fnox files` では鍵が壊れる)
- [ ] SSH の鍵とトークンを 1 つずつ替え、古いものを無効にする
- [ ] `secrets/` と `mise run secrets:*` を外す

`~/.env` を端末全体に読み込むことと、その中の `XRPL_SEED` は、残すと決めた ([理由](docs/security.md#open-findings))。

**終わり**: 公開した暗号文が全て開かれても、`XRPL_SEED` のほかに困るものが無い。

## 2. 整理する

- [ ] 文書: 重なりを消し、日本語に揃え、実装とのずれを直す
- [ ] 置き場所: script、task、test、説明を、使う所の近くに置く
- [ ] gh の既定アカウントを `budybye` にする (`gh auth switch`)

**終わり**: 同じ説明が 2 か所に無く、`mise run lint:docs` が通る。

## 3. 軽くする

- [x] `.profile` を軽くする。外部コマンドは要る時だけ動かす
- [ ] skill の導入を `[skills]` に替える試作をする。CRITICAL の skill を止める検査と、データなしの通知は `scripts/bump` に移す
- [ ] Slim image を小さくする (tool だけで約 13 GB)
- [ ] CI と image の作成を速くする。CI の LXD は `latest/edge` をやめ、版を固定できるものにする

**終わり**: 前後の時間と大きさを [testing](docs/testing.md) に残した。

## 4. Windows も同じ環境にする

WSL と Windows 本体の両方で使う。WSL を先にする。

- [ ] WSL: Ubuntu の役割をそのまま適用できるようにする
- [ ] 本体: git、shell、Zed などの設定も配る。配る範囲は、WSL が動いてから決める
- [ ] CI で、両方に実際に適用する (今は dry run だけ)

**終わり**: どちらも 1 回の適用で使え、2 回目に何も変わらない。

## 5. Kali Linux

- [ ] 役割を足す。mise の `auto_env` では `debian` になる
- [ ] VM: LXD の `images:kali/current/cloud` を使う。`current` だけだと cloud-init が無い。multipass と OrbStack には Kali が無い
- [ ] Docker: Ubuntu の Full image と同じ xrdp と XFCE を使う
- [ ] CI に、LXD と image の job を足す

**終わり**: VM と Docker の両方に、RDP で入って使える。

## 各段階の最後に確かめること

- 秘密が混ざっていない (`gitleaks git .`)。外から取る物の版が固定されている
- 同じ package を 2 か所で管理していない
- 失敗した時の直し方が、文書か `make doctor` にある

## 終わったもの

| 段階 | 終わり |
| --- | --- |
| 文書と正本の整理 | 2026-12 |
| chezmoi から mise への移行。採点 28 / 29 点 (残る 1 点は、Windows への適用を CI で試すこと)。切替前の退避と平文の鍵も消した | 2026-12-31 (`0.9.0`) |
| [dayjobdoor/dotfiles](https://github.com/dayjobdoor/dotfiles) との比較と取り込み | 2026-12-31 |
