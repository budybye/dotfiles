---
version: alpha
title: ターミナルスタックのキーマップ設計
tags: [terminal, keymap, multiplexer, tui, design]
name: Kanagawa Dragon Terminal
description: Tern→pi/omp スタックの視覚言語・キー所有権・衝突解消・逸脱記録
omitted:
  - section: rounded
    reason: 端末とペインに角丸なし(境界は枠線と gap のみ)
colors:
  primary: "{colors.dragon-white}"
  dragon-black1: "#12120f"
  dragon-black3: "#181616"
  dragon-gray: "#a6a69c"
  dragon-white: "#c5c9c5"
  dragon-blue2: "#8ba4b0"
  dragon-violet: "#8992a7"
  dragon-aqua: "#8ea4a2"
  dragon-green: "#87a987"
  dragon-orange: "#b6927b"
  dragon-red: "#c4746e"
typography:
  zed-ui:
    fontFamily: "HackGen35 Console NF"
    fontSize: 15px
  zed-buffer:
    fontFamily: "HackGen35 Console NF"
    fontSize: 16px
    fontWeight: 400
components:
  starship-prompt:
    backgroundColor: "{colors.dragon-gray}"
    textColor: "{colors.dragon-black3}"
  zed:
    typography: "{typography.zed-buffer}"
---

# ターミナルスタックのキーマップ設計

## Overview

Tern(ターミナル、タブとペイン、エージェントの一覧) → pi / omp(コーディングハーネス)。herdr は要るときだけ、Tern の中で起動する。参照として zed(GUI エディタ、変更対象外)。更新: 2026-12-31。Tern 自身の設定とキーは dotfiles で管理していないので、ここには書かない。

**消費モデル**: キーは外側の層が「自分のバインドに一致するキー」を消費し、一致しないキーだけを内側に渡す。

**視覚言語**: Kanagawa Dragon を基調とする。omp dark と zed light は Monokai 系がアクセント(omp light は titanium)。濃色・低彩度・低まぶしさを原則とする。

**キー設計原則**: 1 キー = 1 所有者(所有権マップ参照)。新ツールはデフォルト優先で導入し、衝突キーだけを退避させる。全逸脱は逸脱リストに記録する。OS レイヤー(karabiner / Raycast / fcitx5 / fusuma)はスタック外だが、突合を入力環境セクションに記録する。

**状態**: 2026-12-31 に端末を Tern に一本化し、ghostty、zellij、tmux、byobu を外した。omp は既定のキー、pi は `~/.config/pi/agent/keybindings.json`。herdr config は git 復帰後に**現実効値 + 既定値コメントの統合版**へ整理(onboarding=false / kanagawa / default_shell=zsh / non_login / sidebar 28 / prompt_new_tab_name=false / toast off / CJK cursor)。既定の `/bin/zsh` は herdr pane で findcmd SIGABRT のため `default_shell = "zsh"` + `non_login` は意図的維持。herdr integration は pi v9 / omp v10 とも導入済み(chezmoi 追跡ファイルへのシンボリックリンク)。未実施: zellij uninstall・mise/tools.toml・tech.md / directory.md。`stty -ixon` は `setopt no_flow_control` が既存のため不要。

## Colors

パレットは Kanagawa Dragon 一族で統一し、Monokai 系は omp dark と zed light のアクセントに限定する。front matter の `colors` トークンは starship パレット(`[palettes.color]` の 10 色。値は dragon\* 系、キー名は `gray` / `navy` / `yellow` 等)。それ以外の層はテーマ名指定で同じ血統を参照する。

| 層 | テーマ | 実値・備考 |
|---|---|---|
| herdr | **kanagawa** | テーマ名指定のみ |
| starship | **Kanagawa Dragon パレット** | `[palettes.color]` に dragon\* 系の値 10 色を直接定義(キー名は dragon\* でなく `gray` / `navy` / `yellow` 等。`yellow` = dragonOrange、`blue` = dragonAqua) |
| pi | **dark**(内蔵) | settings.json に `theme` キーなし(既定値) |
| omp | **dark-monokai** / light: titanium | profiles/god の config.yml |
| zed | system 追従: dark **Kanagawa Dragon - No Italics** / light **Monokai Pro (CE)** | アイコン Material Icon Theme |

