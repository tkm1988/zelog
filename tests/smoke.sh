#!/usr/bin/env bash
# zero 0.3.4 のテストブロックは配列リテラルを扱えないため、バッファを使う API はデモの出力で検証する
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
actual="$(cd "$repo_root" && zero run)"
expected="$(cat "$repo_root/tests/expected.txt")"

if [[ "$actual" == "$expected" ]]; then
    echo "smoke ok"
else
    printf 'smoke failed\n--- expected\n%s\n--- actual\n%s\n' "$expected" "$actual" >&2
    exit 1
fi
