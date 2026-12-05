#!/usr/bin/env bash
# Installs veraPDF 1.30.4 (the greenfield build), the PDF Association's
# reference validator for PDF/A (ISO 19005) and PDF/UA (ISO 14289): every
# file a conformance test writes is validated with the profile of its
# flavour, `--flavour 2b` ... `--flavour ua1` (#4, #25, #26).
#
# The release's IzPack installer, pinned by its SHA-256, run unattended with
# only the command-line scripts. It is Java: 11 or later.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

version=1.30.4
sum=04415ef3f149526a3048b9889723e81320ddf013bd891bcc7f0f297f3eadcc23
require_java 11

name="verapdf-greenfield-$version-installer.zip"
archive="$(fetch "https://software.verapdf.org/releases/${version%.*}/$name" "$sum" "$name")"
unpacked="$prefix/verapdf-$version-installer"
fresh "$unpacked"
unzip -q "$archive" -d "$unpacked"
installer="$(find "$unpacked" -name "verapdf-izpack-installer-$version.jar" | head -n 1)"
[ -n "$installer" ] || die "$name has no installer jar"

home="$prefix/verapdf-$version"
rm -rf "$home"
# The panels and packs of the installer (resources/panelsOrder, packs.info):
# its two packs, the GUI's jar (which the command line runs too) and the
# command-line scripts.
cat >"$unpacked/auto-install.xml" <<XML
<?xml version="1.0" encoding="UTF-8" standalone="no"?>
<AutomatedInstallation langpack="eng">
    <com.izforge.izpack.panels.htmlhello.HTMLHelloPanel id="welcome"/>
    <com.izforge.izpack.panels.target.TargetPanel id="install_dir">
        <installpath>$home</installpath>
    </com.izforge.izpack.panels.target.TargetPanel>
    <com.izforge.izpack.panels.packs.PacksPanel id="sdk_pack_select">
        <pack index="0" name="veraPDF GUI" selected="true"/>
        <pack index="1" name="veraPDF CLI" selected="true"/>
    </com.izforge.izpack.panels.packs.PacksPanel>
    <com.izforge.izpack.panels.install.InstallPanel id="install"/>
    <com.izforge.izpack.panels.finish.FinishPanel id="finish"/>
</AutomatedInstallation>
XML
java -jar "$installer" "$unpacked/auto-install.xml" >&2
[ -x "$home/verapdf" ] || die "the installer left no $home/verapdf"
rm -rf "$unpacked"
wrapper verapdf "$home/verapdf"
publish_path
"$prefix/bin/verapdf" --version | head -n 3