## Typography

フォントは **HackGen35 Console NF** に統一(zed)。白源(HackGen)35 Console の **Nerd Fonts パッチ版**であり、"NF" は Nerd Fonts の略(Nord ではない)。等幅、日本語全角 1:2、Nerd Font グリフ内蔵。インストール済み: `HackGen35ConsoleNF-{Regular,Bold}.ttf` / `HackGenConsoleNF-{Regular,Bold}.ttf`。

- **zed**: UI 15pt / buffer 16pt、weight 400、行間 comfortable。
- **TUI(herdr / pi / omp)**: 端末フォントをそのまま継承(個別指定なし)。
- トークンの `fontSize` は spec の単位制約(px/em/rem)により px 表記。実運用値は pt(zed 15・16)。

## Layout

**層構造(現行)**: Tern のタブ → pi / omp。herdr を使うときは Tern → herdr → agent ペイン。

**幾何パラメータ**:

| 項目 | 値 | 出典 |
|---|---|---|
| herdr サイドバー幅 | 28 列(min 18 / max 36) | herdr config `[ui]` |
| herdr モバイル閾値 | 64 列 | 同上 |
| herdr タブバー | 上部配置、単一タブ時も表示 | 既定 |
| herdr agent パネル並び | `spaces` | 同上 |
| zed 端末 | dock right、12pt | zed settings.json |

## Elevation & Depth

階層の区別は境界線と gap(Shapes 参照)で行い、影や浮き彫りは使わない。

## Shapes

角丸は存在しない(omitted: rounded)。ペイン境界は枠線 + gap:

- herdr: `pane_borders` / `pane_gaps` は既定のまま(config.toml ではコメントアウト。それぞれ `auto` / `true`)

## Components

| コンポーネント | 設定ファイル(dotfiles ソース) | テーマ | フォント | キー所有 |
|---|---|---|---|---|
| herdr | `home/.config/herdr/config.toml` | kanagawa | 端末継承 | `Ctrl+b` prefix のみ(direct キーなし) |
| starship | `home/.config/starship/starship.toml` | Kanagawa Dragon パレット | 端末継承 | — |
| pi | `home/.config/pi/agent/`(`~/.config/pi/agent`) | dark | 端末継承 | 既定 + `~/.config/pi/agent/keybindings.json`(repo 管理、エディタ移動 6 件を上書き) |
| omp | `home/.config/omp/profiles/god/` | dark-monokai | 端末継承 | 全既定(`keybindings.yml` なし) |
| zed | `home/.config/zed/settings.json` | KD - No Italics / Monokai Pro (CE) | HackGen35 Console NF | `cmd` ベース(GUI 層) |

## Do's and Don'ts

- **Do**: 1 キー = 1 所有者。所有者でない層は代替キーを使う。新 mux/ツールは**デフォルト優先**で導入し、衝突キーだけを所有権マップに従って退避させる。
- **Do**: 逸脱は必ず逸脱リストに全件・理由付きで記録する。テーマは kanagawa 系で統一し、monokai はアクセントのみに使う。奥行きは透明度と境界線で表現する。
- **Don't**: 複数層での同時主張を作らない。終了のような破壊的な既定を「既定維持原則」の名目で放置しない。
- **Don't**: 層ごとに無関係なテーマを混在させない。記録なきキー変更をしない。

## 入力環境(OS レイヤー)

スタック(Tern 以下)は macOS 前提だが、両 OS の入力系を併記する。macOS = karabiner / Raycast / システムホットキー、Ubuntu = fcitx5 / fusuma。いずれもスタック層との所有権衝突なし(各節の突合参照)。

### Ubuntu: fcitx5(`~/.config/fcitx5/config` の IME ホットキー)

