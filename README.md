# C言語ポートフォリオ: HTTPサーバー

C言語で実装した簡易HTTPサーバーです。
ブラウザからのHTTPリクエストを受け付け、`public`ディレクトリ内の静的ファイルを返します。

## 概要

このプロジェクトでは、C言語で以下の処理を実装しています。

## 主な機能

- ソケット通信
- HTTPリクエスト行の解析
- `GET`リクエストへの対応
- `public/index.html`の配信
- CSSなどの静的ファイル配信
- Content-Typeの切り替え
- `400`, `403`, `404`, `405`のステータスコード返却
- リクエストログの表示

## ディレクトリ構成

```text
.
├── Makefile
├── README.md
├── public
│   ├── index.html
│   └── style.css
├── screenshot
└── src
    └── server.c
```

## ビルド方法

GCCを使用する場合:

```bash
make
```

Windowsで直接GCCを使う場合:

```bash
gcc -Wall -Wextra -std=c11 -O2 -o c_http_server.exe src/server.c -lws2_32
```

Linux/macOSで直接GCCを使う場合:

```bash
gcc -Wall -Wextra -std=c11 -O2 -o c_http_server src/server.c
```

## 実行方法

```bash
./c_http_server 8090
```

Windowsの場合:

```bash
./c_http_server.exe 8090
```

起動後、ブラウザで以下にアクセスします。

```text
http://localhost:8090
```

## Windowsで自動起動する方法

PC再起動後も表示できるようにするには、Windowsのタスクスケジューラにログオン時起動を登録します。

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_autostart.ps1 -StartNow
```

登録されるタスク名:

```text
Portfolio09-C-HTTP-Server
```

タスクスケジューラへの登録権限がない環境では、代わりにWindowsのスタートアップフォルダへ起動用 `.cmd` を作成します。
どちらの場合も、Windowsログオン時にHTTPサーバーが起動します。

この設定により、Windowsログオン時に以下が自動実行されます。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\start_server.ps1 -Port 8090
```

自動起動を解除する場合:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_autostart.ps1
```

## 実行ログ例

```text
C HTTP server started: http://localhost:8090
Serving files from ./public
Press Ctrl+C to stop.
[2026-06-04 13:40:00] GET / -> 200
[2026-06-04 13:40:00] GET /style.css -> 200
```

## 検証方法

サーバーを起動した状態で、別のPowerShellから以下を実行します。

```powershell
powershell -ExecutionPolicy Bypass -File scripts/verify_http_server.ps1
```

このスクリプトでは、以下を確認します。

| 確認項目 | 検証内容 |
| --- | --- |
| ソケット通信 | `localhost:8090` のTCP接続を確認します。 |
| HTTPリクエスト解析 | `GET /?from=test`、不正なリクエスト、`POST`リクエストを送信します。 |
| 静的ファイル配信 | `/` で `index.html`、`/style.css` でCSSが返ることを確認します。 |
| ステータスコード返却 | `200`, `400`, `403`, `404`, `405` が返ることを確認します。 |

成功時の例:

```text
[OK] socket communication: TCP port 8090 accepts connections
[OK] static file: / returns 200
[OK] static file: index.html content is returned
[OK] content type: HTML response has text/html
[OK] static file: /style.css returns 200
[OK] static file: style.css content is returned
[OK] content type: CSS response has text/css
[OK] request parsing: query string is ignored and / maps to index.html
[OK] status code: missing file returns 404
[OK] status code: unsupported method POST returns 405
[OK] status code: path traversal attempt returns 403
[OK] request parsing: malformed request returns 400
All verification checks passed.
```

## README掲載用スクリーンショット

HTTPサーバーのブラウザ表示:

![HTTPサーバー ブラウザ表示](screenshot/C%20HTTP%20Server.png)

検証スクリプトの実行結果:

![HTTPサーバー 検証結果](screenshot/%E6%A4%9C%E8%A8%BC%E7%B5%90%E6%9E%9COK.png)

## ポートフォリオで伝えられること

- TCP/IPとソケット通信の基礎理解
- HTTPの基本構造への理解
- ファイルI/Oと文字列処理
- エラー処理とログ出力
- OSごとの差分を意識した実装

## 今後の改善案

- 複数クライアントへの並行対応
- POSTリクエスト対応
- アクセスログのファイル保存
- 設定ファイルによるポート番号や公開ディレクトリの変更
