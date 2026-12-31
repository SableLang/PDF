#!/usr/bin/env python3
"""Make tests/data/scripts/PdfTestScripts.ttf, the test font of scripts that reorder.

It has the few letters of Devanagari, Bengali, Tamil, Khmer and Myanmar that
tests/ParagraphTests.sb writes, each a rectangle of a width of its own, drawn
here and nobody else's. It has no GSUB and no GPOS: what moves a sign before the
letter it follows is the shaper's own work, so a glyph out of place is the
shaper of its script not having been used. HarfBuzz orders them alike:

    hb-shape --no-positions --no-clusters --no-glyph-names FONT TEXT

    python3 -I tools/conformance/text/script_font.py [--out DIR]

Nothing but Python 3's standard library, and the same bytes each time.
"""

import argparse
import os
import struct

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
FAMILY = "Pdf Test Scripts"
UNITS, ASCENT, DESCENT = 1000, 900, -200

# Glyph 0 is .notdef, 1 the first of these, and so on: the tests name glyphs by number.
CHARACTERS = [
    0x0915, 0x093F,          # 1 Devanagari ka, 2 its vowel sign i, drawn before
    0x0995, 0x09BF,          # 3 Bengali ka, 4 its vowel sign i, drawn before
    0x0B95, 0x0BC6,          # 5 Tamil ka, 6 its vowel sign e, drawn before
    0x1780, 0x17C1,          # 7 Khmer ka, 8 its vowel sign e, drawn before
    0x17D2, 0x179A,          # 9 coeng, 10 ro: under a letter, the two drawn before it
    0x1019, 0x1031,          # 11 Myanmar ma, 12 its vowel sign e, drawn before
]


def box(left, bottom, right, top):
    """A simple glyph of one rectangle."""
    points = [(left, bottom), (left, top), (right, top), (right, bottom)]
    data = struct.pack(">5h", 1, left, bottom, right, top) + struct.pack(">HH", 3, 0) + b"\x01" * 4
    for axis in (0, 1):
        last = 0
        for point in points:
            data += struct.pack(">h", point[axis] - last)
            last = point[axis]
    return data + b"\0" * (-len(data) % 4)


def name_table():
    records, strings = b"", b""
    names = [(1, FAMILY), (2, "Regular"), (4, FAMILY), (6, FAMILY.replace(" ", ""))]
    for which, text in names:
        encoded = text.encode("utf-16-be")
        records += struct.pack(">6H", 3, 1, 0x409, which, len(encoded), len(strings))
        strings += encoded
    return struct.pack(">3H", 0, len(names), 6 + len(records)) + records + strings


def cmap_table():
    groups = b"".join(struct.pack(">3I", c, c, g) for c, g in sorted((c, k + 1) for k, c in enumerate(CHARACTERS)))
    table = struct.pack(">HHIII", 12, 0, 16 + len(groups), 0, len(CHARACTERS)) + groups
    return struct.pack(">HHHHI", 0, 1, 3, 10, 12) + table


def total(data):
    data += b"\0" * (-len(data) % 4)
    return sum(struct.unpack(">%dI" % (len(data) // 4), data)) & 0xFFFFFFFF


def font():
    # Each glyph's advance is its own, so that no two are taken for each other.
    glyphs = [(400 + 20 * k, box(50, 0, 350 + 20 * k, 700)) for k in range(len(CHARACTERS) + 1)]
    glyf, loca = b"", b""
    for _, outline in glyphs:
        loca += struct.pack(">I", len(glyf))
        glyf += outline
    loca += struct.pack(">I", len(glyf))
    widest = max(advance for advance, _ in glyphs)
    os2 = struct.pack(">HhHHH", 4, UNITS, 400, 5, 0) + struct.pack(">10h", *[0] * 10) + struct.pack(">h", 0) + b"\0" * 10
    os2 += struct.pack(">4I", 0, 0, 0, 0) + b"PDF " + struct.pack(">HHH", 0x40, min(CHARACTERS), max(CHARACTERS))
    os2 += struct.pack(">hhhHH", ASCENT, DESCENT, 0, ASCENT, -DESCENT) + struct.pack(">II", 1, 0)
    os2 += struct.pack(">hhHHH", 500, 700, 0, 32, 1)
    tables = {
        b"OS/2": os2,
        b"cmap": cmap_table(),
        b"glyf": glyf,
        b"head": struct.pack(
            ">IIIIHHQQ4hHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 3, UNITS, 0, 0, 50, 0, widest - 50, 700, 0, 8, 2, 1, 0),
        b"hhea": struct.pack(">IhhhHhhh8hH", 0x10000, ASCENT, DESCENT, 0, widest, 50, 50, widest - 50, 1, *[0] * 7, len(glyphs)),
        b"hmtx": b"".join(struct.pack(">Hh", advance, 50) for advance, _ in glyphs),
        b"loca": loca,
        b"maxp": struct.pack(">IH", 0x10000, len(glyphs)) + struct.pack(">13H", 4, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
        b"name": name_table(),
        b"post": struct.pack(">IIhhIIIII", 0x30000, 0, -100, 50, 0, 0, 0, 0, 0),
    }

    power = 1
    while power * 2 <= len(tables):
        power *= 2
    head = struct.pack(">IHHHH", 0x10000, len(tables), power * 16, power.bit_length() - 1, (len(tables) - power) * 16)
    at, directory, body, head_at = 12 + 16 * len(tables), b"", b"", 0
    for tag in sorted(tables):
        data = tables[tag]
        if tag == b"head":
            head_at = at + len(body)
        directory += struct.pack(">4sIII", tag, total(data), at + len(body), len(data))
        body += data + b"\0" * (-len(data) % 4)
    made = bytearray(head + directory + body)
    struct.pack_into(">I", made, head_at + 8, (0xB1B0AFBA - total(bytes(made))) & 0xFFFFFFFF)
    return bytes(made)


def main():
    parser = argparse.ArgumentParser(description="Make the test font of scripts that reorder.")
    parser.add_argument("--out", default=os.path.join(ROOT, "tests", "data", "scripts"))
    out = parser.parse_args().out
    data = font()
    with open(os.path.join(out, "PdfTestScripts.ttf"), "wb") as file:
        file.write(data)
    print("PdfTestScripts.ttf: %d bytes" % len(data))


if __name__ == "__main__":
    main()
