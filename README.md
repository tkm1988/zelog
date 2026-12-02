# zero-structured-log

[![CI](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml/badge.svg)](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml)

English | [日本語](docs/README.ja.md) | [简体中文](docs/README.zh-CN.md) | [Español](docs/README.es.md)

> [!CAUTION]
> zero-structured-log cannot write logs from an HTTP server yet, because of limitations in zero 0.3.4.
> The logger and request ID helpers work, but a server has no place to write the log lines.
> zero-structured-log works today in programs other than servers, such as command-line tools for Linux ([examples/cli](examples/cli)).
> Builds for macOS cannot use the clock or random numbers.
> zero-structured-log will add server support when zero makes it possible.
> zero itself is experimental and not ready for production. See [Limitations in zero 0.3.4](#limitations-in-zero-034).

A structured logger and request ID helpers for [zerolang](https://github.com/vercel-labs/zerolang).
It writes one JSON object per line (JSON Lines), with any number of fields and a timestamp.

The standard `std.log` can write only one key and value per line.
zero-structured-log lets you put a request ID, a status code, a duration, and more on a single line.

## Example output

<!-- prettier-ignore -->
```json
{"time":1764460800,"level":"info","msg":"request done","request_id":"abc","status":200}
```

## Usage

Copy `src/zero_structured_log.0` into the `src/` directory of your package and import it with `use zero_structured_log`.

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

- Each function returns the position after what it wrote. Pass that position to the next function.
- When the buffer is too small, the function raises an error.
- To filter by level, use `log_enabled(minimum, level)`.

## API

| Function                                                    | Description                                                 |
| ----------------------------------------------------------- | ----------------------------------------------------------- |
| `log_open(buffer, level, unix_seconds, message)`            | Opens the JSON object and writes `time`, `level`, and `msg` |
| `log_str(buffer, offset, key, value)`                       | Adds a string field                                         |
| `log_int(buffer, offset, key, value)`                       | Adds an integer (`i64`) field                               |
| `log_close(buffer, offset)`                                 | Closes the JSON object and adds a newline                   |
| `log_debug()` / `log_info()` / `log_warn()` / `log_error()` | Level values                                                |
| `log_enabled(minimum, level)`                               | Returns `true` if `level` is at or above `minimum`          |

## Request IDs

`src/request_id.0` creates request IDs as UUID v4 (128 bits).
It does not depend on the logger, so you can copy only the file you need.

```zero
use zero_structured_log
use request_id

var id_storage: [36]u8 = [0_u8; 36]
let id_len: usize = check request_id_new(id_storage)
at = check log_str(storage, at, "request_id", id_storage[..id_len])
```

| Function                                    | Description                                                                       |
| ------------------------------------------- | --------------------------------------------------------------------------------- |
| `request_id_new(buffer)`                    | Writes a UUID v4 from the OS random source and returns its length (36)            |
| `request_id_format(buffer, w0, w1, w2, w3)` | Writes a UUID v4 from four `u32` values                                           |
| `request_id_len()`                          | Length of a UUID (36)                                                             |
| `request_id_from_request(request, buffer)`  | Writes an acceptable `X-Request-ID` and returns its length, or 0 if there is none |
| `request_id_resolve(request, buffer)`       | Reuses `X-Request-ID` if acceptable, otherwise creates a UUID v4                  |
| `request_id_is_acceptable(value)`           | Returns `true` if the value can be reused                                         |
| `request_id_header_max()`                   | Maximum length that can be reused (200)                                           |

- zero-structured-log does not use the standard `std.crypto.randomId32` because it has only 32 bits. With 32 bits, the chance of a collision reaches 50% at about 77,000 IDs.
- The zero runtime reads random numbers from `/dev/urandom`.
  - If it cannot read them, it returns 0. If all four values are 0, `request_id_new` raises an error.
  - On Windows, the random numbers are not cryptographically secure. The runtime only mixes high-resolution timer values.

### Reusing X-Request-ID

zero-structured-log reuses an ID set by an upstream load balancer or service as is.

```zero
var id_storage: [200]u8 = [0_u8; 200]
let id_len: usize = check request_id_resolve(request, id_storage)
```

zero-structured-log accepts the following values. It drops any other value and creates a new ID.

- Length: 1 to 200 characters
- Characters: ASCII letters, digits, and `+` `/` `=` `-` `_` `@`
  - This is the union of the characters accepted by [Heroku](https://devcenter.heroku.com/articles/http-request-id) and [Rails](https://github.com/rails/rails/blob/main/actionpack/lib/action_dispatch/middleware/request_id.rb).
- Unlike Rails, zero-structured-log does not strip invalid characters. Stripping could turn different IDs into the same value.

## Limitations in zero 0.3.4

| Limitation                                                                                                                                   | How zero-structured-log handles it                                                                                                    |
| -------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| `use` cannot import modules from a dependency package                                                                                        | Copy the files into your package                                                                                                      |
| Modules in the same package are imported without a namespace                                                                                 | Public names have a `log_` prefix                                                                                                     |
| A build fails when an enum is a function parameter (BLD004)                                                                                  | Levels are `u32` values                                                                                                               |
| `std.time.wallSeconds()` and `std.crypto.secureRandomU32()` cannot be built for macOS                                                        | They can be built for `linux-musl-x64`                                                                                                |
| A function with `raises` cannot return `Span<u8>`                                                                                            | Functions return the number of bytes written                                                                                          |
| The fallback value of `rescue` must have a matching type                                                                                     | Write a typed literal such as `err 0_usize`                                                                                           |
| Only `darwin-arm64` has the `net` capability that an HTTP server needs                                                                       | API servers for Linux cannot be built yet                                                                                             |
| Code that uses `std.http` needs a C cross compiler (zig) to build for Linux                                                                  | `tests/random-check.sh` requires it                                                                                                   |
| Test blocks cannot call functions that index into arrays                                                                                     | `request_id_is_acceptable` is checked through the demo output                                                                         |
| `World` cannot be a function parameter                                                                                                       | Output happens only inside `main`                                                                                                     |
| A program that uses `std.http.listen` cannot be built into an executable                                                                     | Servers start only with `zero run`, so they cannot be packaged into a container image yet                                             |
| An HTTP handler does not receive `World`, and its standard output becomes the response                                                       | zero-structured-log cannot write a log line for each request yet. `examples/server` returns the log line in the response body instead |
| `zero run` does not run `main` when `main` calls `std.http.listen`                                                                           | Output written before `listen`, such as a startup log, never appears                                                                  |
| `zero run` for a server calls itself through `argv[0]` without searching `PATH` ([#447](https://github.com/vercel-labs/zerolang/issues/447)) | `examples/server/run.sh` starts zero with its absolute path                                                                           |

## Development

```sh
npm ci                   # Installs the linters
lefthook install         # Runs the linters before each commit (needs lefthook, actionlint, and shellcheck)
zero test                # Tests for level checks
./tests/smoke.sh         # Compares the demo output with the expected output
./tests/random-check.sh  # Builds random ID creation and X-Request-ID reuse for Linux and runs them in Docker (needs zig and Docker)
./examples/server/run.sh  # Starts the sample API server on 127.0.0.1 (macOS only)
./examples/cli/run.sh     # Runs the sample CLI that writes job logs (Linux only)
./tests/cli-example.sh    # Checks the sample CLI output (on macOS, builds for Linux and runs it in Docker; needs zig and Docker)
```

## License

[MIT](LICENSE)
