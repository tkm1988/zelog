# zero-structured-log

[![CI](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml/badge.svg)](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml)

[English](../README.md) | [日本語](README.ja.md) | 简体中文 | [Español](README.es.md)

> [!CAUTION]
> 由于 zero 0.3.4 的限制，目前还无法从 HTTP 服务器输出日志。
> 日志库和请求 ID 工具可以正常工作，但服务器没有可以输出日志行的地方。
> 在面向 Linux 的命令行工具等非服务器程序中，现在就可以使用（[examples/cli](../examples/cli)）。
> 面向 macOS 的构建无法使用时钟和随机数。
> 一旦 zero 支持，zero-structured-log 就会适配服务器。
> zero 本身也处于实验阶段，不适合用于生产环境。详见 [zero 0.3.4 的限制](#zero-034-的限制)。

面向 [zerolang](https://github.com/vercel-labs/zerolang) 的结构化日志库，并附带请求 ID 工具。
每行输出一个 JSON 对象（JSON Lines），可以包含多个字段和时间戳。

标准库的 `std.log` 每行只能写入一个键和值。
使用 zero-structured-log，可以把请求 ID、状态码、耗时等信息写在同一行中。

## 输出示例

<!-- prettier-ignore -->
```json
{"time":1764460800,"level":"info","msg":"request done","request_id":"abc","status":200}
```

## 用法

将 `src/zero_structured_log.0` 复制到你的包的 `src/` 目录中，然后用 `use zero_structured_log` 导入。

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

- 每个函数都会返回写入后的位置。请把这个位置传给下一个函数。
- 缓冲区不足时，函数会抛出错误（`raise`）。
- 如需按级别过滤输出，请使用 `log_enabled(minimum, level)`。

## API

| 函数                                                        | 说明                                                |
| ----------------------------------------------------------- | --------------------------------------------------- |
| `log_open(buffer, level, unix_seconds, message)`            | 开始一个 JSON 对象，并写入 `time`、`level` 和 `msg` |
| `log_str(buffer, offset, key, value)`                       | 添加字符串字段                                      |
| `log_int(buffer, offset, key, value)`                       | 添加整数（`i64`）字段                               |
| `log_close(buffer, offset)`                                 | 结束 JSON 对象并添加换行符                          |
| `log_debug()` / `log_info()` / `log_warn()` / `log_error()` | 日志级别的值                                        |
| `log_enabled(minimum, level)`                               | 如果 `level` 不低于 `minimum`，返回 `true`          |

## 请求 ID

`src/request_id.0` 以 UUID v4（128 位）的形式生成请求 ID。
它不依赖日志库，因此可以只复制需要的文件。

```zero
use zero_structured_log
use request_id

var id_storage: [36]u8 = [0_u8; 36]
let id_len: usize = check request_id_new(id_storage)
at = check log_str(storage, at, "request_id", id_storage[..id_len])
```

| 函数                                        | 说明                                                     |
| ------------------------------------------- | -------------------------------------------------------- |
| `request_id_new(buffer)`                    | 使用操作系统的随机数写入 UUID v4，并返回长度（36）       |
| `request_id_format(buffer, w0, w1, w2, w3)` | 根据 4 个 `u32` 值写入 UUID v4                           |
| `request_id_len()`                          | UUID 的长度（36）                                        |
| `request_id_from_request(request, buffer)`  | 写入可接受的 `X-Request-ID` 并返回长度；如果没有则返回 0 |
| `request_id_resolve(request, buffer)`       | 沿用可接受的 `X-Request-ID`，否则生成 UUID v4            |
| `request_id_is_acceptable(value)`           | 如果该值可以沿用，返回 `true`                            |
| `request_id_header_max()`                   | 可沿用的最大长度（200）                                  |

- zero-structured-log 没有使用标准库的 `std.crypto.randomId32`，因为它只有 32 位。只有 32 位时，大约生成 7.7 万个 ID 后，冲突概率就会达到 50%。
- 随机数由 zero 运行时从 `/dev/urandom` 读取。
  - 读取失败时会返回 0。如果 4 个值都是 0，`request_id_new` 会抛出错误。
  - 在 Windows 上，随机数不具备密码学安全性。运行时只是混合了高精度计时器的值。

### 沿用 X-Request-ID

zero-structured-log 会直接沿用上游负载均衡器或其他服务设置的 ID。

```zero
var id_storage: [200]u8 = [0_u8; 200]
let id_len: usize = check request_id_resolve(request, id_storage)
```

zero-structured-log 接受符合以下条件的值。其他值会被丢弃，并生成新的 ID。

- 长度：1 到 200 个字符
- 字符：ASCII 字母、数字，以及 `+` `/` `=` `-` `_` `@`
  - 这是 [Heroku](https://devcenter.heroku.com/articles/http-request-id) 和 [Rails](https://github.com/rails/rails/blob/main/actionpack/lib/action_dispatch/middleware/request_id.rb) 所接受字符的并集。
- 与 Rails 不同，zero-structured-log 不会删除非法字符。因为删除后，不同的 ID 可能会变成相同的值。

## zero 0.3.4 的限制

| 限制                                                                                                                       | zero-structured-log 的应对方式                                         |
| -------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| `use` 无法导入依赖包中的模块                                                                                               | 将文件复制到你的包中使用                                               |
| 同一个包内的模块在导入时没有命名空间                                                                                       | 公开的名称带有 `log_` 前缀                                             |
| 将 enum 作为函数参数时无法构建（BLD004）                                                                                   | 用 `u32` 值表示日志级别                                                |
| `std.time.wallSeconds()` 和 `std.crypto.secureRandomU32()` 无法为 macOS 构建                                               | 可以为 `linux-musl-x64` 构建                                           |
| 带 `raises` 的函数无法返回 `Span<u8>`                                                                                      | 函数返回写入的字节数                                                   |
| `rescue` 的备用值必须类型一致                                                                                              | 使用带类型的字面量，例如 `err 0_usize`                                 |
| 只有 `darwin-arm64` 具备 HTTP 服务器所需的 `net` 能力                                                                      | 目前还无法构建面向 Linux 的 API 服务器                                 |
| 使用 `std.http` 的代码在为 Linux 构建时需要 C 交叉编译器（zig）                                                            | `tests/random-check.sh` 以此为前提                                     |
| 测试块无法调用使用数组下标的函数                                                                                           | `request_id_is_acceptable` 通过演示程序的输出进行验证                  |
| `World` 不能作为函数参数                                                                                                   | 只在 `main` 中输出                                                     |
| 使用 `std.http.listen` 的程序无法构建为可执行文件                                                                          | 服务器只能用 `zero run` 启动，目前也无法打包成容器镜像                 |
| HTTP 处理函数不接收 `World`，其标准输出会直接成为响应                                                                      | 目前无法为每个请求写日志。`examples/server` 改为把日志行放在响应正文中 |
| 当 `main` 调用 `std.http.listen` 时，`zero run` 不会执行 `main`                                                            | `listen` 之前的输出（例如启动日志）不会显示                            |
| 服务器的 `zero run` 通过 `argv[0]` 调用自身，且不搜索 `PATH`（[#447](https://github.com/vercel-labs/zerolang/issues/447)） | `examples/server/run.sh` 使用绝对路径启动 zero                         |

## 开发

```sh
npm ci                   # 安装 lint 工具
lefthook install         # 在每次提交前运行 lint（需要 lefthook、actionlint 和 shellcheck）
zero test                # 日志级别判断的测试
./tests/smoke.sh         # 将演示程序的输出与预期结果比较
./tests/random-check.sh  # 为 Linux 构建随机 ID 生成和 X-Request-ID 沿用，并在 Docker 中运行（需要 zig 和 Docker）
./examples/server/run.sh  # 在 127.0.0.1 上启动示例 API 服务器（仅限 macOS）
./examples/cli/run.sh     # 运行写入作业日志的示例 CLI（仅限 Linux）
./tests/cli-example.sh    # 检查示例 CLI 的输出（在 macOS 上为 Linux 构建并在 Docker 中运行，需要 zig 和 Docker）
```

## 许可证

[MIT](../LICENSE)
