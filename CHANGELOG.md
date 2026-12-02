# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- Renamed the project from zelog to zero-structured-log to avoid confusion with an existing product name.
  - Copy `src/zero_structured_log.0` instead of `src/zelog.0`, and import it with `use zero_structured_log` instead of `use zelog`.

### Added

- Sample API server in `examples/server` that uses the logger and `X-Request-ID` inside an HTTP handler.
  - It runs only on macOS with `zero run`, and returns the log line in the response body because a handler cannot write output.
- Sample CLI in `examples/cli` that writes job logs with a real time and a UUID v4 job ID.
  - It runs only on Linux. `tests/cli-example.sh` checks its output in CI.
- A caution at the top of the README that the logger cannot write logs from an HTTP server yet.
- More zero 0.3.4 limitations in the README, found while building the sample server.

## [0.1.0] - 2026-12-01

### Added

- Structured JSON Lines logger in `src/zelog.0` that writes any number of fields on one line, with `time`, `level`, and `msg`.
  - `log_open`, `log_str`, `log_int`, and `log_close` append to a caller-provided buffer and return the next offset.
  - They raise an error when the buffer is too small.
  - Keys and string values are escaped as JSON strings.
- Log levels as `u32` values: `log_debug`, `log_info`, `log_warn`, and `log_error`.
- `log_enabled(minimum, level)` for level filtering, and `log_level_name(level)` for the level name.
- Request ID helpers in `src/request_id.0`, independent of the logger.
  - `request_id_new` writes a 128-bit UUID v4 from the OS random source, and raises an error if the runtime returns only zeros.
  - `request_id_format` writes a UUID v4 from four `u32` values, and `request_id_len` returns its length (36).
- Reuse of an upstream `X-Request-ID` header with `request_id_from_request` and `request_id_resolve`.
  - `request_id_is_acceptable` accepts 1 to 200 characters of ASCII letters, digits, and `+` `/` `=` `-` `_` `@`.
  - `request_id_header_max` returns the maximum length (200).
  - A value with any other character is dropped as a whole, not stripped, and `request_id_resolve` creates a new ID instead.
- README in English, Japanese, Simplified Chinese, and Spanish, including the limitations of zero 0.3.4.
- Security policy in `SECURITY.md`.
- CI that runs the tests and the same linters as the pre-commit hook.

[unreleased]: https://github.com/tkm1988/zero-structured-log/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/tkm1988/zero-structured-log/releases/tag/v0.1.0
