# 導入と更新

何も入っていないマシンで `make init` を動かすと、mise、package、OS の設定、設定ファイル、tool、skill が揃う。2 回目からは `make update` が `main` を取り込んで適用する。

## Sub-features

- `install-init` 空のマシンで `make init` が成功する
- `install-again` もう一度動かしても成功し、変わるものが残らない
- `install-server` `server` と `docker` の役割で、SSH は鍵だけになり、firewall が動く
- `install-desktop` 画面つきの image に RDP で入れる
- `install-update` `make update` が、手元の未 push の commit を外さずに進むか、断って止まる

## How to get to it (user POV)

- `git clone` した repo で `make init`、または `MISE_ENV=<役割> make init`
- `make update`、`make apply`

## Driving it with sandbox

Preconditions:

- **sandbox では動かせない。** `run` は `make init`、`update`、`apply` を断る。使い捨ての環境を使う
- 手元の VM は、Multipass とディスク約 10 GB、メモリ 4 GB が要る

- **CI で空のマシン (`install-init`、`install-again`)。** push 済みの branch で `gh workflow run test.yaml --ref <branch>`、`gh run watch <番号> --exit-status`。`ubuntu`、`debian`、`darwin` が成功する。push と起動の前に、利用者の承認を取る。
- **手元の VM (`install-server`)。** `make test-server`。`tests/server.sh` の `ok` が並び、終了コードが 0。VM は終わると消える。`KEEP=1` を付けると残るので、表示された名前で消す。
- **画面 (`install-desktop`)。** `bash tests/desktop.sh <image>`。`XFCE が動く` などの `ok` が並んで 0。image は `make docker-build` か、CI の `image` で作る。
- **更新 (`install-update`)。** 利用者のマシンを変えるので、頼まれたときだけ `make update`。その後 `make doctor` と `make verify` が 0。

## Gotchas

- この file の手順は、skill を作ったときには動かしていない。入口と期待する結果は、script と `docs/testing.md` から書いた。
- `make test-server` は回線が遅いと 40 分を超えることがある。VM の通信が切れたら、`KEEP=1` で残して続きを見る。
- image の build は GitHub の `main` を clone する。push していない変更は入らない。
- `appstore` の役割は、どの自動の試験でも実際には入れない。App Store への sign in が要る。
- CI の `make init` は役割を選ばない Mac と、`gui,docker,rdp` の Linux。ほかの組み合わせの成功は、ここからは言えない。
