#!/usr/bin/env bash
# zero 0.3.4 は std.http.listen を実行ファイルにできず、zero run でしか起動できない
set -euo pipefail

example_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$example_dir/../.." && pwd)"

# 依存パッケージを use できず、シンボリックリンクも RGP006 になるため、毎回コピーして最新の実装を使う
cp "$repo_root/src/zero_structured_log.0" "$repo_root/src/request_id.0" "$example_dir/src/"
# zero run は argv[0] を execv に渡して自分自身を呼ぶ。execv は PATH を探さないため、名前だけで起動すると
# "zero listen: No such file or directory" で失敗する。絶対パスで起動して argv[0] も絶対パスにする
# https://github.com/vercel-labs/zerolang/issues/447 が直ったら、この回避策は外せる
zero_bin="$(command -v zero)"
if [[ "$zero_bin" != /* ]]; then
    echo "zero was not found on PATH as an executable file: $zero_bin" >&2
    exit 1
fi

cd "$example_dir"
"$zero_bin" import . > /dev/null
"$zero_bin" run
