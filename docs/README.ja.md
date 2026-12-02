# zero-structured-log

[![CI](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml/badge.svg)](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml)

[English](../README.md) | 日本語 | [简体中文](README.zh-CN.md) | [Español](README.es.md)

> [!CAUTION]
> zero 0.3.4 の制約により、HTTP サーバーからはまだログを出力できません。
> ロガーとリクエスト ID の部品は動きますが、サーバーにはログ行の出力先がありません。
> Linux 向けのコマンドラインツールなど、サーバー以外のプログラムでは今でも使えます（[examples/cli](../examples/cli)）。
> macOS 向けのビルドでは、時刻と乱数を使えません。
> zero で可能になり次第、サーバーにも対応します。
> zero 自体も実験段階で、本番での利用には向きません。詳しくは [zero 0.3.4 での制約](#zero-034-での制約) を参照してください。

[zerolang](https://github.com/vercel-labs/zerolang) 向けの構造化ロガーと、リクエスト ID の部品です。
1 行 1 JSON（JSON Lines）で、複数のフィールドとタイムスタンプを持つログを書けます。

標準の `std.log` は 1 行に 1 つのキーと値しか書けません。
zero-structured-log を使うと、リクエスト ID・ステータス・所要時間などを 1 行にまとめられます。

## 出力例

<!-- prettier-ignore -->
```json
{"time":1764460800,"level":"info","msg":"request done","request_id":"abc","status":200}
```

## 使い方

`src/zero_structured_log.0` を自分のパッケージの `src/` にコピーして、`use zero_structured_log` で読み込みます。

```zero
use zero_structured_log

pub fn main(world: World) -> Void raises {
    var storage: [512]u8 = [0_u8; 512]
    var at: usize = check log_open(storage, log_info(), std.time.wallSeconds(), "request done")
    at = check log_str(storage, at, "request_id", "abc")
    at = check log_int(storage, at, "status", 200)
    at = check log_close(storage, at)
    check world.out.write(storage[..at])
}
```

- 各関数は書き込み後の位置を返します。次の関数にはその位置を渡します。
- バッファが足りないときは `raise` します。
- レベルで出力を絞るときは `log_enabled(minimum, level)` を使います。

## API

| 関数                                                        | 役割                                       |
| ----------------------------------------------------------- | ------------------------------------------ |
| `log_open(buffer, level, unix_seconds, message)`            | `time`・`level`・`msg` を書き、JSON を開く |
| `log_str(buffer, offset, key, value)`                       | 文字列のフィールドを足す                   |
| `log_int(buffer, offset, key, value)`                       | 整数（`i64`）のフィールドを足す            |
| `log_close(buffer, offset)`                                 | JSON を閉じて改行を足す                    |
| `log_debug()` / `log_info()` / `log_warn()` / `log_error()` | レベルの値                                 |
| `log_enabled(minimum, level)`                               | `level` が `minimum` 以上なら `true`       |

## リクエスト ID

`src/request_id.0` は、リクエスト ID を UUID v4（128bit）で作ります。
ロガーとは独立しているので、必要なファイルだけコピーできます。

```zero
use zero_structured_log
use request_id

var id_storage: [36]u8 = [0_u8; 36]
let id_len: usize = check request_id_new(id_storage)
at = check log_str(storage, at, "request_id", id_storage[..id_len])
```

| 関数                                        | 役割                                                         |
| ------------------------------------------- | ------------------------------------------------------------ |
| `request_id_new(buffer)`                    | OS の乱数で UUID v4 を書き、長さ（36）を返す                 |
| `request_id_format(buffer, w0, w1, w2, w3)` | 4 つの `u32` から UUID v4 を書く                             |
| `request_id_len()`                          | UUID の文字数（36）                                          |
| `request_id_from_request(request, buffer)`  | 受け入れられる `X-Request-ID` を書き、長さを返す。なければ 0 |
| `request_id_resolve(request, buffer)`       | `X-Request-ID` を引き継ぎ、なければ UUID v4 を作る           |
| `request_id_is_acceptable(value)`           | 引き継げる値なら `true`                                      |
| `request_id_header_max()`                   | 引き継げる長さの上限（200）                                  |

- 標準の `std.crypto.randomId32` を使わないのは、32bit しかないためです。約 7.7 万件で衝突確率が 50% に達します。
- 乱数は zero のランタイムが `/dev/urandom` から読みます。
  - 読めないときは 0 が返ります。4 つとも 0 なら `request_id_new` は `raise` します。
  - Windows では暗号学的な乱数ではありません。高精度タイマーの値を混ぜているだけです。

### X-Request-ID の引き継ぎ

上流（ロードバランサーや他のサービス）が付けた ID を、そのまま使います。

```zero
var id_storage: [200]u8 = [0_u8; 200]
let id_len: usize = check request_id_resolve(request, id_storage)
```

受け入れる値は次のとおりです。それ以外は捨てて、新しい ID を作ります。

- 長さは 1〜200 文字
- 文字は ASCII 英数字と `+` `/` `=` `-` `_` `@`
  - [Heroku](https://devcenter.heroku.com/articles/http-request-id) と [Rails](https://github.com/rails/rails/blob/main/actionpack/lib/action_dispatch/middleware/request_id.rb) が受け入れる文字の和集合です
- Rails のように不正な文字を削らないのは、別々の ID が削った結果同じ値になりうるためです

## zero 0.3.4 での制約

| 制約                                                                                                                                 | 対応                                                                                               |
| ------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------- |
| 依存パッケージのモジュールを `use` で読み込めない                                                                                    | ファイルをコピーして使う                                                                           |
| 同じパッケージ内のモジュールは名前空間なしで読み込まれる                                                                             | 公開名に `log_` 接頭辞を付けている                                                                 |
| enum を関数の引数にするとビルドできない（BLD004）                                                                                    | レベルを `u32` で表している                                                                        |
| `std.time.wallSeconds()` と `std.crypto.secureRandomU32()` は macOS 向けにビルドできない                                             | `linux-musl-x64` 向けではビルドできる                                                              |
| `raises` 付きの関数は `Span<u8>` を返せない                                                                                          | 書き込んだ長さを返している                                                                         |
| `rescue` の代わりの値は型を合わせる必要がある                                                                                        | `err 0_usize` のように型を付ける                                                                   |
| HTTP サーバーに必要な `net` は `darwin-arm64` だけが持つ                                                                             | Linux 向けの API サーバーはまだ作れない                                                            |
| `std.http` を含むと、Linux 向けビルドに C のクロスコンパイラ（zig）が要る                                                            | `tests/random-check.sh` の前提にしている                                                           |
| テストブロックは、配列の添字を使う関数を呼べない                                                                                     | `request_id_is_acceptable` はデモの出力で検証している                                              |
| `World` を関数の引数にできない                                                                                                       | 出力は `main` の中だけで行う                                                                       |
| `std.http.listen` を使うプログラムは実行ファイルにビルドできない                                                                     | サーバーは `zero run` でしか起動できず、コンテナイメージにもまだできない                           |
| HTTP のハンドラーは `World` を受け取らず、標準出力がそのままレスポンスになる                                                         | リクエストごとのログはまだ書けない。`examples/server` ではログ行をレスポンス本文に入れて見せている |
| `main` が `std.http.listen` を呼ぶと、`zero run` は `main` を実行しない                                                              | 起動時のログなど、`listen` の前の出力は表示されない                                                |
| サーバーの `zero run` は、`PATH` を探さずに `argv[0]` で自分自身を呼ぶ（[#447](https://github.com/vercel-labs/zerolang/issues/447)） | `examples/server/run.sh` は zero を絶対パスで起動する                                              |

## 開発

```sh
npm ci                   # lint のツールを入れる
lefthook install         # コミット前に lint が走るようにする（lefthook・actionlint・shellcheck が必要）
zero test                # レベル判定のテスト
./tests/smoke.sh         # デモの出力を期待値と比べる
./tests/random-check.sh  # 乱数での生成と引き継ぎを Linux 向けにビルドし、Docker で確かめる（zig と Docker が必要）
./examples/server/run.sh  # サンプルの API サーバーを 127.0.0.1 で起動する（macOS のみ）
./examples/cli/run.sh     # ジョブのログを書くサンプルの CLI を動かす（Linux のみ）
./tests/cli-example.sh    # サンプルの CLI の出力を確かめる（macOS では Linux 向けにビルドし、Docker で動かす。zig と Docker が必要）
```

## ライセンス

[MIT](../LICENSE)
