#!/usr/bin/env bash
# run.sh <validator> <directory> [<argument>...]: runs an installed validator
# over every PDF under a directory, as the tests run it over each file they
# write, and leaves a report, <file>.failed.txt, beside each file it rejects
# (the same report Pdf.Testing's ValidatorReport leaves, which summary.py
# collects). Exits with 1 if it rejected any.
#
#   run.sh qpdf target/conformance/qpdf --check
#   run.sh verapdf target/conformance/pdfa-2b --flavour 2b --format json
#   run.sh mustang target/conformance/invoices --action validate --source
#
# The file's path goes last, after the arguments. A file is passed when the
# validator exits with 0: qpdf exits with 2 for errors and 3 for warnings,
# veraPDF with 1 for a file that does not conform, Mustang with 255.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[ $# -ge 2 ] || die "usage: run.sh <validator> <directory> [<argument>...]"
validator="$1"
directory="$2"
shift 2
[ -d "$directory" ] || die "$directory is not a directory"

command="$prefix/bin/$validator"
[ -x "$command" ] || command="$(command -v "$validator" || true)"
[ -n "$command" ] || die "$validator is not installed: tools/conformance/validators/$validator.sh installs it"

checked=0
rejected=0
while IFS= read -r -d '' file; do
    checked=$((checked + 1))
    report="$file.failed.txt"
    rm -f "$report"
    set +e
    output="$("$command" "$@" "$file" 2>&1)"
    status=$?
    set -e
    if [ "$status" -ne 0 ]; then
        rejected=$((rejected + 1))
        printf '%s rejects %s (exit %d)\n$ %s %s %s\n%s\n' "$validator" "$file" "$status" "$validator" "$*" "$file" "$output" >"$report"
        say "rejected: $file"
    fi
done < <(find "$directory" -type f -name '*.pdf' -print0 | sort -z)

say "$validator: $checked files, $rejected rejected"
[ "$rejected" -eq 0 ]
