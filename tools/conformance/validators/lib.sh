# shellcheck shell=bash
# Shared by the install scripts: where the validators go, and a download
# that is checked against its pinned SHA-256 before anything reads it.
#
# Sourced, not run. Each install script sets -euo pipefail itself.
#
# Everything is installed under one prefix, $PDF_VALIDATORS (by default
# target/validators at the repository's root): the program itself in a
# directory of its own named with its version, and a wrapper of its name in
# $PDF_VALIDATORS/bin. Pdf.Testing's ExternalValidator looks there before
# the PATH, so a test finds a validator installed here without the PATH
# being touched. In GitHub Actions the bin directory is also added to the
# PATH of the steps that follow ($GITHUB_PATH).

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
prefix="${PDF_VALIDATORS:-$root/target/validators}"
mkdir -p "$prefix/bin" "$prefix/downloads"
prefix="$(cd "$prefix" && pwd)"

say() {
    printf '%s\n' "$*" >&2
}

die() {
    say "error: $*"
    exit 1
}

# The SHA-256 of a file, by whichever tool the machine has.
sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

# fetch <url> <sha256> <file name>: downloads into $prefix/downloads, unless
# a file of that name with that SHA-256 is already there, and fails without
# keeping it when the SHA-256 differs. Prints the path.
fetch() {
    local url="$1" expected="$2" name="$3"
    local path="$prefix/downloads/$name"
    if [ -f "$path" ] && [ "$(sha256 "$path")" = "$expected" ]; then
        printf '%s\n' "$path"
        return
    fi

    say "fetching $url"
    curl --fail --silent --show-error --location --retry 3 --output "$path.part" "$url"
    local actual
    actual="$(sha256 "$path.part")"
    if [ "$actual" != "$expected" ]; then
        rm -f "$path.part"
        die "$name has SHA-256 $actual, not the pinned $expected"
    fi

    mv "$path.part" "$path"
    printf '%s\n' "$path"
}

# A fresh, empty directory to unpack an archive into: whatever an archive
# holds is untrusted until the program in it is the one installed.
fresh() {
    rm -rf "$1"
    mkdir -p "$1"
}

# wrapper <name> <command...>: writes $prefix/bin/<name>, which runs the
# command with its own arguments after it.
wrapper() {
    local name="$1"
    shift
    {
        printf '#!/usr/bin/env bash\n'
        printf '# Written by tools/conformance/validators: runs the pinned %s.\n' "$name"
        printf 'exec'
        printf ' %q' "$@"
        printf ' "$@"\n'
    } >"$prefix/bin/$name"
    chmod +x "$prefix/bin/$name"
}

# Puts $prefix/bin on the PATH of the steps after this one, in GitHub Actions.
publish_path() {
    if [ -n "${GITHUB_PATH:-}" ]; then
        printf '%s\n' "$prefix/bin" >>"$GITHUB_PATH"
    fi
}

# platform: linux-x86_64, linux-aarch64, macos-arm64 or macos-x86_64.
platform() {
    local system machine
    system="$(uname -s)"
    machine="$(uname -m)"
    case "$system" in
        Linux) system=linux ;;
        Darwin) system=macos ;;
        *) die "no validator build for $system" ;;
    esac

    case "$machine" in
        x86_64 | amd64) machine=x86_64 ;;
        arm64 | aarch64) [ "$system" = macos ] && machine=arm64 || machine=aarch64 ;;
        *) die "no validator build for $machine" ;;
    esac

    printf '%s-%s\n' "$system" "$machine"
}

# Fails unless a Java of at least the given major version is on the PATH.
require_java() {
    command -v java >/dev/null 2>&1 || die "Java $1 or later is needed and none is on the PATH"
    local version
    version="$(java -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p' | head -n 1)"
    [ -n "$version" ] && [ "$version" -ge "$1" ] || die "Java $1 or later is needed; this is ${version:-unknown}"
}
