#!/usr/bin/env bash
# zero 0.3.4 は macOS 向けに時刻と乱数を組み込めないため、Linux でだけ動く
set -euo pipefail

if [[ "$(uname -s)" != "Linux" ]]; then
    echo "examples/cli runs only on Linux with zero 0.3.4. On macOS, use tests/cli-example.sh (needs zig and Docker)." >&2
    exit 1
fi

example_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$example_dir/../.." && pwd)"

# 依存パッケージを use できず、シンボリックリンクも RGP006 になるため、毎回コピーして最新の実装を使う
cp "$repo_root/src/zero_structured_log.0" "$repo_root/src/request_id.0" "$example_dir/src/"
cd "$example_dir"
zero import . > /dev/null
zero run