| 機能 | キー |
|---|---|
| トリガー(IMS 切替トグル) | `Control+Shift+Control_L` / `Zenkaku_Hankaku` / `` ` ``(grave) |
| 代替トリガー | `Shift_L` |
| IM グループ前後切替 | `Super+space` / `Shift+Super+space` |
| 次候補 / 前候補 | `Tab` / `Shift+Tab` |
| 候補ページ送り | `Up` / `Down` |
| Preedit 表示トグル | `Ctrl+Alt+P` |
| 動作 | `ActiveByDefault = true`、`PreeditEnabledByDefault = true`、候補 1 ページ 5 件、入力状態はアプリ間非共有(`ShareInputState = No`) |

所有権マップとの突合: fcitx5 の `Tab`/`Shift+Tab`(候補移動)は herdr `prefix+tab` や pi/omp thinking の `Shift+Tab` と**字面が重なるが衝突ではない**: IME は変換中(プリエディット/候補ウィンドウ表示中)のみキーを捕捉し、通常入力時はスタックへそのまま通過する。`TriggerKeys`(`Control+Shift+Control_L` / `Zenkaku_Hankaku` / `` ` ``)・`Super+space` 群・`Ctrl+Alt+P` もスタック全層で未使用。herdr の実験機能 `switch_ascii_input_source_in_prefix` は macOS/Windows のみ対応で fcitx5 は対象外だが、トリガーが prefix(`Ctrl+b`)と重ならないため実害なし。

### Ubuntu: fusuma(`~/.config/fusuma/config.yml` のタッチパッドジェスチャ)

| ジェスチャ | 動作 |
|---|---|
| 3 本指スワイプ | ドラッグ(`xdotool` mousedown/mousemove/mouseup、accel 2、interval 0.01s) |
| 4 本指 swipe left / up | `ctrl+Super+Down`(次のワークスペース) |
| 4 本指 swipe right / down | `ctrl+Super+Up`(前のワークスペース) |
| pinch in / out | `ctrl` + scroll(ズームイン/アウト) |
| 閾値 | swipe 0.75(標準の 75%) / pinch 0.5 |
| interval | swipe・pinch とも 0.2s |

所有権マップとの突合: `ctrl+Super+Up/Down` はウィンドウマネージャ層(**スタック外**)で捕捉されるワークスペース切替。スタック全層で `ctrl+Super+*` は未使用。

### macOS: karabiner / Raycast / システムホットキー

**karabiner**(`home-macos/.config/karabiner/karabiner.json`): JIS キーボード運用のリマップ群。扱うキー群は全て mandatory 修飾(`fn` / `right_option` / 左Cmd / 左Ctrl)をホールドした状態で発動し、素キーは原則不変(例外は下記)。現環境では Karabiner-Elements 自体が未導入(package の一覧に無く、設定ファイルのみ配備):

| ルール群 | 対象キー |
|---|---|
| カーソル移動系 | `→/←/↑/↓`、`Home`、`End`、`PageUp`、`PageDown` |
| 記号 | `_` `¥` `@` `[` `]` |
| F キー / 数値 | `F1`〜`F12`、`1`〜`9` |
| 制御キー | `Cmd+Q`、`Cmd+W`、アクティビティモニタ起動、強制終了ウィンドウ、`Esc`、`Tab`、`Shift+Tab` |
| 編集系 | `Enter`、`BackSpace`、`DELETE`、単語選択、スクリーンショット、undo/cut/copy/paste |
| その他 | `CapsLock` 切替、選択文字の Google 検索、メニューバー/Dock フォーカス、Finder 表示・リネーム系、Chrome リロード・アドレスバー・タブ系 |

Raycast 起動ルールは karabiner 側に**存在しない**(ホットキーは Raycast 自身が管理)。

実測(jq で全 manipulator を走査): 全ての `from` が **mandatory 修飾 prefix 方式**:`fn`(カーソル移動 / F1–F12 / 記号 / Google 検索)、`right_option`(数値キー / `Cmd+Q`・`W` 相当群 / `Enter`・`BackSpace`・`DELETE` / undo・cut・copy・paste / `right_option+space` = CapsLock)、Finder・Chrome 群は `left_command` / `left_control` + `frontmost_application_if` 条件付き(一部 Cmd 系は GLOBAL)。**complex_modifications に修飾なしの素キー(`Tab`・矢印・`Esc`)や `Alt+文字` を書き換える manipulator は 0 件。`Ctrl+文字` は Finder/Chrome 限定の `left_control` + 文字(t/w/n/f/l/j 等)のみ。例外として `simple_modifications` が素の `japanese_eisuu`(英数)→`right_option`、`japanese_kana`(かな)→`fn` に書き換える(IME 切替キーが全域で別キーになる)** → 端末アプリ内の所有権マップは macOS 上も成立する。

