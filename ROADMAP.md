---
name: roadmap
description: 残りの作業と順番、終わりの条件
---

# Roadmap - Dotfiles

**目標**: いつ、どの環境でも、自分用の設定をすぐ使える状態を保つ。

上から順に進める。決めた理由は [architecture](docs/architecture.md) と [security](docs/security.md) に、使っているものは [tech](docs/tech.md) に書き、ここには作業だけを置く。終わった段階は最後の表に 1 行で残す。細かい記録は `git show 0.8.215:ROADMAP.md` で読める。

## 1. 移行を閉じる

- [x] 自分の Mac を切り替え、`main` に入れる
- [x] `make update` と `make doctor` が通る
- [x] Windows 11 の実機で package を導入する
- [ ] Mac を再起動した後も、普段どおり使える
- [ ] 切替前の退避 (`*.pre-mise`) と `~/.config/chezmoi` を消す。`key.txt` は平文の古い鍵。chezmoi が残した `~/.config/vim/autoload/plug.vim` も消す

**終わり**: `make doctor` が正常で、古い物が残っていない。

## 2. 秘密を守る

置き場所は Bitwarden、渡すのは fnox にする (2026-12-31 に決定)。repo には「どこにあるか」だけを書く。

- [ ] `XRPL_SEED` を `~/.env` から外す。全ての端末と、そこから動かす AI に見えている
- [ ] 偽の秘密で fnox と Bitwarden を試す (macOS、Linux、Windows。オフラインの時も)
- [ ] SSH の鍵の置き場所を決める (Bitwarden の SSH agent か、`fnox files`)
- [ ] 端末全体への `~/.env` の読み込みをやめ、要るコマンドにだけ渡す
- [ ] SSH の鍵とトークンを 1 つずつ替え、古いものを無効にする
- [ ] `secrets/` と `mise run secrets:*` を外す

**終わり**: 公開した暗号文が全て開かれても、困るものが無い。

## 3. 整理する

- [ ] 文書: 重なりを消し、日本語に揃え、実装とのずれを直す
- [ ] 置き場所: script、task、test、説明を、使う所の近くに置く
- [ ] gh の既定アカウントを `budybye` にする。`gh auth switch` は、リンクを通して repo の `hosts.yml` を書き換える

**終わり**: 同じ説明が 2 か所に無く、`mise run lint:docs` が通る。

## 4. 軽くする

- [ ] `.profile` を環境変数だけにする。今は `command -v` を 70 回、`mkdir -p` を 64 回動かし、mpd も起動する。AI は、コマンドのたびにこれを読む
- [ ] Slim image を小さくする (tool だけで約 13 GB)
- [ ] CI と image の作成を速くする。CI の LXD は `latest/edge` をやめ、版を固定できるものにする

**終わり**: 前後の時間と大きさを [testing](docs/testing.md) に残した。

## 5. Windows も同じ環境にする

WSL と Windows 本体の両方で使う。WSL を先にする。

- [ ] WSL: Ubuntu の役割をそのまま適用できるようにする
- [ ] 本体: git、shell、Zed などの設定も配る。配る範囲は、WSL が動いてから決める
- [ ] CI で、両方に実際に適用する (今は dry run だけ)

**終わり**: どちらも 1 回の適用で使え、2 回目に何も変わらない。

## 6. Kali Linux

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
| chezmoi から mise への移行。採点 28 / 29 点 (残る 1 点は、Windows への適用を CI で試すこと) | 2026-12-31 (`0.8.212`) |
| [dayjobdoor/dotfiles](https://github.com/dayjobdoor/dotfiles) との比較と取り込み | 2026-12-31 |
