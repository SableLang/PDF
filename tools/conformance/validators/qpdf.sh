#!/usr/bin/env bash
# Installs qpdf 12.4.2, the judge of a file's structure: `qpdf --check`
# reads the cross-reference sections, every object and every stream, and
# says what is wrong (#4). It is only ever a judge, never a dependency.
#
# The release's own binaries for Linux and macOS, each pinned by the SHA-256
# its release lists in qpdf-12.4.2.sha256 (signed by the maintainer).
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

version=12.4.2
platform="$(platform)"
case "$platform" in
    linux-x86_64) sum=db367d897829f22c4198ce1094143c9d467bd6ee7dfabc44ba6f02056b24f8b1 ;;
    linux-aarch64) sum=8fd9d009eb0838398180a603f2cf76531e5c68a4ecc8847598e0a1ccb1d3b600 ;;
    macos-arm64) sum=62e46987a30ea167cbc530ccb22690aec3d8c812ed09979a941bcee92e504b79 ;;
    macos-x86_64) sum=dd3b01f4414d198529bb0f13bba59c2f016a328bb3506695087a96fb80fc1481 ;;
esac

name="qpdf-$version-bin-$platform.zip"
archive="$(fetch "https://github.com/qpdf/qpdf/releases/download/v$version/$name" "$sum" "$name")"
home="$prefix/qpdf-$version"
fresh "$home"
unzip -q "$archive" -d "$home"
program="$(find "$home" -type f -path '*/bin/qpdf' | head -n 1)"
[ -n "$program" ] || die "$name has no bin/qpdf"
wrapper qpdf "$program"
publish_path
"$prefix/bin/qpdf" --version | head -n 1