**Raycast**(`/Applications/Raycast.app`): ホットキーは `Option+Space`(ユーザー設定)。Spotlight は無効化済み(symbolic hotkeys 64/65 とも enabled=0 実測)。plist は移行初期値 `initialSpotlightHotkey = "Command-49"` のみを記録しており現ホットキーは plist 外管理のため、実値はユーザー設定を正とする。`Cmd+Space` は未割当(Spotlight 無効 + Raycast が Option 側へ移動)。`Option+Space` はスタック全層で未使用(herdr direct キーなし / omp・pi・karabiner も space なし)→ 非衝突。**注**: `右 Option+Space` は karabiner が CapsLock トグルとして所有(mandatory `right_option` + space、GLOBAL 実測)。Raycast の `Option+Space` は左 Option で運用すること(右側で押すと karabiner が先に取る)。

**macOS デフォルトでスタックに関わるキー(実測: `defaults read com.apple.symbolichotkeys`)**: 表は実測でキー割当(parameters)から機能名が確定できた symbolic ID のみ(60/61 = 入力ソース、32 = Mission Control、36 = Show Desktop)。機能名を確定できない ID(19/20/52/57/62/79〜82 等)は表から割愛した。**`Ctrl+←/→` の macOS 側割当は未検証**: ID 19 は enabled=0 だが割当は `Cmd+Option+-`(Spaces 移動ではない)、ID 20 は enabled=0 で値なし、ID 79〜82 は enabled=1 で値なし(既定割当のまま)。Spaces 切替が `Ctrl+←/→` を奪っているか、omp の `Ctrl+←/→` 語移動が届くかは確認していない。

