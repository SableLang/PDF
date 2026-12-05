#!/usr/bin/env bash
# Installs every validator: qpdf, veraPDF, Mustang and mutool, each at the
# version its script pins. What each is and why is in ../README.md.
set -euo pipefail
here="$(dirname "${BASH_SOURCE[0]}")"
for validator in qpdf verapdf mustang mutool; do
    "$here/$validator.sh"
done
