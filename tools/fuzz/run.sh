#!/usr/bin/env bash
# run.sh <target> <duration> [<sable fuzz option>...]: fuzzes one @fuzz
# target for a bounded time, as the nightly fuzz job does (#4), and turns
# what fails into regression inputs.
#
#   tools/fuzz/run.sh CosParserTests.parseAnyBytes 10m
#
# `sable fuzz` keeps what it finds under target/fuzz/<target>/: corpus/,
# the inputs that reached new code, and crashes/, those that failed, each
# minimised (.min) with its report (.txt). Each failing input — its
# minimised form where there is one — is copied to
# target/fuzz-findings/fuzz/<target>/crash-<name>, which is where it goes in
# the repository: `sable test` runs every input under fuzz/<target>/ as the
# target's corpus test, so a crash committed there is a failing test until
# the bug is fixed, and a regression test after. Its report goes to
# target/fuzz-findings/reports/.
#
# Exits with 1 when an input failed. Fuzzing needs a clang with libFuzzer's
# runtime (CC, or clang on the PATH): Linux's has one; Apple's does not, and
# on macOS Homebrew's llvm does.
set -euo pipefail

[ $# -ge 2 ] || { echo "usage: run.sh <target> <duration> [<sable fuzz option>...]" >&2; exit 2; }
target="$1"
duration="$2"
shift 2

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"

set +e
sable fuzz "$target" --duration "$duration" "$@"
status=$?
set -e

crashes="target/fuzz/$target/crashes"
findings="target/fuzz-findings"
kept=0
if [ -d "$crashes" ]; then
    for input in "$crashes"/*; do
        [ -f "$input" ] || continue
        case "$input" in
            *.min | *.txt) continue ;;
        esac

        name="$(basename "$input")"
        mkdir -p "$findings/fuzz/$target" "$findings/reports/$target"
        if [ -f "$input.min" ]; then
            cp "$input.min" "$findings/fuzz/$target/$name"
        else
            cp "$input" "$findings/fuzz/$target/$name"
        fi

        [ -f "$input.txt" ] && cp "$input.txt" "$findings/reports/$target/$name.txt"
        kept=$((kept + 1))
    done
fi

if [ -f "target/fuzz/$target/summary.txt" ]; then
    cat "target/fuzz/$target/summary.txt"
fi

if [ "$kept" -gt 0 ]; then
    echo "$target: $kept failing inputs, kept as $findings/fuzz/$target/ — commit them as fuzz/$target/" >&2
    exit 1
fi

# A failure sable fuzz reported that left no input (the build, the
# toolchain) is a failure too.
exit "$status"