| キー | 機能 | 状態 | スタックへの影響 |
|---|---|---|---|
| `Ctrl+Space` / `Ctrl+Option+Space` | 入力ソース切替(60/61) | 有効 | なし(スタック全層で未使用) |
| `Ctrl+↑` | Mission Control(32) | 有効 | なし |
| `F11` | Show Desktop(36) | 有効 | なし |
| `Option+Space` | **Raycast**(Spotlight 代替) | 有効 | なし(GUI 層・スタック全層で未使用) |
| `Cmd+Space` | 未割当(Spotlight 無効化) | 空き | なし |
| `Cmd+Tab` / `Cmd+Shift+Tab` | アプリ切替 | 有効 | なし(GUI 層) |
| ``Cmd+` `` | 同アプリのウィンドウ切替 | 有効 | なし(GUI 層) |
| `Cmd+Shift+3/4/5` | スクリーンショット | 有効 | なし(GUI 層) |

突合: karabiner のリマップは mandatory 修飾 prefix 方式で、Finder/Chrome 限定の `left_control` + 文字を除きスタック所有キー(`Ctrl+b` prefix・Alt 群)に干渉しない(上記実測)。GUI 層の `Cmd` 系は端末内 TUI へ届かない。→ スタックへの影響なし。

**トラックパッド**(`defaults read com.apple.AppleMultitouchTrackpad` 実測): 3 本指ドラッグ = ON(`TrackpadThreeFingerDrag = 1`、お気に入り設定)、3 本指スワイプ/タップ = OFF(`TrackpadThreeFinger{Horiz,Vert}SwipeGesture = 0` / `TapGesture = 0`)、4 本指横/縦スワイプ = ON(Mission Control / Spaces 切替、`TrackpadFourFinger{Horiz,Vert}SwipeGesture = 2`)、4 本指ピンチ = ON(= 2)。Ubuntu の fusuma(3 本指ドラッグ + 4 本指スワイプで workspace 切替)はこの好みの OS 間再現。

## 所有権マップ(現行: herdr 運用)

各キーの所有者は 1 層のみ。herdr を使うときの経路は Tern → herdr → pi/omp。herdr は shell から自動では起動しない。herdr はユーザー設定の direct キーを持たない(`[keys]` は空)ため、`Ctrl+b` 以外のキーは内側(shell / pi / omp)の既定にそのまま届く。

| キー | 所有者 | 内側・他層の代替 | 備考 |
|---|---|---|---|
| `Ctrl+b` | **herdr prefix** | shell・pi・omp では `Ctrl+b` は**文字左移動**(Emacs 系既定。pi の `tui.editor.cursorLeft` 既定は `left`, `ctrl+b` で、pi の docs/keybindings.md で確認。omp も同名のキー設定を持つが既定値は未確認)。代替は `←`。語左移動は `Alt+b`(omp 既定・pi は keybindings.json で維持) | — |
| `Ctrl+q` | omp followUp(既定 `ctrl+q` / `ctrl+enter`) | — | zsh は `setopt no_flow_control`(`.zshrc:40`)で `Ctrl+s`/`Ctrl+q` の flow control を ZLE 上で無効化済み |
| `Alt+b` / `Alt+f` | omp(語左/語右) | — | pi は `~/.config/pi/agent/keybindings.json` が既定を置換し `alt+f` を外しているため、pi では `Alt+→` / `Alt+f` による語右移動は効かない |
| `Alt+h/j/k/l/w` | pi(エディタ移動の独自割当) | — | 同上 keybindings.json(下記 pi 節) |
| その他の `Ctrl+文字` / `Alt+文字` | 内側(shell / pi / omp)の既定 | — | herdr direct キーなし |


## ツール別キーマップ(現行)

### herdr(`~/.config/herdr/config.toml` → dotfiles 経由)

- 現値 = 既定(`herdr --default-config` と突合。`[keys]` は空で全バインドが既定値)。**prefix = `ctrl+b`**。**最終 = 変更なし**。
- 既定(prefix 後 2 キー目): `?` ヘルプ, `s` 設定, `q` デタッチ, `shift+r` リロード, `w` ワークスペース選択, `v` / `minus` 分割, `x` ペインを閉じる, `z` ズーム, `b` サイドバー, `h/j/k/l` フォーカス, `tab` 次ペイン, `e` スクロールバック編集, `c` 新規タブ, `shift+t` タブ改名, `p` / `n` 前後タブ, `1..9` タブ切替, `shift+x` タブを閉じる, `shift+n/w/d` ワークスペース新規/改名/閉じる, `r` リサイズモード。
- direct ターミナルキーはユーザー設定に存在しない(全て prefix 経由)。

### pi

**`~/.config/pi/agent/keybindings.json`(repo 管理、ユーザー独自のエディタキー)**:

| Action | 現値 |
|---|---|
| `tui.editor.cursorUp/Down/Left/Right` | `up/down/left/right` + `alt+k/j/h/l` |
| `tui.editor.cursorWordLeft` | `alt+left` + `alt+b` |
| `tui.editor.cursorWordRight` | `alt+right` + `alt+w` |

- 設定値は既定を**置換**する。pi 既定(pi 本体の `keybindings.md`)は `cursorWordLeft = alt+left, ctrl+left, alt+b` / `cursorWordRight = alt+right, ctrl+right, alt+f` なので、`ctrl+left/right` と `alt+f` による語移動は現在使えない。端末が `Alt+→` を `esc:f`(`Alt+f`)として送ると、pi では語右移動しない。Tern でどう届くかは未確認。
- `~/.pi/agent/keybindings.json`(`app.editor.external = alt+e` / `app.message.dequeue = alt+q` の 2 件)は repo で管理していない残存ファイル。`PI_CODING_AGENT_DIR=~/.config/pi/agent`(`.profile`)のため pi は読まず、実効なし(削除しても挙動は変わらない)。

### omp(`keybindings.yml` なし)

- 現値 = 全既定(実効 agent dir は `~/.config/omp/profiles/god/agent/`、`keybindings.yml` は存在しない)。followUp は既定どおり `Ctrl+Q` / `Ctrl+Enter`。
- エディタの Emacs 系既定(pi と共通: `Ctrl+b/f/a/e/d/k/u/w/y`、`ctrl+-` undo、`ctrl+j` 改行等)は変更せず、`Ctrl+b` のみ herdr prefix に所有権を譲る。`Ctrl+b` は omp では**文字左移動**(`cursorLeft` = `left`, `ctrl+b`)であり、`←` で代替できる。語左移動(`Alt+b` / `Alt+←` / `Ctrl+←`)は影響を受けない。

### zed(変更対象外)

- ユーザーオーバーライドなし(`keymap.json` 不在)。`base_keymap: VSCode`。
- 既定は macOS `cmd` ベース(GUI 層でありターミナルスタックと直接衝突しない)。主要既定: `cmd+P`(ファイル検索), `cmd+shift+P`(コマンドパレット)など。
- zed docs の取得は 404 で失敗したため、既定キーマップの完全な表は**未確認**。zed 内でコマンドパレットからキーマップ関連コマンドで確認可。

## 衝突一覧(現行)

| キー | 衝突する層 | 解消 | 状態 |
|---|---|---|---|
| `Ctrl+b` | herdr prefix ↔ shell / pi / omp の文字左移動 | herdr に所有権。内側は `←` を使う | **解決(意図的)** |
| `Alt+→` / `Alt+f` | 端末の `esc:f` 変換 ↔ pi の独自 keybindings(`alt+f` なし。Tern では未確認) | 未解消。pi では語右移動に `Alt+w` を使う | **受容** |
| `Ctrl+←/→`(OS) | macOS 側の割当 ↔ omp 語移動 | **未検証**(入力環境 セクション参照)。Ubuntu 側も未確認 | **未検証** |

## 逸脱リスト(現行)

1. **pi** `~/.config/pi/agent/keybindings.json`: エディタ移動 6 件(hjkl 系 + 語移動)を独自割当。pi 既定の `ctrl+left/right`・`alt+f` を置換して外す(上記)。
2. **herdr** `config.toml`: `default_shell = "zsh"` + `shell_mode = "non_login"`(既定 `/bin/zsh` は herdr pane で findcmd SIGABRT が出たため意図的維持)、`onboarding = false`、`theme = kanagawa`、`sidebar_width = 28`、`prompt_new_tab_name = false`、toast `delivery = "off"`、`pane_history = false`、`reveal_hidden_cursor_for_cjk_ime = true`。キーバインドの逸脱はなし。

逸脱なし(キー): omp・zed。

## 検証手順

- **herdr**: `herdr --version`(0.9.5)。設定変更後は `herdr server reload-config` または `prefix+shift+r`。`herdr --default-config` と突合。
- **omp**: セッション再起動後 `/hotkeys` で有効キーを確認(既定のはず)。
- **pi**: `/reload`。`Alt+h/j/k/l/w` が効くことを確認。
- **herdr integration**: `herdr integration status` は `PI_CODING_AGENT_DIR` を見て extension の場所を決めるため、実行する shell で結果が変わる。通常 shell(`PI_CODING_AGENT_DIR=~/.config/pi/agent`)では pi が `current (v9)`・omp が `not installed`(pi の dir を探すため)、omp セッション内(`PI_CODING_AGENT_DIR` が omp profile)では omp が `current (v10)`・pi が `not installed` と表示される。どちらも実体は両方とも導入済み(それぞれの dir に repo のファイルへのシンボリックリンク)。

**復元**: `~/.config/` の各ファイルは、`~/dotfiles/home/.config/` へのシンボリックリンク。過去の設定は git 履歴から復元する。pi の `~/.pi/agent/keybindings.json` は pi が読まない残存ファイル。

## herdr 統合の現状

- integration: pi は v9(`home/.config/pi/agent/extensions/herdr-agent-state.ts`)、omp は v10(`home/.config/omp/profiles/god/agent/extensions/herdr-omp-agent-state.ts`)。どちらも repo で追跡し、各 extensions dir にリンクで置く
- 起動: 手で `herdr` を動かす。ふだんの作業を Tern に移したため、shell からの自動起動は 2026-12-29 に廃止した

## 将来対応(本タスク対象外・現状メモ)

- **aliases**: ユーザーメモの話題。シェルエイリアスは zsh が `zsh/.functions` と zsh-abbr、bash が `.aliases` に定義(未調査・未変更)。mux/キーマップ確定後に別タスクで整理する。
- **macOS システム**: `Ctrl+←/→` の macOS 側割当は未検証(入力環境 セクション参照)。Ubuntu 側の `Ctrl+←/→` 割当も未確認。
- **zed**: 既定キーマップの要点は docs 取得失敗のため未確認。zed 内ターミナルを常用するようになったら再確認する。
