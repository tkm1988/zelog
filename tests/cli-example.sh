#!/usr/bin/env bash
# examples/cli が実際の時刻と UUID v4 の job_id を持つ JSON Lines を書くことを確かめる
# zero 0.3.4 は macOS 向けに時刻と乱数を組み込めないため、macOS では linux-musl-x64 向けにビルドして Docker で動かす（zig と Docker が必要）
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
example_dir="$repo_root/examples/cli"

if [[ "$(uname -s)" == "Linux" ]]; then
    output="$("$example_dir/run.sh")"
else
    cp "$repo_root/src/zero_structured_log.0" "$repo_root/src/request_id.0" "$example_dir/src/"
    (cd "$example_dir" && zero import . > /dev/null && zero build --target linux-musl-x64 --out .zero/cli-example > /dev/null)
    output="$(docker run --rm --platform linux/amd64 -v "$example_dir/.zero:/work:ro" busybox:1.37 /work/cli-example)"
fi

uuid='[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}'
# 2023-11-14 以降の Unix 秒。時刻を 0 や固定値で書いていないことを見る
time='1[7-9][0-9]{8}'
line_pattern() {
    printf '^\\{"time":%s,"level":"info","msg":"%s","job_id":"(%s)"%s\\}$' "$time" "$1" "$uuid" "$2"
}

expected_patterns=(
    "$(line_pattern "job started" "")"
    "$(line_pattern "item processed" ',"item":1')"
    "$(line_pattern "item processed" ',"item":2')"
    "$(line_pattern "item processed" ',"item":3')"
    "$(line_pattern "job done" ',"items":3')"
)

# macOS 標準の bash 3.2 には mapfile がない
lines=()
while IFS= read -r line; do
    lines+=("$line")
done <<< "$output"
fail() {
    printf 'cli example check failed: %s\n%s\n' "$1" "$output" >&2
    exit 1
}

# debug の行は MINIMUM_LEVEL で落ちるので、info の 5 行だけが出る
[[ "${#lines[@]}" -eq "${#expected_patterns[@]}" ]] || fail "expected ${#expected_patterns[@]} lines, got ${#lines[@]}"

job_id=""
for index in "${!expected_patterns[@]}"; do
    [[ "${lines[$index]}" =~ ${expected_patterns[$index]} ]] || fail "line $((index + 1)) does not match"
    if [[ -z "$job_id" ]]; then
        job_id="${BASH_REMATCH[1]}"
    fi
    [[ "${BASH_REMATCH[1]}" == "$job_id" ]] || fail "job_id changed on line $((index + 1))"
done

echo "cli example ok"
