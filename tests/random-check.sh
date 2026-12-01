#!/usr/bin/env bash
# zero 0.3.4 は macOS 向けビルドで std.crypto.secureRandomU32 を扱えないため、linux-musl-x64 向けにビルドして Docker で動かす
# std.http を含むと Linux 向けビルドに C のクロスコンパイラが要る。zig が PATH にあれば zero が使う（ZERO_CC でも指定できる）
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
package_dir="$repo_root/tests/random-check"
binary="$package_dir/.zero/random-check"

# シンボリックリンクだと zero import が RGP006 で失敗するため、実ファイルをコピーする
cp "$repo_root/src/request_id.0" "$package_dir/src/request_id.0"
(cd "$package_dir" && zero import . > /dev/null && zero build --target linux-musl-x64 --out "$binary" > /dev/null)

output="$(docker run --rm --platform linux/amd64 -v "$package_dir/.zero:/work:ro" busybox:1.37 /work/random-check)"
uuid_v4='^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'

first="$(sed -n 1p <<< "$output")"
second="$(sed -n 2p <<< "$output")"
inherited="$(sed -n 3p <<< "$output")"
replaced="$(sed -n 4p <<< "$output")"

generated_ok=false
if [[ "$first" =~ $uuid_v4 && "$second" =~ $uuid_v4 && "$first" != "$second" ]]; then
    generated_ok=true
fi

if [[ "$generated_ok" == true && "$inherited" == "up-123" && "$replaced" =~ $uuid_v4 ]]; then
    echo "random check ok"
else
    printf 'random check failed\n%s\n' "$output" >&2
    exit 1
fi
