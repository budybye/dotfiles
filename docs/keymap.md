---
name: keymap
description: どの層がどのキーを使うか、配色の決まり
---

# キーと配色

値は設定ファイルにある。ここには、決まりと、重なるキーの扱いだけを書く。

## 層

Tern（端末） → pi / omp。herdr は要る時だけ、Tern の中で `herdr` と打って動かす。Tern の設定は dotfiles で管理していない。

キーは外側の層が先に取り、使わないものだけが内側へ届く。

## 決まり

- 1 つのキーは、1 つの層だけが使う
- 新しいツールは既定のまま入れ、重なったキーだけを変える
- 変えたキーは、理由と一緒にこの文書へ書く
- 終了のような、押し間違えると困る既定が重なったら、放っておかずに変える

## 重なるキー

| キー | 使う層 | 代わり |
| --- | --- | --- |
| `Ctrl+b` | herdr の prefix（herdr を使う時だけ） | 1 文字左へは `←` |
| `Ctrl+q` | omp（終わったら続けて頼む） | `Ctrl+Enter` も同じ。zsh では `no_flow_control` で、画面の停止を切ってある |
| `Alt+→`、`Alt+f` | pi では、語の右へ動かないことがある | `Alt+w` |

`Alt+→` を Tern がどう送るかと、macOS が `Ctrl+←/→` を先に取るかは、確かめていない。

## 既定から変えたもの

- **pi**（[keybindings.json](../home/common/.config/pi/agent/keybindings.json)）: `Alt+h/j/k/l` で移動、`Alt+b` / `Alt+w` で語の左右。書いた設定は既定を置き換えるので、`Ctrl+←/→` と `Alt+f` での語の移動は使えない
- **herdr**（[config.toml](../home/common/.config/herdr/config.toml)）: キーは既定のまま。`default_shell = "zsh"` と `non_login` は、既定の `/bin/zsh` だと pane の中で `findcmd` が落ちるため
- **omp、Zed**: キーは既定のまま

Linux では、日本語入力の切替が `Ctrl+Shift` と `半角/全角`（fcitx5）、3 本指のドラッグと 4 本指の作業場所の切替が touchpad（fusuma）。どちらも、上のキーとは重ならない。

## 配色とフォント

- Kanagawa Dragon に揃える。暗く、彩度の低い色を使う。例外は omp（dark-monokai）、Zed の明るい方（Monokai Pro）、pi（内蔵の dark）
- フォントは HackGen35 Console NF。日本語の幅が英字の 2 倍で、Nerd Font の記号を持つ
- 区切りは枠線と余白で示し、影は使わない

## 確かめ方

| ツール | 見る所 |
| --- | --- |
| herdr | `herdr --default-config` と比べる。変えた後は `herdr server reload-config` |
| omp | `/hotkeys` |
| pi | `/reload` の後に `Alt+h/j/k/l/w` を押す |

`herdr integration status` は、動かした shell の `PI_CODING_AGENT_DIR` だけを見る。普段の shell では omp が、omp の中では pi が「not installed」と出るが、両方入っている。
