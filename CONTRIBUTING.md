# Contributing to zero-structured-log

Bug reports, ideas, and pull requests are welcome.
Before you open a pull request, run the tests and lints below.

## Report a security problem privately

Do not open a public issue for a security problem.
Follow [SECURITY.md](SECURITY.md) instead.

## Set up

All tools are pinned in [`mise.toml`](mise.toml): zero 0.3.4, Node.js, lefthook, actionlint, and shellcheck.

```sh
mise install      # Installs the pinned tools
npm ci            # Installs the linters from package.json
lefthook install  # Runs the linters before each commit
```

## Run the tests

| Command                   | What it checks                                                                                                          | Required              |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------- | --------------------- |
| `zero test`               | Test blocks in the source files                                                                                         | Yes                   |
| `./tests/smoke.sh`        | The demo output (`zero run`) matches `tests/expected.txt`                                                               | Yes                   |
| `./tests/random-check.sh` | Random ID creation and `X-Request-ID` reuse, built for `linux-musl-x64` and run in Docker                               | Optional              |
| `./tests/cli-example.sh`  | `examples/cli` writes JSON Lines with a real time and a UUID v4 job ID. On macOS it builds for Linux and runs in Docker | Optional (CI runs it) |

- If you change the demo output on purpose, update `tests/expected.txt` in the same commit.
- `./tests/random-check.sh` needs zig and Docker. CI does not run it.

## Lints

lefthook runs these lints on staged files before each commit.
CI runs the same jobs on all tracked files.

| Lint         | Files                               |
| ------------ | ----------------------------------- |
| secretlint   | All files                           |
| textlint     | `README.md` and `docs/README.ja.md` |
| zhlint       | `docs/README.zh-CN.md`              |
| actionlint   | `.github/workflows/*.yml`           |
| markdownlint | `*.md`                              |
| Prettier     | `*.md`                              |
| cspell       | All files                           |
| shellcheck   | `*.sh`                              |

To run them on every file, use `lefthook run pre-commit --all-files`.

## Keep the four READMEs in sync

The README exists in four languages:

- [`README.md`](README.md) (English)
- [`docs/README.ja.md`](docs/README.ja.md) (Japanese)
- [`docs/README.zh-CN.md`](docs/README.zh-CN.md) (Simplified Chinese)
- [`docs/README.es.md`](docs/README.es.md) (Spanish)

When you change one, change the others too.
If you cannot write a language, say in the pull request that the translation is needed.

## Know the zero 0.3.4 limitations

zero 0.3.4 shapes much of the design.
See [Limitations in zero 0.3.4](README.md#limitations-in-zero-034) in the README before you change the API.

## Commits

- Keep one logical change per commit.
  For example, do not mix a feature, a refactor, and a dependency update.
- Keep the tests passing at every commit.
- In the commit message body, explain why you made the change.
- You may write commit messages in English.
