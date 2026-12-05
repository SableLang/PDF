#!/usr/bin/env bash
# Builds MuPDF 1.28.7's mutool, the second renderer: `mutool draw` renders a
# golden document's PDF, to be compared with what our own raster back end
# drew within a tolerance — the one check that the file looks like what the
# layout meant (#4, #34).
#
# MuPDF over Poppler's pdftoppm because its source carries every library it
# needs, so the pinned release builds the same on Linux and macOS with only
# a C compiler and make, where Poppler needs its dependencies from the
# system at whatever version the system has. The source archive is pinned
# by its SHA-256 and built without X11, OpenGL or a viewer. It takes a few
# minutes; the conformance workflow caches $PDF_VALIDATORS/mutool-<version>.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

version=1.28.7
sum=4052527c5064dc15033f8c2d842665afd409be520c9f52945ef703e5dec9d3ea
home="$prefix/mutool-$version"

if [ ! -x "$home/mutool" ]; then
    name="mupdf-$version-source.tar.gz"
    archive="$(fetch "https://casper.mupdf.com/downloads/archive/$name" "$sum" "$name")"
    build="$prefix/mupdf-$version-build"
    fresh "$build"
    tar -xzf "$archive" -C "$build"
    source_dir="$build/mupdf-$version-source"
    [ -f "$source_dir/Makefile" ] || die "$name has no Makefile"
    jobs="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"
    make -C "$source_dir" -j "$jobs" build=release HAVE_X11=no HAVE_GLUT=no HAVE_CURL=no \
        USE_TESSERACT=no tools >&2
    fresh "$home"
    cp "$source_dir/build/release/mutool" "$home/mutool"
    rm -rf "$build"
fi

wrapper mutool "$home/mutool"
publish_path
"$prefix/bin/mutool" -v 2>&1 | head -n 1
