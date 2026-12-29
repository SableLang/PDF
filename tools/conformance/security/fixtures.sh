#!/usr/bin/env bash
# Writes tests/data/security/qpdf-*.pdf: the document of the fixtures beside
# them, encrypted by qpdf at every revision of the standard security handler
# (#15). Install qpdf first, with ../validators/qpdf.sh.
#
# qpdf takes its keys, salts and vectors at random, so each run writes other
# files: the known values of tests/DocumentSecurityTests.sb are those of the files
# committed, and are taken again with steps.py after a run.
#
# qpdf's build for macOS has no RC4 or MD5 of its own ("unable to load openssl
# legacy provider"): OPENSSL_MODULES names the ossl-modules directory of an
# installed OpenSSL that has them.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
qpdf="${PDF_VALIDATORS:-$root/target/validators}/bin/qpdf"
data="$root/tests/data/security"
plain="$(mktemp -d)"
trap 'rm -rf "$plain"' EXIT

# The document has no /Resources, of which qpdf warns.
"$qpdf" --warning-exit-0 --no-warn --password=owner --decrypt --static-id "$data/r2.pdf" "$plain/plain.pdf"

# encrypt <name> <what qpdf is asked after the passwords...>
encrypt() {
    local name="$1"
    shift
    "$qpdf" --warning-exit-0 --no-warn --allow-weak-crypto --static-id --encrypt user owner "$@" -- "$plain/plain.pdf" "$data/qpdf-$name.pdf"
}

encrypt r2 40 --modify=n
encrypt r3 128 --use-aes=n --print=none
encrypt r4-rc4 128 --use-aes=n --force-V4 --annotate=n
encrypt r4-aes 128 --use-aes=y --assemble=n
encrypt r5 256 --force-R5 --form=n
encrypt r6 256 --extract=n
encrypt r6-clear 256 --cleartext-metadata
