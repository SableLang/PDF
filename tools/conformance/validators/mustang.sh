#!/usr/bin/env bash
# Installs Mustang 2.26.0's command line, the ZUGFeRD / Factur-X validator:
# `mustang --action validate --source invoice.pdf` checks the PDF/A-3 file
# and the XML invoice inside it, for the invoice example (#4, #57).
#
# The release's jar, pinned by its SHA-256. It is Java: 17 or later.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

version=2.26.0
sum=42d7868cb68264874a7b8cab4c3587b03b23ccc7cd72373da917f66758bb9736
require_java 17

name="Mustang-CLI-$version.jar"
jar="$(fetch "https://github.com/ZUGFeRD/mustangproject/releases/download/core-$version/$name" "$sum" "$name")"
home="$prefix/mustang-$version"
fresh "$home"
cp "$jar" "$home/$name"
# --no-notices: no banner before the report, which is XML.
wrapper mustang java -Xmx1g -jar "$home/$name" --no-notices
publish_path
"$prefix/bin/mustang" --help 2>&1 | head -n 2 || true
